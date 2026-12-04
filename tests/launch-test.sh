#!/usr/bin/env bash
# Тесты libexec/epic-games-launch: LD_LIBRARY_PATH, аргументы/URI, устойчивость
# к ошибке hook и активация epic-games-fedora-proton-hook.path.
# Запуск: tests/launch-test.sh

set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=tests/lib.sh
source "$repo_root/tests/lib.sh"

launch="$repo_root/libexec/epic-games-launch"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fake_bin="$work/bin"
mkdir -p "$fake_bin"

cat >"$work/fake-launcher" <<'EOF'
#!/bin/sh
printf 'LD=%s\n' "${LD_LIBRARY_PATH-UNSET}" >"$LAUNCH_OUT"
printf 'ARGC=%s\n' "$#" >>"$LAUNCH_OUT"
for arg; do
  printf 'ARG=%s\n' "$arg" >>"$LAUNCH_OUT"
done
EOF

cat >"$work/hook-ok" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"$HOOK_LOG"
EOF

cat >"$work/hook-fail" <<'EOF'
#!/bin/sh
printf 'fail:%s\n' "$*" >>"$HOOK_LOG"
exit 1
EOF

cat >"$fake_bin/systemctl" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"$SYSCTL_LOG"
if [ "${1:-}" = --user ] && [ "${2:-}" = is-enabled ]; then
  exit "${FAKE_SYSCTL_ENABLED:-0}"
fi
exit 0
EOF

chmod 0755 "$work/fake-launcher" "$work/hook-ok" "$work/hook-fail" "$fake_bin/systemctl"

export EPIC_GAMES_LAUNCHER_BIN="$work/fake-launcher"
export EPIC_GAMES_PROTON_HOOK="$work/hook-ok"
export LAUNCH_OUT="$work/out"
export HOOK_LOG="$work/hook.log"
export SYSCTL_LOG="$work/sysctl.log"

# 1. Пустой LD_LIBRARY_PATH: нет висячего ':', включённый .path запускается.
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=0 \
  "$launch" "com.epicgames.launcher://apps/foo bar?x=1&y=2" "-flag with space"
check "пустой LD_LIBRARY_PATH без висячего двоеточия" \
  "LD=/usr/lib64/epic-games-fedora/tray" "$(sed -n 1p "$LAUNCH_OUT")"
check "аргументы и URI с пробелами переданы точно" \
  "$(printf 'ARGC=2\nARG=com.epicgames.launcher://apps/foo bar?x=1&y=2\nARG=-flag with space')" \
  "$(sed -n '2,$p' "$LAUNCH_OUT")"
check "hook вызван с apply" "apply" "$(cat "$HOOK_LOG")"
check "включённый .path запущен через systemctl --user start" \
  "$(printf -- '--user is-enabled -q epic-games-fedora-proton-hook.path\n--user start epic-games-fedora-proton-hook.path')" \
  "$(cat "$SYSCTL_LOG")"

# 2. Непустой LD_LIBRARY_PATH: путь трея добавляется первым, остальное сохраняется.
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
LD_LIBRARY_PATH="/opt/a:/opt/b" PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 \
  "$launch" --arg
check "непустой LD_LIBRARY_PATH сохраняет пользовательские пути" \
  "LD=/usr/lib64/epic-games-fedora/tray:/opt/a:/opt/b" "$(sed -n 1p "$LAUNCH_OUT")"
check "отключённый пользователем .path не запускается" \
  "--user is-enabled -q epic-games-fedora-proton-hook.path" "$(cat "$SYSCTL_LOG")"

# 3. Ошибка hook не мешает запуску лаунчера.
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
EPIC_GAMES_PROTON_HOOK="$work/hook-fail" env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 \
  "$launch"
check "ошибка hook не мешает запуску лаунчера" \
  "$(printf 'LD=/usr/lib64/epic-games-fedora/tray\nARGC=0')" "$(cat "$LAUNCH_OUT")"
check "провалившийся hook вызывался" "fail:apply" "$(cat "$HOOK_LOG")"

# 4. Отсутствие systemctl в PATH не мешает запуску лаунчера.
rm -f "$LAUNCH_OUT" "$HOOK_LOG"
no_sysctl_bin="$work/no-sysctl-bin"
mkdir -p "$no_sysctl_bin"
env -u LD_LIBRARY_PATH PATH="$no_sysctl_bin" "$launch" hello
check "работа без systemctl в окружении" \
  "$(printf 'LD=/usr/lib64/epic-games-fedora/tray\nARGC=1\nARG=hello')" "$(cat "$LAUNCH_OUT")"

finish_checks
