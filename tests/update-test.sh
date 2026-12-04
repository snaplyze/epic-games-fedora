#!/usr/bin/env bash
# Автономные офлайн-тесты libexec/epic-games-update без сети и root.
# Запуск: tests/update-test.sh

set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=tests/lib.sh
source "$repo_root/tests/lib.sh"

raw_script="$repo_root/libexec/epic-games-update"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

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
while (($#)); do
  case $1 in
    --output) out=$2; shift 2 ;;
    --write-out) write_out=$2; shift 2 ;;
    --proto | --proto-redir | --retry | --connect-timeout | --max-time) shift 2 ;;
    --fail | --silent | --show-error | --location) shift ;;
    *) url=$1; shift ;;
  esac
done
if [[ $url == */SHA256SUMS ]]; then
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
  --checksig)
    exit "${FAKE_CHECKSIG_RC:-0}"
    ;;
  -qp)
    printf '%b' "${FAKE_QP_META:-epic-games-launcher|x86_64|0|0.129.0-1.gitabcdef1.fc45\n}"
    ;;
  *)
    exec /usr/bin/rpm "$@"
    ;;
esac
EOF

cat >"$fake_bin/dnf" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE_DNF_LOG"
EOF

chmod 0755 "$fake_bin/curl" "$fake_bin/rpm" "$fake_bin/dnf"

run_upd() {
  local target=$1
  shift
  rm -f "$dnf_log"
  set +e
  upd_out=$(PATH="$fake_bin:$PATH" \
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

# 1. Неподставленный @UPDATE_REPO@.
run_upd "$raw_script" env
check "неподставленный @UPDATE_REPO@ даёт rc=1" "1" "$upd_rc"
check "при @UPDATE_REPO@ dnf не вызывается" "no" "$(dnf_called)"

# 2. Неверный флаг.
run_upd_args "$script" "--bogus" env
check "неверный флаг даёт rc=2" "2" "$upd_rc"

# 3. Неустановленный пакет (rpm -q rc=1).
run_upd "$script" env FAKE_RPM_Q_FAIL=1
check "неустановленный пакет даёт rc=1" "1" "$upd_rc"
check "при неустановленном пакете сообщение понятное" "yes" \
  "$(grep -q 'is not installed' <<<"$upd_out" && echo yes || echo no)"

# 4. HTTP 404 и 500.
run_upd "$script" env FAKE_HTTP_STATUS=404
check "HTTP 404 даёт rc=0" "0" "$upd_rc"
check "HTTP 404 не вызывает dnf" "no" "$(dnf_called)"

run_upd "$script" env FAKE_HTTP_STATUS=500
check "HTTP 500 даёт rc=1" "1" "$upd_rc"
check "HTTP 500 не вызывает dnf" "no" "$(dnf_called)"

# 5. Ошибки SHA256SUMS: 0 строк, 2 строки, путь со '/' (включая с префиксом пакета), невалидный хеш.
: >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "SHA256SUMS с 0 строк даёт rc=1" "1" "$upd_rc"

{
  printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha"
  printf '%s  epic-games-launcher-0.130.0-1.gitabcdef2.fc45.x86_64.rpm\n' "$good_sha"
} >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "SHA256SUMS с 2 строками даёт rc=1" "1" "$upd_rc"

printf '%s  epic-games-launcher-sub/0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "SHA256SUMS с префиксом и '/' отклоняется" "1" "$upd_rc"

printf '%s  ../epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "SHA256SUMS с ../ отклоняется" "1" "$upd_rc"

printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "not-a-valid-sha256" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "SHA256SUMS с невалидным хешем отклоняется" "1" "$upd_rc"

# 6. Дубль rpm -q (2 установленные версии в rpmdb).
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums" \
  FAKE_INSTALLED='0|0.128.0-1.git1111111.fc45\n0|0.128.0-2.git2056f81.fc45\n'
check "дубль rpm -q отклоняется (rc=1)" "1" "$upd_rc"
check "при дубле rpm -q dnf не вызывается" "no" "$(dnf_called)"

# 7. EVR: latest < installed и latest == installed.
printf '%s  epic-games-launcher-0.127.0-1.git0000001.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "EVR latest < installed: rc=0" "0" "$upd_rc"
check "EVR latest < installed: dnf не вызывается" "no" "$(dnf_called)"

printf '%s  epic-games-launcher-0.128.0-2.git2056f81.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "EVR latest == installed: rc=0" "0" "$upd_rc"
check "EVR latest == installed: dnf не вызывается" "no" "$(dnf_called)"

# 8. --check при доступном обновлении (с CRLF и uppercase hex).
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\r\n' "$good_sha_upper" >"$sums"
run_upd_args "$script" "--check" env FAKE_SUMS_FILE="$sums"
check "--check с CRLF и uppercase hex даёт rc=0" "0" "$upd_rc"
check "--check сообщает об обновлении" "yes" "$(grep -q 'Update available:' <<<"$upd_out" && echo yes || echo no)"
check "--check не вызывает dnf" "no" "$(dnf_called)"

# 9. Ошибка evr_compare: число 2 (проверяет case -1|0|1), нечисловой вывод и rc=1.
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_EVAL_MODE=num2
check "невалидное число '2' из evr_compare отклоняется (rc=1)" "1" "$upd_rc"
check "при '2' из evr_compare dnf не вызывается" "no" "$(dnf_called)"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_EVAL_MODE=bad
check "битый вывод evr_compare отклоняется (rc=1)" "1" "$upd_rc"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_EVAL_MODE=fail
check "ошибка rpm --eval отклоняется (rc=1)" "1" "$upd_rc"
check "при ошибке rpm --eval dnf не вызывается" "no" "$(dnf_called)"

# 10. Ошибка скачивания RPM.
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_DOWNLOAD_FAIL=1
check "ошибка скачивания RPM даёт ненулевой код" "22" "$upd_rc"
check "при ошибке скачивания dnf не вызывается" "no" "$(dnf_called)"

# 11. Ошибка sha256sum.
bad_sha=$(printf '0%.0s' {1..64})
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$bad_sha" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "несовпадение sha256sum даёт rc=1" "1" "$upd_rc"
check "при несовпадении sha256sum dnf не вызывается" "no" "$(dnf_called)"

# 12. Ошибка rpm --checksig.
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\n' "$good_sha" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_CHECKSIG_RC=1
check "ошибка rpm --checksig даёт rc=1" "1" "$upd_rc"
check "при ошибке checksig dnf не вызывается" "no" "$(dnf_called)"

# 13. Несовпадающие метаданные пакета: NAME, ARCH, VERSION-RELEASE, EPOCH downgrade.
run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_QP_META='other-pkg|x86_64|0|0.129.0-1.gitabcdef1.fc45\n'
check "чужой %{NAME} отклоняется" "1" "$upd_rc"
check "при чужом NAME dnf не вызывается" "no" "$(dnf_called)"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_QP_META='epic-games-launcher|aarch64|0|0.129.0-1.gitabcdef1.fc45\n'
check "чужой %{ARCH} отклоняется" "1" "$upd_rc"

run_upd "$script" env FAKE_SUMS_FILE="$sums" FAKE_QP_META='epic-games-launcher|x86_64|0|0.128.0-2.git2056f81.fc45\n'
check "несовпадение VERSION-RELEASE с именем файла отклоняется" "1" "$upd_rc"

run_upd "$script" env FAKE_SUMS_FILE="$sums" \
  FAKE_INSTALLED='2|0.128.0-2.git2056f81.fc45\n' \
  FAKE_QP_META='epic-games-launcher|x86_64|1|0.129.0-1.gitabcdef1.fc45\n'
check "понижение EPOCH отклоняется" "1" "$upd_rc"
check "при понижении EPOCH dnf не вызывается" "no" "$(dnf_called)"

# 14. Успешное обновление (с CRLF и uppercase hex).
printf '%s  epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm\r\n' "$good_sha_upper" >"$sums"
run_upd "$script" env FAKE_SUMS_FILE="$sums"
check "успешное обновление даёт rc=0" "0" "$upd_rc"
check "dnf upgrade вызван ровно 1 раз" "1" "$(wc -l <"$dnf_log" 2>/dev/null || echo 0)"
check "dnf получил --assumeyes и путь к RPM" "yes" \
  "$(grep -q '^upgrade --assumeyes .*/epic-games-launcher-0.129.0-1.gitabcdef1.fc45.x86_64.rpm$' "$dnf_log" && echo yes || echo no)"

finish_checks
