#!/usr/bin/env bash
# Автономные офлайн-тесты libexec/epic-games-update без сети и root
# (включая реальную проверку OpenPGP-подписей SHA256SUMS*.asc через gpgv).
# Запуск: tests/update-test.sh

set -euo pipefail
export LC_ALL=C

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=tests/lib.sh
source "$repo_root/tests/lib.sh"

raw_script="$repo_root/libexec/epic-games-update"
work=$(mktemp -d)
cleanup() {
  gpgconf --homedir "$work/gnupg" --kill all 2>/dev/null || true
  gpgconf --homedir "$work/gnupg-other" --kill all 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT

# Генерируем два временных тестовых ключа Ed25519 (доверенный и чужой) для реальной проверки gpgv.
gen_test_key() {
  local dir=$1 uid=$2 pub_out=$3
  mkdir -p "$dir"
  chmod 700 "$dir"
  gpg --homedir "$dir" --batch --passphrase "" --quick-generate-key "$uid" ed25519 sign never >/dev/null 2>&1
  gpg --homedir "$dir" --armor --export >"$pub_out"
}

gen_test_key "$work/gnupg" "Trusted Test Key <trusted@example.invalid>" "$work/trusted-pub.asc"
gen_test_key "$work/gnupg-other" "Untrusted Test Key <other@example.invalid>" "$work/other-pub.asc"

sign_file() {
  local file=$1 sig_out=$2 homedir=${3:-$work/gnupg}
  rm -f "$sig_out"
  gpg --homedir "$homedir" --batch --yes --passphrase "" \
    --armor --detach-sign --output "$sig_out" "$file" >/dev/null 2>&1
}

script="$work/epic-games-update"
sed 's|@UPDATE_REPO@|owner/repo|g' "$raw_script" >"$script"
chmod 0755 "$script"

fake_bin="$work/bin"
mkdir -p "$fake_bin"
dnf_log="$work/dnf.log"
rpm_payload="$work/fake-package.rpm"
printf 'FAKE-RPM-PAYLOAD-CONTENT\n' >"$rpm_payload"
good_sha=$(sha256sum "$rpm_payload" | awk '{print $1}')
good_sha_upper=${good_sha^^}

cat >"$fake_bin/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
out=""
write_out=""
url=""
max_filesize=""
while (($#)); do
  case $1 in
    --output) out=$2; shift 2 ;;
    --write-out) write_out=$2; shift 2 ;;
    --max-filesize) max_filesize=$2; shift 2 ;;
    --proto | --proto-redir | --retry | --connect-timeout | --max-time) shift 2 ;;
    --fail | --silent | --show-error | --location) shift ;;
    *) url=$1; shift ;;
  esac
done
if [[ $url == */SHA256SUMS*.asc ]]; then
  if [[ $max_filesize != 65536 ]]; then
    echo "expected --max-filesize 65536 for $url, got '$max_filesize'" >&2
    exit 98
  fi
  if [[ -n ${FAKE_EXPECT_ASC_FC:-} && $url != */SHA256SUMS.fc"$FAKE_EXPECT_ASC_FC".asc ]]; then
    echo "unexpected asc url: $url (expected SHA256SUMS.fc$FAKE_EXPECT_ASC_FC.asc)" >&2
    exit 99
  fi
  if [[ -n ${FAKE_ASC_FILE:-} && -f $FAKE_ASC_FILE ]]; then
    cp "$FAKE_ASC_FILE" "$out"
  else
    : >"$out"
  fi
  if [[ -n $write_out ]]; then
    printf '%s' "${FAKE_ASC_HTTP_STATUS:-200}"
  fi
  exit 0
fi
if [[ $url == */SHA256SUMS.fc* ]]; then
  if [[ $max_filesize != 65536 ]]; then
    echo "expected --max-filesize 65536 for $url, got '$max_filesize'" >&2
    exit 98
  fi
  if [[ ${FAKE_FC_CURL_RC:-0} != 0 ]]; then
    exit "$FAKE_FC_CURL_RC"
  fi
  if [[ -n ${FAKE_EXPECT_FC:-} && $url != */SHA256SUMS.fc"$FAKE_EXPECT_FC" ]]; then
    echo "unexpected sums url: $url (expected fc$FAKE_EXPECT_FC)" >&2
    exit 99
  fi
  if [[ -n ${FAKE_FC_SUMS_FILE:-} && -f $FAKE_FC_SUMS_FILE ]]; then
    cp "$FAKE_FC_SUMS_FILE" "$out"
  else
    : >"$out"
  fi
  if [[ -n $write_out ]]; then
    printf '%s' "${FAKE_FC_HTTP_STATUS:-404}"
  fi
  exit 0
fi
if [[ $url == */SHA256SUMS ]]; then
  if [[ $max_filesize != 65536 ]]; then
    echo "expected --max-filesize 65536 for $url, got '$max_filesize'" >&2
    exit 98
  fi
  if [[ -n ${FAKE_SUMS_FILE:-} && -f $FAKE_SUMS_FILE ]]; then
    cp "$FAKE_SUMS_FILE" "$out"
  else
    : >"$out"
  fi
  if [[ -n $write_out ]]; then
    printf '%s' "${FAKE_HTTP_STATUS:-200}"
  fi
  exit 0
fi
if [[ $max_filesize != 524288000 ]]; then
  echo "expected --max-filesize 524288000 for $url, got '$max_filesize'" >&2
  exit 98
fi
if [[ ${FAKE_DOWNLOAD_FAIL:-0} == 1 ]]; then
  exit 22
fi
cp "$FAKE_RPM_PAYLOAD" "$out"
EOF

cat >"$fake_bin/rpm" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  --eval)
    if [[ ${2:-} == '%{?fedora}' || ${2:-} == '%{fedora}' ]]; then
      if [[ ${FAKE_FEDORA_FAIL:-0} == 1 ]]; then
        exit 1
      fi
      printf '%s\n' "${FAKE_FEDORA-45}"
      exit 0
    fi
    case "${FAKE_EVAL_MODE:-real}" in
      num2) printf '2\n'; exit 0 ;;
      bad) printf 'garbage\n'; exit 0 ;;
      fail) exit 1 ;;
    esac
    exec /usr/bin/rpm "$@"
    ;;
  -q)
    if [[ ${FAKE_RPM_Q_FAIL:-0} == 1 ]]; then
      printf 'package epic-games-launcher is not installed\n'
      exit 1
    fi
    printf '%b' "${FAKE_INSTALLED:-0|0.128.0-2.git2056f81.fc45\n}"
    ;;
  -qp)
    if [[ ${2:-} != --dbpath || -z ${3:-} || ! -d ${3:-} ]]; then
      echo "rpm -qp missing isolated --dbpath" >&2
      exit 92
    fi
    printf '%b' "${FAKE_QP_META:-epic-games-launcher|x86_64|0|0.129.0-1.gitabcdef1.fc45\n}"
    ;;
  *)
    exec /usr/bin/rpm "$@"
    ;;
esac
EOF

cat >"$fake_bin/rpmkeys" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
dbpath=""
action=""
target=""
while (($#)); do
  case $1 in
    --dbpath) dbpath=$2; shift 2 ;;
    --import) action=import; target=$2; shift 2 ;;
    --checksig) action=checksig; target=$2; shift 2 ;;
    *) echo "unexpected rpmkeys arg: $1" >&2; exit 97 ;;
  esac
done
[[ -n $dbpath && -d $dbpath ]] || { echo "rpmkeys missing isolated --dbpath" >&2; exit 96; }
if [[ $action == import ]]; then
  [[ -f $target ]] || { echo "rpmkeys --import target missing: $target" >&2; exit 95; }
  touch "$dbpath/imported"
  exit 0
fi
if [[ $action == checksig ]]; then
  [[ -f $dbpath/imported ]] || { echo "rpmkeys --checksig called before --import" >&2; exit 94; }
  case "${FAKE_RPMKEYS_MODE:-ok}" in
    ok)
      printf '%s: digests signatures OK\n' "$target"
      exit 0
      ;;
    unsigned)
      printf '%s: digests OK\n' "$target"
      exit 0
      ;;
    fail)
      printf '%s: digests SIGNATURES NOT OK\n' "$target"
      exit 1
      ;;
  esac
fi
exit 93
EOF

cat >"$fake_bin/dnf" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE_DNF_LOG"
EOF

chmod 0755 "$fake_bin/curl" "$fake_bin/rpm" "$fake_bin/rpmkeys" "$fake_bin/dnf"

run_upd() {
  local target=$1
  shift
  rm -f "$dnf_log"
  set +e
  upd_out=$(PATH="$fake_bin:$PATH" \
    EPIC_GAMES_UPDATE_TEST_PATH=1 \
    EPIC_GAMES_UPDATE_GPG_KEY="$work/trusted-pub.asc" \
    FAKE_DNF_LOG="$dnf_log" \
    FAKE_RPM_PAYLOAD="$rpm_payload" \
    "$@" "$target" 2>&1)
  upd_rc=$?
  set -e
}

run_upd_args() {
  local target=$1 arg=$2
  shift 2
  rm -f "$dnf_log"
  set +e
  upd_out=$(PATH="$fake_bin:$PATH" \
    EPIC_GAMES_UPDATE_TEST_PATH=1 \
    EPIC_GAMES_UPDATE_GPG_KEY="$work/trusted-pub.asc" \
    FAKE_DNF_LOG="$dnf_log" \
    FAKE_RPM_PAYLOAD="$rpm_payload" \
    "$@" "$target" "$arg" 2>&1)
  upd_rc=$?
  set -e
}

dnf_called() {
  [[ -s $dnf_log ]] && echo yes || echo no
}

sums="$work/SHA256SUMS"
sums_sig="$work/SHA256SUMS.asc"

# 1. Неподставленный @UPDATE_REPO@.
run_upd "$raw_script" env
check "неподставленный @UPDATE_REPO@ даёт rc=1" "1" "$upd_rc"
check "при @UPDATE_REPO@ dnf не вызывается" "no" "$(dnf_called)"

# 2. Неверный флаг.
run_upd_args "$script" "--bogus" env
check "неверный флаг даёт rc=2" "2" "$upd_rc"

# 3. Отсутствующий и битый публичный ключ (dearmor_pubkey), плюс CRLF-ключ и реальный ключ репозитория.
run_upd "$script" env EPIC_GAMES_UPDATE_GPG_KEY="$work/no-such-key.asc"
check "отсутствующий публичный ключ даёт rc=1" "1" "$upd_rc"
check "сообщение при отсутствующем ключе понятное" "yes" \
  "$(grep -q 'release signing public key not found' <<<"$upd_out" && echo yes || echo no)"

corrupt_key="$work/corrupt-pub.asc"
printf 'not an openpgp key\n' >"$corrupt_key"
run_upd "$script" env EPIC_GAMES_UPDATE_GPG_KEY="$corrupt_key"
check "битый публичный ключ отклоняется dearmor_pubkey (rc=1)" "1" "$upd_rc"
check "сообщение при битом ключе указывает на failed to decode" "yes" \
  "$(grep -q 'failed to decode release signing public key' <<<"$upd_out" && echo yes || echo no)"

# Реальный ключ репозитория декодируется без ошибок и совпадает с gpg --dearmor.
repo_key="$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora"
run_upd "$script" env EPIC_GAMES_UPDATE_GPG_KEY="$repo_key" FAKE_HTTP_STATUS=404
check "реальный публичный ключ репозитория декодируется корректно (rc=0 на 404)" "0" "$upd_rc"

crlf_key="$work/trusted-pub-crlf.asc"
sed 's/$/\r/' "$work/trusted-pub.asc" >"$crlf_key"

# 4. Неустановленный пакет (rpm -q rc=1).
run_upd "$script" env FAKE_RPM_Q_FAIL=1
check "неустановленный пакет даёт rc=1" "1" "$upd_rc"
check "при неустановленном пакете сообщение понятное" "yes" \
  "$(grep -q 'is not installed' <<<"$upd_out" && echo yes || echo no)"

# 5. HTTP 404 и 500.
run_upd "$script" env FAKE_HTTP_STATUS=404
check "HTTP 404 даёт rc=0" "0" "$upd_rc"
check "HTTP 404 не вызывает dnf" "no" "$(dnf_called)"

run_upd "$script" env FAKE_HTTP_STATUS=500
check "HTTP 500 даёт rc=1" "1" "$upd_rc"
check "HTTP 500 не вызывает dnf" "no" "$(dnf_called)"

# 6. Ошибки подписи SHA256SUMS*.asc: HTTP 404, HTTP 500, подмена контента, чужой ключ, CRLF-ключ.
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_HTTP_STATUS=404
check "отсутствующий SHA256SUMS.asc (404) отклоняется (rc=1)" "1" "$upd_rc"
check "сообщение при 404 для .asc указывает на unsigned release" "yes" \
  "$(grep -q 'refusing unsigned release' <<<"$upd_out" && echo yes || echo no)"
check "при отсутствии .asc dnf не вызывается" "no" "$(dnf_called)"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_HTTP_STATUS=500
check "HTTP 500 при скачивании SHA256SUMS.asc отклоняется (rc=1)" "1" "$upd_rc"
check "при HTTP 500 для .asc dnf не вызывается" "no" "$(dnf_called)"

run_upd_args "$script" "--check" env EPIC_GAMES_UPDATE_GPG_KEY="$crlf_key" FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "CRLF-armored публичный ключ валидно проверяет подпись через gpgv (rc=0)" "0" "$upd_rc"

tampered_sums="$work/SHA256SUMS.tampered"
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha_upper" >"$tampered_sums"
run_upd "$script" env FAKE_SUMS_FILE="$tampered_sums" FAKE_ASC_FILE="$sums_sig"
check "подменённый SHA256SUMS при старой подписи отклоняется gpgv (rc=1)" "1" "$upd_rc"
check "при подмене SHA256SUMS dnf не вызывается" "no" "$(dnf_called)"

other_sig="$work/SHA256SUMS.other.asc"
sign_file "$sums" "$other_sig" "$work/gnupg-other"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$other_sig"
check "подпись чужим ключом отклоняется gpgv (rc=1)" "1" "$upd_rc"
check "при подписи чужим ключом dnf не вызывается" "no" "$(dnf_called)"

# 7. Ошибки SHA256SUMS: 0 строк, 2 строки, путь со '/' (включая с префиксом пакета), невалидный хеш.
: >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "SHA256SUMS с 0 строк даёт rc=1" "1" "$upd_rc"

{
  printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha"
  printf '%s  epic-games-launcher-0.130.0-1.gitabcdef2.fc45.x86_64.rpm\n' "$good_sha"
} >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "SHA256SUMS с 2 строками даёт rc=1" "1" "$upd_rc"

printf '%s  epic-games-launcher-sub/0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "SHA256SUMS с префиксом и '/' отклоняется" "1" "$upd_rc"

printf '%s  ../epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "SHA256SUMS с ../ отклоняется" "1" "$upd_rc"

printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "not-a-valid-sha256" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "SHA256SUMS с невалидным хешем отклоняется" "1" "$upd_rc"

# 8. Дубль rpm -q (2 установленные версии в rpmdb).
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" \
  FAKE_INSTALLED='0|0.128.0-1.git1111111.fc45\n0|0.128.0-2.git2056f81.fc45\n'
check "дубль rpm -q отклоняется (rc=1)" "1" "$upd_rc"
check "при дубле rpm -q dnf не вызывается" "no" "$(dnf_called)"

# 9. EVR: latest < installed и latest == installed.
printf '%s  epic-games-launcher-0.127.0-1.git0000001.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "EVR latest < installed: rc=0" "0" "$upd_rc"
check "EVR latest < installed: dnf не вызывается" "no" "$(dnf_called)"

printf '%s  epic-games-launcher-0.128.0-2.git2056f81.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "EVR latest == installed: rc=0" "0" "$upd_rc"
check "EVR latest == installed: dnf не вызывается" "no" "$(dnf_called)"

# 10. --check при доступном обновлении (с CRLF и uppercase hex).
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\r\n' "$good_sha_upper" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd_args "$script" "--check" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "--check с CRLF и uppercase hex даёт rc=0" "0" "$upd_rc"
check "--check сообщает об обновлении" "yes" "$(grep -q 'Update available:' <<<"$upd_out" && echo yes || echo no)"
check "--check не вызывает dnf" "no" "$(dnf_called)"

# 11. Ошибка evr_compare: число 2 (проверяет case -1|0|1), нечисловой вывод и rc=1.
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_EVAL_MODE=num2
check "невалидное число '2' из evr_compare отклоняется (rc=1)" "1" "$upd_rc"
check "при '2' из evr_compare dnf не вызывается" "no" "$(dnf_called)"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_EVAL_MODE=bad
check "битый вывод evr_compare отклоняется (rc=1)" "1" "$upd_rc"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_EVAL_MODE=fail
check "ошибка rpm --eval отклоняется (rc=1)" "1" "$upd_rc"
check "при ошибке rpm --eval dnf не вызывается" "no" "$(dnf_called)"

# 12. Ошибка скачивания RPM.
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_DOWNLOAD_FAIL=1
check "ошибка скачивания RPM даёт ненулевой код" "22" "$upd_rc"
check "при ошибке скачивания dnf не вызывается" "no" "$(dnf_called)"

# 13. Ошибка sha256sum.
bad_sha=$(printf '0%.0s' {1..64})
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$bad_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "несовпадение sha256sum даёт rc=1" "1" "$upd_rc"
check "при несовпадении sha256sum dnf не вызывается" "no" "$(dnf_called)"

# 14. Ошибка rpmkeys --checksig (неподписанный RPM и битая подпись).
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_RPMKEYS_MODE=unsigned
check "неподписанный RPM (digests OK без signatures OK) отклоняется (rc=1)" "1" "$upd_rc"
check "при неподписанном RPM dnf не вызывается" "no" "$(dnf_called)"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_RPMKEYS_MODE=fail
check "битая подпись RPM (rpmkeys rc=1) отклоняется (rc=1)" "1" "$upd_rc"
check "сообщение при битой подписи RPM включает диагностику rpmkeys" "yes" \
  "$(grep -q 'RPM OpenPGP signature verification failed.*SIGNATURES NOT OK' <<<"$upd_out" && echo yes || echo no)"
check "при битой подписи RPM dnf не вызывается" "no" "$(dnf_called)"

# 15. Несовпадающие метаданные пакета: NAME, ARCH, VERSION-RELEASE, EPOCH downgrade.
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_QP_META='other-pkg|x86_64|0|0.129.0-1.gitabcdef1.fc45\n'
check "чужой %{NAME} отклоняется" "1" "$upd_rc"
check "при чужом NAME dnf не вызывается" "no" "$(dnf_called)"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_QP_META='epic-games-launcher|aarch64|0|0.129.0-1.gitabcdef1.fc45\n'
check "чужой %{ARCH} отклоняется" "1" "$upd_rc"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" FAKE_QP_META='epic-games-launcher|x86_64|0|0.128.0-2.git2056f81.fc45\n'
check "несовпадение VERSION-RELEASE с именем файла отклоняется" "1" "$upd_rc"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" \
  FAKE_INSTALLED='2|0.128.0-2.git2056f81.fc45\n' \
  FAKE_QP_META='epic-games-launcher|x86_64|1|0.129.0-1.gitabcdef1.fc45\n'
check "понижение EPOCH отклоняется" "1" "$upd_rc"
check "при понижении EPOCH dnf не вызывается" "no" "$(dnf_called)"

# 16. Успешное обновление (fallback на SHA256SUMS с CRLF, uppercase hex и валидной подписью).
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\r\n' "$good_sha_upper" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "успешное обновление даёт rc=0" "0" "$upd_rc"
check "dnf upgrade вызван ровно 1 раз" "1" "$(wc -l <"$dnf_log" 2>/dev/null || echo 0)"
check "dnf получил --assumeyes, --setopt=localpkg_gpgcheck=False и путь к RPM" "yes" \
  "$(grep -q '^upgrade --assumeyes --setopt=localpkg_gpgcheck=False .*/epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm$' "$dnf_log" && echo yes || echo no)"

# 17. Мульти-Fedora: SHA256SUMS.fc44 + .asc, отклонение чужой fc45 на fc44,
# HTTP 500/сетевая ошибка curl не откатываются, невалидный %{?fedora}.
sums_fc44="$work/SHA256SUMS.fc44"
sums_fc44_sig="$work/SHA256SUMS.fc44.asc"
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc44.x86_64.rpm\n' "$good_sha" >"$sums_fc44"
sign_file "$sums_fc44" "$sums_fc44_sig"
printf '%s  epic-games-launcher-0.130.0-1.gitabcdef2.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env \
  FAKE_FEDORA=44 FAKE_EXPECT_FC=44 FAKE_EXPECT_ASC_FC=44 \
  FAKE_INSTALLED='0|0.128.0-2.git2056f81.fc44\n' \
  FAKE_FC_HTTP_STATUS=200 FAKE_FC_SUMS_FILE="$sums_fc44" \
  FAKE_ASC_FILE="$sums_fc44_sig" \
  FAKE_SUMS_FILE="$sums" \
  FAKE_QP_META='epic-games-launcher|x86_64|0|0.129.0-1.gitabcdef1.fc44\n'
check "Fedora 44 выбирает SHA256SUMS.fc44 и ставит .fc44 (rc=0)" "0" "$upd_rc"
check "Fedora 44 передаёт в dnf именно .fc44.x86_64.rpm" "yes" \
  "$(grep -q '^upgrade --assumeyes --setopt=localpkg_gpgcheck=False .*/epic-games-launcher-0.129.0-1.gitabcdef1.fc44.x86_64.rpm$' "$dnf_log" && echo yes || echo no)"

run_upd "$script" env \
  FAKE_FEDORA=44 \
  FAKE_INSTALLED='0|0.128.0-2.git2056f81.fc44\n' \
  FAKE_FC_HTTP_STATUS=404 \
  FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" \
  FAKE_QP_META='epic-games-launcher|x86_64|0|0.130.0-1.gitabcdef2.fc45\n'
check "Fedora 44 отклоняет .fc45 из fallback SHA256SUMS (rc=1)" "1" "$upd_rc"
check "сообщение при .fc45 в fallback SHA256SUMS указывает на fc44" "yes" \
  "$(grep -q 'expected one epic-games-launcher RPM for fc44 in SHA256SUMS' <<<"$upd_out" && echo yes || echo no)"
check "при чужой Fedora из SHA256SUMS dnf не вызывается" "no" "$(dnf_called)"

run_upd "$script" env \
  FAKE_FEDORA=44 \
  FAKE_INSTALLED='0|0.128.0-2.git2056f81.fc44\n' \
  FAKE_FC_HTTP_STATUS=200 FAKE_FC_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" \
  FAKE_QP_META='epic-games-launcher|x86_64|0|0.130.0-1.gitabcdef2.fc45\n'
check "Fedora 44 отклоняет .fc45 даже из SHA256SUMS.fc44 (rc=1)" "1" "$upd_rc"
check "сообщение при .fc45 в SHA256SUMS.fc44 указывает на SHA256SUMS.fc44" "yes" \
  "$(grep -q 'expected one epic-games-launcher RPM for fc44 in SHA256SUMS.fc44' <<<"$upd_out" && echo yes || echo no)"
check "при чужой Fedora из SHA256SUMS.fc44 dnf не вызывается" "no" "$(dnf_called)"

printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc44.x86_64.rpm\n' "$good_sha" >"$sums"
sign_file "$sums" "$sums_sig"
run_upd "$script" env \
  FAKE_FEDORA=44 \
  FAKE_INSTALLED='0|0.128.0-2.git2056f81.fc44\n' \
  FAKE_FC_HTTP_STATUS=500 \
  FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" \
  FAKE_QP_META='epic-games-launcher|x86_64|0|0.129.0-1.gitabcdef1.fc44\n'
check "HTTP 500 от SHA256SUMS.fc44 не откатывается на SHA256SUMS (rc=1)" "1" "$upd_rc"
check "сообщение при HTTP 500 указывает на SHA256SUMS.fc44" "yes" \
  "$(grep -q 'SHA256SUMS.fc44 returned HTTP 500' <<<"$upd_out" && echo yes || echo no)"
check "при HTTP 500 от SHA256SUMS.fc44 dnf не вызывается" "no" "$(dnf_called)"

run_upd "$script" env \
  FAKE_FEDORA=44 \
  FAKE_INSTALLED='0|0.128.0-2.git2056f81.fc44\n' \
  FAKE_FC_CURL_RC=6 \
  FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig" \
  FAKE_QP_META='epic-games-launcher|x86_64|0|0.129.0-1.gitabcdef1.fc44\n'
check "сетевая ошибка curl на SHA256SUMS.fc44 не откатывается (rc=6)" "6" "$upd_rc"
check "при сетевой ошибке curl dnf не вызывается" "no" "$(dnf_called)"

for bad_fc in "" "0" "045" "45beta"; do
  run_upd "$script" env FAKE_FEDORA="$bad_fc" FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
  check "невалидный %{?fedora}='$bad_fc' отклоняется (rc=1)" "1" "$upd_rc"
  check "сообщение для %{?fedora}='$bad_fc' указывает на unsupported Fedora" "yes" \
    "$(grep -q 'unsupported Fedora release' <<<"$upd_out" && echo yes || echo no)"
  check "при %{?fedora}='$bad_fc' dnf не вызывается" "no" "$(dnf_called)"
done
run_upd "$script" env FAKE_FEDORA_FAIL=1 FAKE_SUMS_FILE="$sums" FAKE_ASC_FILE="$sums_sig"
check "ошибка rpm --eval %{?fedora} отклоняется (rc=1)" "1" "$upd_rc"
check "сообщение при сбое rpm --eval указывает на failed to determine" "yes" \
  "$(grep -q 'failed to determine Fedora version' <<<"$upd_out" && echo yes || echo no)"
check "при сбое rpm --eval %{?fedora} dnf не вызывается" "no" "$(dnf_called)"

# 18. Защита PATH и EPIC_GAMES_UPDATE_GPG_KEY без EPIC_GAMES_UPDATE_TEST_PATH.
# Используем локальный невалидный repo (invalid.invalid), чтобы тест никогда не ходил в сеть,
# даже если пакет уже установлен на хосте.
offline_script="$work/epic-games-update-offline"
sed 's|@UPDATE_REPO@|owner/repo|g; s|https://github.com/|https://127.0.0.1:1/|g' "$raw_script" >"$offline_script"
chmod 0755 "$offline_script"
poison_bin="$work/poison-bin"
poison_log="$work/poison.log"
mkdir -p "$poison_bin"
cat >"$poison_bin/rpm" <<'EOF'
#!/usr/bin/env bash
printf 'POISON:%s\n' "$*" >>"$POISON_LOG"
exit 77
EOF
chmod 0755 "$poison_bin/rpm"
rm -f "$poison_log"
set +e
poison_out=$(env -u EPIC_GAMES_UPDATE_TEST_PATH \
  EPIC_GAMES_UPDATE_GPG_KEY="$work/no-such-override-key.asc" \
  PATH="$poison_bin:$PATH" POISON_LOG="$poison_log" \
  "$offline_script" --check 2>&1)
poison_rc=$?
set -e
check "поддельный rpm в PATH не вызывается без EPIC_GAMES_UPDATE_TEST_PATH" "no" \
  "$([[ -s $poison_log ]] && echo yes || echo no)"
check "код выхода не равен 77 от поддельного rpm" "yes" \
  "$([[ $poison_rc != 77 ]] && echo yes || echo no)"
check "EPIC_GAMES_UPDATE_GPG_KEY игнорируется без EPIC_GAMES_UPDATE_TEST_PATH" "yes" \
  "$(! grep -q 'no-such-override-key.asc' <<<"$poison_out" && echo yes || echo no)"

finish_checks
