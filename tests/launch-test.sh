#!/usr/bin/env bash
# Тесты libexec/epic-games-launch: LD_LIBRARY_PATH, аргументы/URI, устойчивость
# к ошибке hook, активация .path и предпроверка runtime без лишнего форка hook.
# Запуск: tests/launch-test.sh

set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=tests/lib.sh
source "$repo_root/tests/lib.sh"

launch="$repo_root/libexec/epic-games-launch"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fake_bin="$work/bin"
home_dir="$work/home"
rt_root="$home_dir/.local/share/com.epicgames.eglv2/compat/runtime"
mkdir -p "$fake_bin" "$home_dir"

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

export HOME="$home_dir"
unset XDG_DATA_HOME
export EPIC_GAMES_LAUNCHER_BIN="$work/fake-launcher"
export EPIC_GAMES_PROTON_HOOK="$work/hook-ok"
export LAUNCH_OUT="$work/out"
export HOOK_LOG="$work/hook.log"
export SYSCTL_LOG="$work/sysctl.log"

hook_called() {
  [[ -s $HOOK_LOG ]] && cat "$HOOK_LOG" || echo "none"
}

write_stub_runtime() {
  local dir=$1 router_path=$2
  mkdir -p "$dir"
  printf '1\n' >"$dir/version"
  cat >"$dir/proton.epic" <<'EOF'
#!/bin/sh
exit 0
EOF
  cat >"$dir/proton" <<EOF
#!/bin/sh
# epic-games-fedora proton stub
# Создано epic-games-proton-hook. Оригинальный Proton от Epic: proton.epic рядом.
router='${router_path}'
if [ -x "\$router" ]; then
  exec "\$router" "\$0" "\$@"
fi
exec "\$(dirname -- "\$0")/proton.epic" "\$@"
EOF
  chmod 0755 "$dir/proton" "$dir/proton.epic"
}

# 1. Нет каталога runtime: 0 вызовов hook, LD_LIBRARY_PATH не появляется, включённый .path запускается.
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=0 \
  "$launch" "com.epicgames.launcher://apps/foo bar?x=1&y=2" "-flag with space"
check "незаданный LD_LIBRARY_PATH остаётся незаданным" \
  "LD=UNSET" "$(sed -n 1p "$LAUNCH_OUT")"
check "аргументы и URI с пробелами переданы точно" \
  "$(printf 'ARGC=2\nARG=com.epicgames.launcher://apps/foo bar?x=1&y=2\nARG=-flag with space')" \
  "$(sed -n '2,$p' "$LAUNCH_OUT")"
check "без каталога runtime hook не вызывается" "none" "$(hook_called)"
check "включённый .path запущен через systemctl --user start" \
  "$(printf -- '--user is-enabled -q epic-games-fedora-proton-hook.path\n--user start epic-games-fedora-proton-hook.path')" \
  "$(cat "$SYSCTL_LOG")"

# 2. Непустой LD_LIBRARY_PATH и актуальные заглушки runtime: 0 вызовов hook, отключённый .path не стартует.
write_stub_runtime "$rt_root/GE-Proton10-1" "$work/epic-games-proton-router"
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
LD_LIBRARY_PATH="/opt/a:/opt/b" PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 \
  "$launch" --arg
check "пользовательский LD_LIBRARY_PATH передан без изменений" \
  "LD=/opt/a:/opt/b" "$(sed -n 1p "$LAUNCH_OUT")"
check "отключённый пользователем .path не запускается" \
  "--user is-enabled -q epic-games-fedora-proton-hook.path" "$(cat "$SYSCTL_LOG")"
check "при актуальной заглушке hook не вызывается" "none" "$(hook_called)"

# 3. Новый неподключённый runtime (нет proton.epic): hook вызывается с apply.
mkdir -p "$rt_root/GE-Proton10-2"
printf '1\n' >"$rt_root/GE-Proton10-2/version"
printf '#!/bin/sh\nexit 0\n' >"$rt_root/GE-Proton10-2/proton"
chmod 0755 "$rt_root/GE-Proton10-2/proton"
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
check "при неподключённом runtime hook вызывается с apply" "apply" "$(hook_called)"
rm -rf "$rt_root/GE-Proton10-2"

# 4. Устаревший путь router= в заглушке: hook вызывается с apply.
write_stub_runtime "$rt_root/GE-Proton10-3" "/old/path/epic-games-proton-router"
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
check "при устаревшем router= в заглушке hook вызывается с apply" "apply" "$(hook_called)"
rm -rf "$rt_root/GE-Proton10-3"

# 5. Оборванное состояние (нет proton при живом proton.epic): hook вызывается с apply.
write_stub_runtime "$rt_root/GE-Proton10-4" "$work/epic-games-proton-router"
rm -f "$rt_root/GE-Proton10-4/proton"
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
check "при оборванном состоянии без proton hook вызывается с apply" "apply" "$(hook_called)"

# 6. Ошибка hook (на требующем восстановления runtime) не мешает запуску лаунчера.
rm -f "$LAUNCH_OUT" "$HOOK_LOG" "$SYSCTL_LOG"
EPIC_GAMES_PROTON_HOOK="$work/hook-fail" env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 \
  "$launch"
check "ошибка hook не мешает запуску лаунчера" \
  "$(printf 'LD=UNSET\nARGC=0')" "$(cat "$LAUNCH_OUT")"
check "провалившийся hook вызывался" "fail:apply" "$(hook_called)"
rm -rf "$rt_root/GE-Proton10-4"

# 7. Дополнительные граничные случаи предпроверки (пустой runtime, битый proton.epic,
# обрезанная заглушка, симлинки runtime/hook и относительный путь hook).
rm -rf "$rt_root"
mkdir -p "$rt_root"
rm -f "$LAUNCH_OUT" "$HOOK_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
check "при пустом каталоге runtime hook не вызывается" "none" "$(hook_called)"

write_stub_runtime "$rt_root/GE-Proton-BadOrig" "$work/epic-games-proton-router"
cp "$rt_root/GE-Proton-BadOrig/proton" "$rt_root/GE-Proton-BadOrig/proton.epic"
rm -f "$LAUNCH_OUT" "$HOOK_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
check "при заглушке внутри proton.epic hook вызывается с apply" "apply" "$(hook_called)"
rm -rf "$rt_root/GE-Proton-BadOrig"

write_stub_runtime "$rt_root/GE-Proton-Trunc" "$work/epic-games-proton-router"
head -n 4 "$rt_root/GE-Proton-Trunc/proton" >"$rt_root/GE-Proton-Trunc/proton.tmp"
mv "$rt_root/GE-Proton-Trunc/proton.tmp" "$rt_root/GE-Proton-Trunc/proton"
chmod 0755 "$rt_root/GE-Proton-Trunc/proton"
rm -f "$LAUNCH_OUT" "$HOOK_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
check "при обрезанной заглушке hook вызывается с apply" "apply" "$(hook_called)"
rm -rf "$rt_root/GE-Proton-Trunc"

write_stub_runtime "$rt_root/GE-Proton-Good" "$work/epic-games-proton-router"
ln -s "$rt_root/GE-Proton-Good" "$rt_root/GE-Proton-SymDir"
rm -f "$LAUNCH_OUT" "$HOOK_LOG"
env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
check "симлинк-каталог runtime игнорируется и не вызывает hook" "none" "$(hook_called)"
rm -f "$rt_root/GE-Proton-SymDir"

ln -s "$work/hook-ok" "$work/hook-link"
rm -f "$LAUNCH_OUT" "$HOOK_LOG"
EPIC_GAMES_PROTON_HOOK="$work/hook-link" env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
check "при симлинке EPIC_GAMES_PROTON_HOOK предпроверка делегирует hook apply" "apply" "$(hook_called)"
rm -f "$work/hook-link"

rm -f "$LAUNCH_OUT" "$HOOK_LOG"
(
  cd "$work"
  EPIC_GAMES_PROTON_HOOK="./hook-ok" env -u LD_LIBRARY_PATH PATH="$fake_bin:$PATH" FAKE_SYSCTL_ENABLED=1 "$launch"
)
check "при относительном EPIC_GAMES_PROTON_HOOK предпроверка делегирует hook apply" "apply" "$(hook_called)"
rm -rf "$rt_root/GE-Proton-Good"

# 8. Каталог данных Epic: абсолютный XDG_DATA_HOME, иначе ~/.local/share (как в EGLv2).
rm -rf "$rt_root"
xdg_rt="$work/xdg data/com.epicgames.eglv2/compat/runtime/GE-Proton10-5"
mkdir -p "$xdg_rt"
printf '1\n' >"$xdg_rt/version"
printf '#!/bin/sh\nexit 0\n' >"$xdg_rt/proton"
chmod 0755 "$xdg_rt/proton"
rm -f "$HOOK_LOG"
XDG_DATA_HOME="$work/xdg data" PATH="$fake_bin:$PATH" "$launch"
check "неподключённый runtime найден в XDG_DATA_HOME" "apply" "$(hook_called)"
rm -f "$HOOK_LOG"
(cd "$work" && XDG_DATA_HOME="xdg data" PATH="$fake_bin:$PATH" "$launch")
check "относительный XDG_DATA_HOME игнорируется" "none" "$(hook_called)"
mkdir -p "$rt_root"
mv "$xdg_rt" "$rt_root/"
rm -f "$HOOK_LOG"
XDG_DATA_HOME="" PATH="$fake_bin:$PATH" "$launch"
check "пустой XDG_DATA_HOME означает ~/.local/share" "apply" "$(hook_called)"
rm -rf "$rt_root"

# 9. Отсутствие systemctl в PATH не мешает запуску лаунчера.
rm -f "$LAUNCH_OUT" "$HOOK_LOG"
no_sysctl_bin="$work/no-sysctl-bin"
mkdir -p "$no_sysctl_bin"
env -u LD_LIBRARY_PATH PATH="$no_sysctl_bin" "$launch" hello
check "работа без systemctl в окружении" \
  "$(printf 'LD=UNSET\nARGC=1\nARG=hello')" "$(cat "$LAUNCH_OUT")"

finish_checks
