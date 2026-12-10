#!/usr/bin/env bash
# Генерирует статический DNF-репозиторий для GitHub Pages поверх GitHub Releases:
#   - fedora/<version>/x86_64/repodata/{repomd.xml,repomd.xml.asc,...} (xml:base -> GitHub Releases)
#   - epic-games-fedora.repo (gpgcheck=1, repo_gpgcheck=1)
#   - RPM-GPG-KEY-epic-games-fedora
#   - index.html + styles.css + app.js + assets/ (из --site-dir)
#
# Использование:
#   build-dnf-repo.sh \
#     --assets-dir <dir> \
#     --out-dir <dir> \
#     --repo <owner/name> \
#     --pages-url <https://...> \
#     --release-tag <tag> \
#     --rpm-evr <evr> \
#     --versions <v1,v2,...> \
#     --pubkey <path> \
#     --gnupg-home <dir> \
#     --subkey-fpr <40-hex> \
#     --passphrase-file <path> \
#     [--site-dir <dir>]

set -euo pipefail
umask 022
export LC_ALL=C

die() {
  echo "build-dnf-repo: $*" >&2
  exit 1
}

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
assets_dir=""
out_dir=""
repo=""
pages_url=""
release_tag=""
rpm_evr=""
versions_csv=""
pubkey=""
gnupg_home=""
subkey_fpr=""
passphrase_file=""
site_dir="$script_dir/../../site"

while (($# > 0)); do
  case "$1" in
    --assets-dir)
      (($# >= 2)) || die "для --assets-dir требуется значение"
      assets_dir=$2
      shift 2
      ;;
    --out-dir)
      (($# >= 2)) || die "для --out-dir требуется значение"
      out_dir=$2
      shift 2
      ;;
    --repo)
      (($# >= 2)) || die "для --repo требуется значение"
      repo=$2
      shift 2
      ;;
    --pages-url)
      (($# >= 2)) || die "для --pages-url требуется значение"
      pages_url=$2
      shift 2
      ;;
    --release-tag)
      (($# >= 2)) || die "для --release-tag требуется значение"
      release_tag=$2
      shift 2
      ;;
    --rpm-evr)
      (($# >= 2)) || die "для --rpm-evr требуется значение"
      rpm_evr=$2
      shift 2
      ;;
    --versions)
      (($# >= 2)) || die "для --versions требуется значение"
      versions_csv=$2
      shift 2
      ;;
    --pubkey)
      (($# >= 2)) || die "для --pubkey требуется значение"
      pubkey=$2
      shift 2
      ;;
    --gnupg-home)
      (($# >= 2)) || die "для --gnupg-home требуется значение"
      gnupg_home=$2
      shift 2
      ;;
    --subkey-fpr)
      (($# >= 2)) || die "для --subkey-fpr требуется значение"
      subkey_fpr=$2
      shift 2
      ;;
    --passphrase-file)
      (($# >= 2)) || die "для --passphrase-file требуется значение"
      passphrase_file=$2
      shift 2
      ;;
    --site-dir)
      (($# >= 2)) || die "для --site-dir требуется значение"
      site_dir=$2
      shift 2
      ;;
    *)
      die "неизвестный аргумент: $1"
      ;;
  esac
done

[[ -n $assets_dir && -d $assets_dir ]] || die "каталог --assets-dir не найден: '$assets_dir'"
[[ -n $out_dir ]] || die "не задан --out-dir"
[[ $repo =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || die "некорректный --repo: '$repo'"
pages_url=${pages_url%/}
[[ $pages_url =~ ^https://[A-Za-z0-9._:/-]+$ ]] || die "некорректный --pages-url: '$pages_url'"
[[ $release_tag =~ ^[A-Za-z0-9._+-]+$ ]] || die "некорректный --release-tag: '$release_tag'"
[[ $rpm_evr =~ ^[A-Za-z0-9._+~-]+$ ]] || die "некорректный --rpm-evr: '$rpm_evr'"
[[ -n $versions_csv ]] || die "не задан --versions"
[[ -n $pubkey && -f $pubkey ]] || die "публичный ключ --pubkey не найден: '$pubkey'"
[[ -n $gnupg_home && -d $gnupg_home ]] || die "каталог --gnupg-home не найден: '$gnupg_home'"
[[ $subkey_fpr =~ ^[0-9A-F]{40}$ ]] || die "некорректный --subkey-fpr: '$subkey_fpr'"
[[ -n $passphrase_file && -f $passphrase_file ]] || die "файл --passphrase-file не найден: '$passphrase_file'"
[[ -n $site_dir && -d $site_dir ]] || die "каталог шаблона сайта --site-dir не найден: '$site_dir'"
for req_site_file in index.html.in styles.css app.js assets/favicon.svg assets/proton-selection.png; do
  [[ -f $site_dir/$req_site_file ]] || die "в --site-dir отсутствует обязательный файл: $req_site_file"
done

IFS=',' read -r -a versions <<< "$versions_csv"
((${#versions[@]} > 0)) || die "пустой список --versions"

declare -A seen_versions=()
for v in "${versions[@]}"; do
  [[ $v =~ ^[1-9][0-9]*$ ]] || die "некорректная версия Fedora: '$v'"
  [[ -z ${seen_versions[$v]+x} ]] || die "дублирующаяся версия Fedora: '$v'"
  seen_versions[$v]=1
done

if [[ -e $out_dir ]]; then
  [[ -d $out_dir ]] || die "--out-dir не является каталогом: $out_dir"
  if [[ -n $(find "$out_dir" -mindepth 1 -maxdepth 1 -print -quit) ]]; then
    die "--out-dir должен быть пустым: $out_dir"
  fi
else
  mkdir -p "$out_dir"
fi

for tool in createrepo_c gpg gpgv base64 awk; do
  command -v "$tool" >/dev/null 2>&1 || die "не найдена обязательная утилита: $tool"
done

work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Деарморируем публичный ключ без внешнего gpg --dearmor (тот же контракт, что и в epic-games-update).
awk '
  /^-----BEGIN PGP PUBLIC KEY BLOCK-----/ { in_block=1; body=0; next }
  /^-----END PGP PUBLIC KEY BLOCK-----/ { exit }
  in_block && !body && /^\r?$/ { body=1; next }
  in_block && body { sub(/\r$/, ""); if (/^=/) next; print }
' "$pubkey" | base64 -d > "$work_dir/pub.gpg"
[[ -s $work_dir/pub.gpg ]] || die "не удалось декодировать публичный ключ: $pubkey"

mkdir -m 700 "$work_dir/gnupg-show"
pub_colons=$(gpg --homedir "$work_dir/gnupg-show" --with-colons --show-keys "$pubkey")
primary_fpr=$(awk -F: '$1=="pub" {p=1; next} p && $1=="fpr" {print $10; exit}' <<< "$pub_colons")
[[ $primary_fpr =~ ^[0-9A-F]{40}$ ]] || die "не удалось прочитать отпечаток публичного ключа: $pubkey"

# Форматируем 40-символьный отпечаток в стандартный вид по 4 символа с двойным пробелом посередине.
fpr_pretty=$(awk '{
  printf "%s %s %s %s %s  %s %s %s %s %s",
    substr($0,1,4), substr($0,5,4), substr($0,9,4), substr($0,13,4), substr($0,17,4),
    substr($0,21,4), substr($0,25,4), substr($0,29,4), substr($0,33,4), substr($0,37,4)
}' <<< "$primary_fpr")

release_base_url="https://github.com/$repo/releases/download/$release_tag/"

read_primary_xml() {
  local file=$1
  case "$file" in
    *.zst) zstdcat "$file" ;;
    *.gz)  gzip -dc "$file" ;;
    *.bz2) bzip2 -dc "$file" ;;
    *.xz)  xz -dc "$file" ;;
    *.xml) cat "$file" ;;
    *)     die "неподдерживаемый формат primary.xml: $file" ;;
  esac
}

for v in "${versions[@]}"; do
  rpm_name="epic-games-launcher-$rpm_evr.fc$v.x86_64.rpm"
  rpm_path="$assets_dir/$rpm_name"
  [[ -f $rpm_path ]] || die "не найден RPM для Fedora $v: $rpm_path"

  stage_rpm_dir="$work_dir/stage-fc$v"
  repo_dir="$out_dir/fedora/$v/x86_64"
  mkdir -p "$stage_rpm_dir" "$repo_dir"
  ln -s "$(realpath "$rpm_path")" "$stage_rpm_dir/$rpm_name"

  createrepo_c \
    --outputdir "$repo_dir" \
    --baseurl "$release_base_url" \
    --no-database \
    "$stage_rpm_dir" >/dev/null

  repodata_dir="$repo_dir/repodata"
  [[ -f $repodata_dir/repomd.xml ]] || die "createrepo_c не создал $repodata_dir/repomd.xml"

  mapfile -t primary_files < <(find "$repodata_dir" -maxdepth 1 -type f -name '*-primary.xml*')
  ((${#primary_files[@]} == 1)) || die "ожидался ровно один primary.xml в $repodata_dir, найдено: ${#primary_files[@]}"

  primary_xml=$(read_primary_xml "${primary_files[0]}")
  expected_location="<location xml:base=\"$release_base_url\" href=\"$rpm_name\"/>"
  if ! grep -qF "$expected_location" <<< "$primary_xml"; then
    die "в ${primary_files[0]} не найдена ожидаемая ссылка: $expected_location"
  fi

  gpg --homedir "$gnupg_home" --batch --yes --pinentry-mode loopback \
    --passphrase-file "$passphrase_file" \
    --armor --detach-sign --local-user "${subkey_fpr}!" \
    --output "$repodata_dir/repomd.xml.asc" \
    "$repodata_dir/repomd.xml"

  gpgv --keyring "$work_dir/pub.gpg" \
    "$repodata_dir/repomd.xml.asc" \
    "$repodata_dir/repomd.xml" >/dev/null 2>&1 || die "проверка gpgv для $repodata_dir/repomd.xml.asc не прошла"
done

# В выходном каталоге GitHub Pages не должно оказаться самих RPM (только метаданные и конфиг).
if [[ -n $(find "$out_dir" -name '*.rpm' -print -quit) ]]; then
  die "в каталоге сайта $out_dir обнаружены RPM-файлы"
fi

install -m 0644 "$pubkey" "$out_dir/RPM-GPG-KEY-epic-games-fedora"

cat > "$out_dir/epic-games-fedora.repo" <<EOF
[epic-games-fedora]
name=Epic Games Launcher for Fedora (\$releasever)
baseurl=$pages_url/fedora/\$releasever/\$basearch/
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=$pages_url/RPM-GPG-KEY-epic-games-fedora
metadata_expire=1h
EOF
chmod 0644 "$out_dir/epic-games-fedora.repo"

fedora_list=$(printf '%s, ' "${versions[@]}")
fedora_list=${fedora_list%, }
epic_version=${rpm_evr%%-*}
fedora_rpm_links=""
for v in "${versions[@]}"; do
  rpm_name="epic-games-launcher-$rpm_evr.fc$v.x86_64.rpm"
  fedora_rpm_links+="              <li><a class=\"rpm-link\" href=\"${release_base_url}${rpm_name}\"><span>Fedora ${v}</span><code>.fc${v}.x86_64.rpm</code></a></li>"$'\n'
done
fedora_rpm_links=${fedora_rpm_links%$'\n'}

TPL_RELEASE_TAG=$release_tag \
TPL_EPIC_VERSION=$epic_version \
TPL_RPM_EVR=$rpm_evr \
TPL_FEDORA_LIST=$fedora_list \
TPL_FEDORA_RPM_LINKS=$fedora_rpm_links \
TPL_PAGES_URL=$pages_url \
TPL_REPO=$repo \
TPL_FINGERPRINT=$fpr_pretty \
awk '
  function replace_all(s, needle, repl,    pos, out, nlen) {
    nlen = length(needle)
    out = ""
    while ((pos = index(s, needle)) > 0) {
      out = out substr(s, 1, pos - 1) repl
      s = substr(s, pos + nlen)
    }
    return out s
  }
  {
    line = $0
    line = replace_all(line, "@RELEASE_TAG@", ENVIRON["TPL_RELEASE_TAG"])
    line = replace_all(line, "@EPIC_VERSION@", ENVIRON["TPL_EPIC_VERSION"])
    line = replace_all(line, "@RPM_EVR@", ENVIRON["TPL_RPM_EVR"])
    line = replace_all(line, "@FEDORA_LIST@", ENVIRON["TPL_FEDORA_LIST"])
    line = replace_all(line, "@FEDORA_RPM_LINKS@", ENVIRON["TPL_FEDORA_RPM_LINKS"])
    line = replace_all(line, "@PAGES_URL@", ENVIRON["TPL_PAGES_URL"])
    line = replace_all(line, "@REPO@", ENVIRON["TPL_REPO"])
    line = replace_all(line, "@FINGERPRINT@", ENVIRON["TPL_FINGERPRINT"])
    print line
  }
' "$site_dir/index.html.in" > "$out_dir/index.html"
chmod 0644 "$out_dir/index.html"

if grep -qE '@[A-Z0-9_]+@' "$out_dir/index.html"; then
  die "в сгенерированном index.html остались неподставленные плейсхолдеры"
fi

for asset in styles.css app.js assets/favicon.svg assets/proton-selection.png; do
  install -Dpm0644 "$site_dir/$asset" "$out_dir/$asset"
done

echo "DNF-репозиторий собран в $out_dir (Fedora: $fedora_list, релиз: $release_tag)"
