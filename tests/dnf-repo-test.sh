#!/usr/bin/env bash
# Проверяет packaging/scripts/build-dnf-repo.sh:
# - валидацию аргументов (работает везде, включая lint job без createrepo_c);
# - полную генерацию подписанного DNF-репозитория с xml:base, repomd.xml.asc,
#   epic-games-fedora.repo и index.html (когда передан RPM-файл, например в CI rpm job).
#
# Использование:
#   tests/dnf-repo-test.sh [<путь-к-rpm>]

set -euo pipefail
export LC_ALL=C

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
script="$repo_root/packaging/scripts/build-dnf-repo.sh"
# shellcheck source=tests/lib.sh
source "$repo_root/tests/lib.sh"

work=$(mktemp -d)
gnupg_home=""
cleanup() {
  if [[ -n $gnupg_home && -d $gnupg_home ]]; then
    gpgconf --homedir "$gnupg_home" --kill all 2>/dev/null || true
  fi
  rm -rf "$work"
}
trap cleanup EXIT

check_ok() {
  local name=$1
  shift
  if "$@"; then
    printf 'ok   %s\n' "$name"
  else
    printf 'FAIL %s\n' "$name"
    failures=$((failures + 1))
  fi
}

run_expect_fail() {
  local name=$1 expected_msg=$2
  shift 2
  local out="" rc=0
  out=$("$@" 2>&1) || rc=$?
  if ((rc != 0)) && grep -qF -- "$expected_msg" <<< "$out"; then
    printf 'ok   %s\n' "$name"
  else
    printf 'FAIL %s\n     ожидалась ошибка с: %s\n     код: %d, вывод: %s\n' "$name" "$expected_msg" "$rc" "$out"
    failures=$((failures + 1))
  fi
}

# --- 1. Негативные проверки валидации аргументов (без createrepo_c) ---
mkdir -p "$work/empty-assets" "$work/nonempty-out" "$work/fake-gnupg"
: > "$work/nonempty-out/keep"
: > "$work/pass"

run_expect_fail "отклоняет неизвестный флаг" "неизвестный аргумент" \
  "$script" --unknown-flag

run_expect_fail "отклоняет некорректный --repo" "некорректный --repo" \
  "$script" \
    --assets-dir "$work/empty-assets" \
    --out-dir "$work/out-bad-repo" \
    --repo "bad repo!" \
    --pages-url "https://example.invalid/repo" \
    --release-tag "v1.0.0-1.git1234567" \
    --rpm-evr "1.0.0-1.git1234567" \
    --versions "45" \
    --pubkey "$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora" \
    --gnupg-home "$work/fake-gnupg" \
    --subkey-fpr "0123456789ABCDEF0123456789ABCDEF01234567" \
    --passphrase-file "$work/pass"

run_expect_fail "отклоняет http:// в --pages-url" "некорректный --pages-url" \
  "$script" \
    --assets-dir "$work/empty-assets" \
    --out-dir "$work/out-http" \
    --repo "snaplyze/epic-games-fedora" \
    --pages-url "http://snaplyze.github.io/epic-games-fedora" \
    --release-tag "v1.0.0-1.git1234567" \
    --rpm-evr "1.0.0-1.git1234567" \
    --versions "45" \
    --pubkey "$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora" \
    --gnupg-home "$work/fake-gnupg" \
    --subkey-fpr "0123456789ABCDEF0123456789ABCDEF01234567" \
    --passphrase-file "$work/pass"

run_expect_fail "отклоняет дублирующиеся версии Fedora" "дублирующаяся версия Fedora" \
  "$script" \
    --assets-dir "$work/empty-assets" \
    --out-dir "$work/out-dup" \
    --repo "snaplyze/epic-games-fedora" \
    --pages-url "https://snaplyze.github.io/epic-games-fedora" \
    --release-tag "v1.0.0-1.git1234567" \
    --rpm-evr "1.0.0-1.git1234567" \
    --versions "45,45" \
    --pubkey "$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora" \
    --gnupg-home "$work/fake-gnupg" \
    --subkey-fpr "0123456789ABCDEF0123456789ABCDEF01234567" \
    --passphrase-file "$work/pass"

run_expect_fail "отклоняет некорректный --subkey-fpr" "некорректный --subkey-fpr" \
  "$script" \
    --assets-dir "$work/empty-assets" \
    --out-dir "$work/out-fpr" \
    --repo "snaplyze/epic-games-fedora" \
    --pages-url "https://snaplyze.github.io/epic-games-fedora" \
    --release-tag "v1.0.0-1.git1234567" \
    --rpm-evr "1.0.0-1.git1234567" \
    --versions "45" \
    --pubkey "$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora" \
    --gnupg-home "$work/fake-gnupg" \
    --subkey-fpr "not-a-fingerprint" \
    --passphrase-file "$work/pass"

run_expect_fail "отклоняет непустой --out-dir" "--out-dir должен быть пустым" \
  "$script" \
    --assets-dir "$work/empty-assets" \
    --out-dir "$work/nonempty-out" \
    --repo "snaplyze/epic-games-fedora" \
    --pages-url "https://snaplyze.github.io/epic-games-fedora" \
    --release-tag "v1.0.0-1.git1234567" \
    --rpm-evr "1.0.0-1.git1234567" \
    --versions "45" \
    --pubkey "$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora" \
    --gnupg-home "$work/fake-gnupg" \
    --subkey-fpr "0123456789ABCDEF0123456789ABCDEF01234567" \
    --passphrase-file "$work/pass"

run_expect_fail "отклоняет отсутствующий --site-dir" "каталог шаблона сайта --site-dir не найден" \
  "$script" \
    --assets-dir "$work/empty-assets" \
    --out-dir "$work/out-missing-site" \
    --repo "snaplyze/epic-games-fedora" \
    --pages-url "https://snaplyze.github.io/epic-games-fedora" \
    --release-tag "v1.0.0-1.git1234567" \
    --rpm-evr "1.0.0-1.git1234567" \
    --versions "45" \
    --pubkey "$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora" \
    --gnupg-home "$work/fake-gnupg" \
    --subkey-fpr "0123456789ABCDEF0123456789ABCDEF01234567" \
    --passphrase-file "$work/pass" \
    --site-dir "$work/no-such-site"

mkdir -p "$work/incomplete-site"
: > "$work/incomplete-site/index.html.in"
run_expect_fail "отклоняет неполный --site-dir" "отсутствует обязательный файл" \
  "$script" \
    --assets-dir "$work/empty-assets" \
    --out-dir "$work/out-incomplete-site" \
    --repo "snaplyze/epic-games-fedora" \
    --pages-url "https://snaplyze.github.io/epic-games-fedora" \
    --release-tag "v1.0.0-1.git1234567" \
    --rpm-evr "1.0.0-1.git1234567" \
    --versions "45" \
    --pubkey "$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora" \
    --gnupg-home "$work/fake-gnupg" \
    --subkey-fpr "0123456789ABCDEF0123456789ABCDEF01234567" \
    --passphrase-file "$work/pass" \
    --site-dir "$work/incomplete-site"

# --- 2. Полная проверка с реальным RPM, createrepo_c и подписью Ed25519 ---
rpm_input=${1:-}
if [[ -n $rpm_input ]]; then
  rpm_input=$(realpath "$rpm_input")
  rpm_base=$(basename "$rpm_input")
  if [[ ! $rpm_base =~ ^epic-games-launcher-(.+)\.fc([1-9][0-9]*)\.x86_64\.rpm$ ]]; then
    echo "Неожиданное имя RPM: $rpm_base" >&2
    exit 1
  fi
  rpm_evr=${BASH_REMATCH[1]}
  fc_ver=${BASH_REMATCH[2]}
  tag="v0.0.0-test.gitdeadbeef"

  mkdir -p "$work/assets"
  ln -s "$rpm_input" "$work/assets/$rpm_base"

  gnupg_home="$work/gnupg"
  mkdir -m 700 "$gnupg_home"
  printf 'test-passphrase\n' > "$work/test-pass"
  chmod 600 "$work/test-pass"

  # Воспроизводим боевую топологию ключа: Ed25519 certify-only master + sign-only subkey.
  gpg --homedir "$gnupg_home" --batch --pinentry-mode loopback \
    --passphrase-file "$work/test-pass" \
    --quick-generate-key "Test DNF Repo <test@example.invalid>" ed25519 cert never >/dev/null 2>&1
  sec_colons=$(gpg --homedir "$gnupg_home" --with-colons --list-secret-keys)
  primary_fpr=$(awk -F: '$1=="sec" {p=1; next} p && $1=="fpr" {print $10; exit}' <<< "$sec_colons")
  gpg --homedir "$gnupg_home" --batch --pinentry-mode loopback \
    --passphrase-file "$work/test-pass" \
    --quick-add-key "$primary_fpr" ed25519 sign 2y >/dev/null 2>&1
  sec_colons=$(gpg --homedir "$gnupg_home" --with-colons --list-secret-keys)
  subkey_fpr=$(awk -F: '$1=="ssb" {s=1; next} s && $1=="fpr" {print $10; exit}' <<< "$sec_colons")
  gpg --homedir "$gnupg_home" --armor --export "$primary_fpr" > "$work/test-pub.asc"

  out_site="$work/site"
  "$script" \
    --assets-dir "$work/assets" \
    --out-dir "$out_site" \
    --repo "snaplyze/epic-games-fedora" \
    --pages-url "https://snaplyze.github.io/epic-games-fedora/" \
    --release-tag "$tag" \
    --rpm-evr "$rpm_evr" \
    --versions "$fc_ver" \
    --pubkey "$work/test-pub.asc" \
    --gnupg-home "$gnupg_home" \
    --subkey-fpr "$subkey_fpr" \
    --passphrase-file "$work/test-pass"

  check_ok "создан epic-games-fedora.repo" test -f "$out_site/epic-games-fedora.repo"
  check "создан RPM-GPG-KEY-epic-games-fedora" \
    "$(sha256sum < "$work/test-pub.asc")" \
    "$(sha256sum < "$out_site/RPM-GPG-KEY-epic-games-fedora")"
  check_ok "создан index.html" test -f "$out_site/index.html"
  check_ok "создан styles.css" test -f "$out_site/styles.css"
  check_ok "создан app.js" test -f "$out_site/app.js"
  check_ok "создан assets/favicon.svg" test -f "$out_site/assets/favicon.svg"
  check_ok "создан assets/proton-selection.png" test -f "$out_site/assets/proton-selection.png"
  check_ok "создан repomd.xml" test -f "$out_site/fedora/$fc_ver/x86_64/repodata/repomd.xml"
  check_ok "создан repomd.xml.asc" test -f "$out_site/fedora/$fc_ver/x86_64/repodata/repomd.xml.asc"
  check "в сайте нет .rpm файлов" "" "$(find "$out_site" -name '*.rpm')"

  repo_expected=$(cat <<'EOF'
[epic-games-fedora]
name=Epic Games Launcher for Fedora ($releasever)
baseurl=https://snaplyze.github.io/epic-games-fedora/fedora/$releasever/$basearch/
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://snaplyze.github.io/epic-games-fedora/RPM-GPG-KEY-epic-games-fedora
metadata_expire=1h
EOF
)
  check "содержимое epic-games-fedora.repo точно по контракту" "$repo_expected" "$(cat "$out_site/epic-games-fedora.repo")"
  check_ok "index.html содержит тег релиза" grep -qF "$tag" "$out_site/index.html"
  check_ok "index.html содержит команду addrepo без двойного слэша" grep -qF 'https://snaplyze.github.io/epic-games-fedora/epic-games-fedora.repo' "$out_site/index.html"
  check_ok "index.html содержит ссылку на RPM для Fedora $fc_ver" grep -qF "https://github.com/snaplyze/epic-games-fedora/releases/download/$tag/$rpm_base" "$out_site/index.html"
  check "в index.html нет неподставленных плейсхолдеров" "" "$(grep -oE '@[A-Z0-9_]+@' "$out_site/index.html" || true)"

  # Проверяем подпись repomd.xml.asc независимым gpgv с VALIDSIG по subkey_fpr.
  gpg --dearmor --output "$work/pub.gpg" "$out_site/RPM-GPG-KEY-epic-games-fedora"
  gpgv_out=$(gpgv --status-fd 1 --keyring "$work/pub.gpg" \
    "$out_site/fedora/$fc_ver/x86_64/repodata/repomd.xml.asc" \
    "$out_site/fedora/$fc_ver/x86_64/repodata/repomd.xml" 2>&1)
  check_ok "gpgv подтверждает VALIDSIG по subkey" grep -q "VALIDSIG $subkey_fpr " <<< "$gpgv_out"

  # Негативный тест: испорченный repomd.xml не проходит gpgv.
  printf '\n<!-- tampered -->\n' >> "$out_site/fedora/$fc_ver/x86_64/repodata/repomd.xml"
  run_expect_fail "подделанный repomd.xml отклоняется gpgv" "BAD signature" \
    gpgv --keyring "$work/pub.gpg" \
      "$out_site/fedora/$fc_ver/x86_64/repodata/repomd.xml.asc" \
      "$out_site/fedora/$fc_ver/x86_64/repodata/repomd.xml"

  # Негативный тест: шаблон с неизвестным @PLACEHOLDER@ отклоняется.
  cp -R "$repo_root/site" "$work/bad-tpl-site"
  printf '\n<!-- @UNKNOWN_TOKEN@ -->\n' >> "$work/bad-tpl-site/index.html.in"
  run_expect_fail "отклоняет неподставленный плейсхолдер в шаблоне" "неподставленные плейсхолдеры" \
    "$script" \
      --assets-dir "$work/assets" \
      --out-dir "$work/site-bad-tpl" \
      --repo "snaplyze/epic-games-fedora" \
      --pages-url "https://snaplyze.github.io/epic-games-fedora/" \
      --release-tag "$tag" \
      --rpm-evr "$rpm_evr" \
      --versions "$fc_ver" \
      --pubkey "$work/test-pub.asc" \
      --gnupg-home "$gnupg_home" \
      --subkey-fpr "$subkey_fpr" \
      --passphrase-file "$work/test-pass" \
      --site-dir "$work/bad-tpl-site"
fi

finish_checks
