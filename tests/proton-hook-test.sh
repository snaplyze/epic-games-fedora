#!/usr/bin/env bash
# Тесты epic-games-proton-hook и epic-games-proton-router на поддельном HOME с ненастоящими Proton.
# Запуск: tests/proton-hook-test.sh

set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=tests/lib.sh
source "$repo_root/tests/lib.sh"

hook="$repo_root/libexec/epic-games-proton-hook"
work=$(mktemp -d)
bg_pids=()
cleanup() {
  local pid
  for pid in "${bg_pids[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  wait 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT

export HOME="$work/home"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_RUNTIME_DIR="$work/run"
mkdir -p "$XDG_RUNTIME_DIR"
unset UMU_ID STORE WAYLAND_DISPLAY DISPLAY STEAM_COMPAT_INSTALL_PATH LD_LIBRARY_PATH
# Уведомление на английском, русский проверяется отдельно.
unset LANGUAGE LC_ALL LC_MESSAGES XDG_DATA_HOME
export LANG=C.UTF-8

# Поддельные notify-send, timeout, setsid и epic-games-proton для проверки подсказки.
fake_bin="$work/bin"
mkdir -p "$fake_bin"
cat >"$fake_bin/notify-send" <<NOTIFY
#!/bin/sh
after_dash=0
msg=""
for arg; do
  if [ "\$after_dash" = 1 ]; then
    msg=\$arg
    break
  fi
  case \$arg in
    --) after_dash=1 ;;
    -*) ;;
    *) msg=\$arg; break ;;
  esac
done
flock '$work/notify.lock' sh -c 'printf "%s\n" "\$1" >>"\$2"' sh "\$msg" '$work/notify.log'
echo choose
NOTIFY
cat >"$fake_bin/timeout" <<TIMEOUT
#!/bin/sh
printf '%s\n' "\$1" >>'$work/timeout.log'
exec /usr/bin/timeout "\$@"
TIMEOUT
# По умолчанию синхронный setsid для детерминированных проверок; в позитивном
# кейсе подсказки включается настоящий /usr/bin/setsid (FAKE_SETSID_REAL=1).
cat >"$fake_bin/setsid" <<SETSID
#!/bin/sh
if [ "\${FAKE_SETSID_REAL:-0}" = 1 ]; then
  exec /usr/bin/setsid "\$@"
fi
[ "\${1:-}" = -f ] && shift
exec "\$@"
SETSID
cat >"$fake_bin/epic-games-proton" <<OPEN
#!/bin/sh
printf '%s|%s\n' "\${EPIC_GAMES_PROTON_ROUTER_ACTIVE:-unset}" "\${LD_LIBRARY_PATH-UNSET}" >'$work/opened.tmp'
mv -f '$work/opened.tmp' '$work/opened'
OPEN
chmod 0755 "$fake_bin/notify-send" "$fake_bin/timeout" "$fake_bin/setsid" "$fake_bin/epic-games-proton"
export PATH="$fake_bin:$PATH"

runtime_root="$HOME/.local/share/com.epicgames.eglv2/compat/runtime"
app=525aa0efd70f4399b9f64bcd2a5b38c7
export STEAM_COMPAT_DATA_PATH="$HOME/.local/share/com.epicgames.eglv2/compat/compatdata/$app"
conf="$XDG_CONFIG_HOME/epic-games-fedora/proton.conf"
result="$work/result"

# Поддельный Proton пишет, кто он, аргументы, UMU_ID/STORE и LD_LIBRARY_PATH.
fake_proton() {
  local dir=$1 name=$2
  mkdir -p "$dir"
  cat >"$dir/proton" <<EOF
#!/bin/sh
printf '%s|%s|%s|%s\n' '$name' "\$*" "\${UMU_ID:-}" "\${STORE:-}" > '$result'
printf '%s\n' "\${LD_LIBRARY_PATH-UNSET}" > '$work/proton.ld'
EOF
  chmod 0755 "$dir/proton"
}

run_game() {
  rm -f "$result" "$work/proton.ld"
  "$runtime_root/GE-Proton10-34/proton" waitforexitandrun 'C:\game.exe' -arg
  cat "$result"
}

wait_for_file() {
  local tries=100
  while ((tries--)); do
    [[ -e $1 ]] && return 0
    sleep 0.02
  done
  return 1
}

# Epic runtime и два сторонних Proton.
fake_proton "$runtime_root/GE-Proton10-34" epic-ge
echo "1 GE-Proton10-34" >"$runtime_root/GE-Proton10-34/version"
dw="$work/protons/DW-Proton Latest"
fake_proton "$dw" dw
mkdir -p "$dw/protonfixes"
printf 'Zenless Zone Zero,egs,%s,umu-825cd0b5286c404289d456d47561cc1a,,,\n' "$app" >"$dw/protonfixes/umu-database.csv"
plain="$work/protons/Proton 10.0"
fake_proton "$plain" valve

# Незаконченная распаковка: нет version.
fake_proton "$runtime_root/GE-Proton11-1" epic-ge11

"$hook" apply >/dev/null
check "status после apply" "$(printf 'GE-Proton10-34\tactive\nGE-Proton11-1\tincomplete')" "$("$hook" status)"
check "оригинал сохранён как proton.epic" "yes" "$(grep -q epic-ge "$runtime_root/GE-Proton10-34/proton.epic" && echo yes)"

check "без настройки запускается Proton от Epic" "epic-ge|waitforexitandrun C:\\game.exe -arg||" "$(run_game)"

mkdir -p "$(dirname "$conf")"
printf 'default=%s\n' "$dw" >"$conf"
check "default=DW, UMU_ID из базы DW" \
  "dw|waitforexitandrun C:\\game.exe -arg|umu-825cd0b5286c404289d456d47561cc1a|egs" "$(run_game)"

printf 'default=%s\ngame.%s=%s\n' "$dw" "$app" "$plain" >"$conf"
check "настройка игры важнее default, без protonfixes окружение не трогаем" \
  "valve|waitforexitandrun C:\\game.exe -arg||" "$(run_game)"

printf 'default=%s\ngame.%s=epic\n' "$dw" "$app" >"$conf"
check "game=epic" "epic-ge|waitforexitandrun C:\\game.exe -arg||" "$(run_game)"

printf 'default=%s\ngame.%s=default\n' "$dw" "$app" >"$conf"
check "game=default берёт default" \
  "dw|waitforexitandrun C:\\game.exe -arg|umu-825cd0b5286c404289d456d47561cc1a|egs" "$(run_game)"

printf 'default=/nonexistent/proton\n' >"$conf"
check "пропавший Proton: откат на Epic" "epic-ge|waitforexitandrun C:\\game.exe -arg||" "$(run_game)"
check "откат записан в лог" "yes" "$(grep -q '/nonexistent/proton/proton not found' "$XDG_STATE_HOME/epic-games-fedora/proton.log" && echo yes)"

# Пользовательский LD_LIBRARY_PATH доходит до Proton без изменений.
printf 'default=%s\n' "$dw" >"$conf"
LD_LIBRARY_PATH="/opt/pre space:/opt/glob*" run_game >/dev/null
check "LD_LIBRARY_PATH передан стороннему Proton без изменений" "/opt/pre space:/opt/glob*" "$(cat "$work/proton.ld")"
rm -f "$conf"
LD_LIBRARY_PATH="/opt/pre space:/opt/glob*" run_game >/dev/null
check "LD_LIBRARY_PATH передан Proton от Epic без изменений" "/opt/pre space:/opt/glob*" "$(cat "$work/proton.ld")"

# Epic заново распаковал Proton поверх заглушки.
fake_proton "$runtime_root/GE-Proton10-34" epic-ge-new
"$hook" apply >/dev/null
check "новый оригинал Epic подхвачен" "yes" "$(grep -q epic-ge-new "$runtime_root/GE-Proton10-34/proton.epic" && echo yes)"
rm -f "$conf"
check "повторный apply не ломает запуск" "epic-ge-new|waitforexitandrun C:\\game.exe -arg||" "$(run_game)"

# AUD-07: поведенческий тест удаления пакета/роутера на копии пары hook+router при default=$dw.
alt_libexec="$work/alt-libexec"
mkdir -p "$alt_libexec"
cp "$repo_root/libexec/epic-games-proton-hook" "$repo_root/libexec/epic-games-proton-router" "$alt_libexec/"
chmod 0755 "$alt_libexec/epic-games-proton-hook" "$alt_libexec/epic-games-proton-router"
printf 'default=%s\n' "$dw" >"$conf"
"$alt_libexec/epic-games-proton-hook" apply >/dev/null
check "с альтернативным роутером при default=DW запускается DW" \
  "dw|waitforexitandrun C:\\game.exe -arg|umu-825cd0b5286c404289d456d47561cc1a|egs" "$(run_game)"
rm -f "$alt_libexec/epic-games-proton-router"
check "после удаления роутера заглушка откатывается на proton.epic" \
  "epic-ge-new|waitforexitandrun C:\\game.exe -arg||" "$(run_game)"
"$hook" apply >/dev/null
check "apply восстанавливает путь роутера и выбор DW" \
  "dw|waitforexitandrun C:\\game.exe -arg|umu-825cd0b5286c404289d456d47561cc1a|egs" "$(run_game)"
rm -f "$conf"

# --wait дожидается распаковки (быстрый backoff из AUD-01, без долгого sleep).
(sleep 0.1; echo "1 GE-Proton11-1" >"$runtime_root/GE-Proton11-1/version") &
bg_pids+=("$!")
/usr/bin/timeout 15 "$hook" apply --wait >/dev/null
wait "${bg_pids[-1]}"
bg_pids=()
check "--wait дождался runtime" "$(printf 'GE-Proton10-34\tactive\nGE-Proton11-1\tactive')" "$("$hook" status)"

# Подсказка о выборе Proton: реальный setsid в позитивном кейсе + синхронный setsid для негативных.
export WAYLAND_DISPLAY=test-display
export STEAM_COMPAT_INSTALL_PATH=/games/ZenlessZoneZero
rm -f "$conf" "$work/notify.log" "$work/opened"
rm -rf "$XDG_STATE_HOME/epic-games-fedora/hint-shown"
FAKE_SETSID_REAL=1 LD_LIBRARY_PATH="/opt/keep" run_game >/dev/null
wait_for_file "$work/opened" || true
check "подсказка при первом запуске (реальный setsid)" "ZenlessZoneZero is running on Epic's GE-Proton" "$(cat "$work/notify.log" 2>/dev/null)"
check "кнопка в подсказке открывает окно без флага рекурсии" "unset|/opt/keep" "$(cat "$work/opened" 2>/dev/null)"

# Негативные проверки подсказки выполняются с синхронным setsid без sleep.
rm -f "$work/notify.log"
run_game >/dev/null
check "второй запуск без подсказки" "" "$(cat "$work/notify.log" 2>/dev/null)"

printf 'default=%s\n' "$dw" >"$conf"
rm -rf "$XDG_STATE_HOME/epic-games-fedora/hint-shown"
(export LANG=ru_RU.UTF-8; run_game >/dev/null)
check "подсказка по-русски называет Proton по умолчанию" "ZenlessZoneZero запущена через DW-Proton Latest" "$(cat "$work/notify.log" 2>/dev/null)"

rm -f "$work/notify.log"
printf 'game.%s=%s\n' "$app" "$dw" >"$conf"
rm -rf "$XDG_STATE_HOME/epic-games-fedora/hint-shown"
run_game >/dev/null
check "свой Proton у игры: без подсказки" "" "$(cat "$work/notify.log" 2>/dev/null)"
unset WAYLAND_DISPLAY STEAM_COMPAT_INSTALL_PATH

# --- AUD-01: гонки, атомарность, симлинки, рекурсия, неисполняемый proton ---
race_dir="$runtime_root/GE-Proton-Race"
fake_proton "$race_dir" epic-race
echo "1 GE-Proton-Race" >"$race_dir/version"
race_pids=()
race_rc=0
for _ in $(seq 1 10); do
  "$hook" apply >/dev/null 2>&1 &
  race_pids+=("$!")
  bg_pids+=("$!")
done
for pid in "${race_pids[@]}"; do
  wait "$pid" || race_rc=1
done
bg_pids=()
check "10 параллельных apply завершились без ошибок" "0" "$race_rc"
check "после гонки proton.epic содержит оригинал, а не заглушку" "yes" \
  "$(grep -q epic-race "$race_dir/proton.epic" && ! grep -q '# epic-games-fedora proton stub' "$race_dir/proton.epic" && echo yes)"
shopt -s nullglob
race_leftovers=("$race_dir"/.proton.*)
shopt -u nullglob
check "после гонки нет остаточных временных файлов" "0" "${#race_leftovers[@]}"

# Оборванное состояние: есть version и proton.epic, нет proton.
broken_dir="$runtime_root/GE-Proton-Recover"
fake_proton "$broken_dir" epic-recover
mv "$broken_dir/proton" "$broken_dir/proton.epic"
echo "1 GE-Proton-Recover" >"$broken_dir/version"
"$hook" apply >/dev/null
recover_status=$("$hook" status)
check "восстановление состояния без proton" "yes" \
  "$(grep -q '# epic-games-fedora proton stub' "$broken_dir/proton" && grep -qxF "$(printf 'GE-Proton-Recover\tactive')" <<<"$recover_status" && echo yes)"

# Повреждённый proton.epic (содержит заглушку): status != active, роутер не зацикливается.
rm -f "$conf"
loop_dir="$runtime_root/GE-Proton-Loop"
mkdir -p "$loop_dir"
cp "$runtime_root/GE-Proton10-34/proton" "$loop_dir/proton"
cp "$runtime_root/GE-Proton10-34/proton" "$loop_dir/proton.epic"
chmod 0755 "$loop_dir/proton" "$loop_dir/proton.epic"
echo "1 GE-Proton-Loop" >"$loop_dir/version"
loop_status=$("$hook" status | awk -F'\t' '$1 == "GE-Proton-Loop" { print $2 }')
check "при заглушке в proton.epic status не active" "no" "$([[ $loop_status == active ]] && echo yes || echo no)"
rm -f "$XDG_STATE_HOME/epic-games-fedora/proton.log"
set +e
/usr/bin/timeout 5 "$loop_dir/proton" waitforexitandrun 'C:\loop.exe' >/dev/null 2>&1
loop_rc=$?
set -e
check "роутер прерывает рекурсию без таймаута (rc=1)" "1" "$loop_rc"
check "рекурсия записана в лог" "yes" "$(grep -qi 'recursive' "$XDG_STATE_HOME/epic-games-fedora/proton.log" 2>/dev/null && echo yes)"
rm -rf "$loop_dir"

# Симлинк вместо proton и неисполняемый proton отклоняются.
sym_target="$work/sym-target"
printf '#!/bin/sh\necho untouched\n' >"$sym_target"
chmod 0755 "$sym_target"
sym_dir="$runtime_root/GE-Proton-Symlink"
mkdir -p "$sym_dir"
ln -s "$sym_target" "$sym_dir/proton"
echo "1 GE-Proton-Symlink" >"$sym_dir/version"
"$hook" apply >/dev/null 2>&1
sym_status=$("$hook" status)
check "симлинк proton не перезаписывается и не активируется" "yes" \
  "$([[ -L $sym_dir/proton ]] && grep -q untouched "$sym_target" && ! grep -qxF "$(printf 'GE-Proton-Symlink\tactive')" <<<"$sym_status" && echo yes)"
rm -rf "$sym_dir"

noexec_dir="$runtime_root/GE-Proton-NoExec"
mkdir -p "$noexec_dir"
printf '#!/bin/sh\necho noexec\n' >"$noexec_dir/proton"
chmod 0644 "$noexec_dir/proton"
echo "1 GE-Proton-NoExec" >"$noexec_dir/version"
"$hook" apply >/dev/null 2>&1
check "неисполняемый proton считается incomplete" "incomplete" \
  "$("$hook" status | awk -F'\t' '$1 == "GE-Proton-NoExec" { print $2 }')"
rm -rf "$noexec_dir"

# --- AUD-03: RFC 4180 CSV и CRLF в umu-database.csv ---
{
  printf 'Zenless Zone Zero,egs,%s,umu-825cd0b5286c404289d456d47561cc1a,,,\n' "$app"
  printf '"Alan Wake, Remastered",egs,app_comma,umu-999999,,,\n'
  printf '"Game ""Quoted"", Deluxe","egs","app_quoted","umu-777777",,,\n'
  printf 'Short Game,egs,app_crlf,umu-444444\r\n'
} >"$dw/protonfixes/umu-database.csv"
printf 'default=%s\n' "$dw" >"$conf"

check "CSV: запятая в кавычках" "dw|waitforexitandrun C:\\game.exe -arg|umu-999999|egs" \
  "$(STEAM_COMPAT_DATA_PATH="$work/compat/app_comma" run_game)"
check "CSV: экранированные кавычки и поля в кавычках" "dw|waitforexitandrun C:\\game.exe -arg|umu-777777|egs" \
  "$(STEAM_COMPAT_DATA_PATH="$work/compat/app_quoted" run_game)"
check "CSV: 4 колонки с CRLF без \\r" "dw|waitforexitandrun C:\\game.exe -arg|umu-444444|egs" \
  "$(STEAM_COMPAT_DATA_PATH="$work/compat/app_crlf" run_game)"
check "CSV: фоллбэк umu-default при отсутствии в базе" "dw|waitforexitandrun C:\\game.exe -arg|umu-default|egs" \
  "$(STEAM_COMPAT_DATA_PATH="$work/compat/app_missing" run_game)"
check "CSV: сохранён заданный UMU_ID" "dw|waitforexitandrun C:\\game.exe -arg|umu-preset|" \
  "$(UMU_ID=umu-preset STEAM_COMPAT_DATA_PATH="$work/compat/app_comma" run_game)"

chmod 000 "$dw/protonfixes/umu-database.csv"
rm -f "$XDG_STATE_HOME/epic-games-fedora/proton.log"
check "CSV: нечитаемый файл откатывает на umu-default" "dw|waitforexitandrun C:\\game.exe -arg|umu-default|egs" \
  "$(STEAM_COMPAT_DATA_PATH="$work/compat/app_comma" run_game)"
check "CSV: нечитаемый файл логируется" "yes" \
  "$(grep -q 'umu-database.csv' "$XDG_STATE_HOME/epic-games-fedora/proton.log" 2>/dev/null && echo yes)"
chmod 0644 "$dw/protonfixes/umu-database.csv"

# --- AUD-12: --, -f && -x, глаголы/app_name, атомарный hint-shown, timeout ---
dir_proton="$work/protons/DirProton"
mkdir -p "$dir_proton/proton"
printf 'default=%s\n' "$dir_proton" >"$conf"
check "каталог вместо файла proton: откат на Epic" "epic-ge-new|waitforexitandrun C:\\game.exe -arg||" "$(run_game)"

printf 'game.-dash-app=%s\n' "$plain" >"$conf"
dash_err="$work/dash.err"
dash_out=$(STEAM_COMPAT_DATA_PATH="-dash-app" run_game 2>"$dash_err")
check "STEAM_COMPAT_DATA_PATH начинающийся с - маршрутизируется по app_name" "valve|waitforexitandrun C:\\game.exe -arg||" "$dash_out"
check "STEAM_COMPAT_DATA_PATH начинающийся с - без ошибок в stderr" "" "$(cat "$dash_err")"

export WAYLAND_DISPLAY=test-display
rm -f "$conf" "$work/notify.log" "$work/opened" "$work/timeout.log"
rm -rf "$XDG_STATE_HOME/epic-games-fedora/hint-shown"

STEAM_COMPAT_INSTALL_PATH=/games/TestGame "$runtime_root/GE-Proton10-34/proton" getcompatpath >/dev/null
check "служебный глагол getcompatpath не создаёт hint-shown" "no" \
  "$([[ -e $XDG_STATE_HOME/epic-games-fedora/hint-shown/$app ]] && echo yes || echo no)"

(unset STEAM_COMPAT_DATA_PATH; STEAM_COMPAT_INSTALL_PATH=/games/TestGame run_game >/dev/null)
check "unknown app_name не создаёт hint-shown/unknown" "no" \
  "$([[ -e $XDG_STATE_HOME/epic-games-fedora/hint-shown/unknown ]] && echo yes || echo no)"

STEAM_COMPAT_INSTALL_PATH='/games/-u=critical' run_game >/dev/null
check "имя игры -u=critical не трактуется как опция notify-send" "-u=critical is running on Epic's GE-Proton" \
  "$(cat "$work/notify.log" 2>/dev/null)"
check "notify-send запущен через timeout" "120" "$(head -n 1 "$work/timeout.log" 2>/dev/null)"

# Параллельный старт одной игры даёт ровно 1 уведомление (с синхронным setsid без sleep-ожидания).
rm -f "$work/notify.log" "$work/opened"
rm -rf "$XDG_STATE_HOME/epic-games-fedora/hint-shown"
p_pids=()
for _ in $(seq 1 5); do
  STEAM_COMPAT_INSTALL_PATH=/games/ParallelGame "$runtime_root/GE-Proton10-34/proton" waitforexitandrun 'C:\p.exe' >/dev/null &
  p_pids+=("$!")
  bg_pids+=("$!")
done
for pid in "${p_pids[@]}"; do wait "$pid"; done
bg_pids=()
check "5 параллельных стартов дают ровно 1 подсказку" "1" "$(wc -l <"$work/notify.log" 2>/dev/null || echo 0)"
unset WAYLAND_DISPLAY STEAM_COMPAT_INSTALL_PATH

# --- AUD-10: контракт proton.conf (CRLF, key=, =, \, #, default=default, относительный XDG_CONFIG_HOME) ---
eq_proton="$work/protons/Proton=Custom\\Path"
fake_proton "$eq_proton" eq-proton
printf '# comment\r\ndefault=%s\r\ndefault=\r\ndefault=default\r\ngame.%s=%s\r\ngame.%s=\r\n' \
  "$dw" "$app" "$eq_proton" "$app" >"$conf"
check "proton.conf: CRLF, пустое key=, default=default, '=' и '\\' в пути" \
  "eq-proton|waitforexitandrun C:\\game.exe -arg||" "$(run_game)"

printf 'default=%s\r\ndefault=default\r\n# game.%s=epic\r\n' "$dw" "$app" >"$conf"
check "proton.conf: комментарии, CRLF и игнорирование default=default" \
  "dw|waitforexitandrun C:\\game.exe -arg|umu-825cd0b5286c404289d456d47561cc1a|egs" "$(run_game)"

check "относительный XDG_CONFIG_HOME игнорируется (используется HOME/.config)" \
  "dw|waitforexitandrun C:\\game.exe -arg|umu-825cd0b5286c404289d456d47561cc1a|egs" \
  "$(XDG_CONFIG_HOME="relative/dir" run_game)"

# --- AUD-13: apply --status возвращает чистый формат status за один вызов и совпадает со status ---
rm -f "$conf"
status_dir="$runtime_root/GE-Proton-ApplyStatus"
fake_proton "$status_dir" epic-as
echo "1 GE-Proton-ApplyStatus" >"$status_dir/version"
inact_sym_dir="$runtime_root/GE-Proton-SymEpic"
fake_proton "$inact_sym_dir" epic-se
echo "1 GE-Proton-SymEpic" >"$inact_sym_dir/version"
ln -s /nonexistent "$inact_sym_dir/proton.epic"
apply_status_out=$("$hook" apply --status 2>/dev/null)
pure_status_out=$("$hook" status)
check "apply --status активирует новый runtime и выводит чистый status" "yes" \
  "$(grep -qxF "$(printf 'GE-Proton-ApplyStatus\tactive')" <<<"$apply_status_out" && ! grep -q 'Proton selection installed' <<<"$apply_status_out" && echo yes)"
check "apply --status совпадает со status (включая inactive на симлинке proton.epic)" \
  "$pure_status_out" "$apply_status_out"
rm -rf "$status_dir" "$inact_sym_dir"

# --- #77: каталог данных Epic следует абсолютному XDG_DATA_HOME, как в EGLv2 ---
xdg_data="$work/xdg data"
xdg_runtime="$xdg_data/com.epicgames.eglv2/compat/runtime/GE-Proton-Xdg"
fake_proton "$xdg_runtime" epic-xdg
echo "1 GE-Proton-Xdg" >"$xdg_runtime/version"
default_status=$("$hook" status)
check "apply подключает runtime в XDG_DATA_HOME" "$(printf 'GE-Proton-Xdg\tactive')" \
  "$(XDG_DATA_HOME="$xdg_data" "$hook" apply --status 2>/dev/null)"
check "игра из XDG_DATA_HOME идёт через роутер" "epic-xdg|run x|| yes" \
  "$("$xdg_runtime/proton" run x && tr '\n' ' ' <"$result"; grep -q 'proton=epic:GE-Proton-Xdg verb=run' "$XDG_STATE_HOME/epic-games-fedora/proton.log" && echo yes)"
check "относительный XDG_DATA_HOME игнорируется" "$default_status" \
  "$(cd "$work" && XDG_DATA_HOME="xdg data" "$hook" status)"
check "пустой XDG_DATA_HOME означает ~/.local/share" "$default_status" "$(XDG_DATA_HOME="" "$hook" status)"

# --- AUD-22: ротация proton.log -> proton.log.1 при >256 KiB и пути с хвостовыми '/' ---
rot_log="$XDG_STATE_HOME/epic-games-fedora/proton.log"
mkdir -p "$(dirname "$rot_log")"
rm -f "$rot_log" "$rot_log.1" "$conf"
{ printf 'OLD-LOG-LINE\n'; head -c 270000 /dev/zero | tr '\0' 'x'; printf '\n'; } >"$rot_log"
check "хвостовые '/' в STEAM_COMPAT_DATA_PATH не ломают app_name" \
  "epic-ge-new|waitforexitandrun C:\\game.exe -arg||" \
  "$(STEAM_COMPAT_DATA_PATH="$work/prefixes/$app///" run_game)"
check "proton.log >256 KiB ротируется в proton.log.1" "yes" \
  "$([[ -f $rot_log.1 ]] && grep -q 'OLD-LOG-LINE' "$rot_log.1" && echo yes || echo no)"
check "новый proton.log после ротации меньше 256 KiB и содержит свежую запись" "yes" \
  "$(sz=$(wc -c <"$rot_log"); ((sz > 0 && sz < 262144)) && grep -q "app=$app " "$rot_log" && echo yes || echo no)"

finish_checks
