#!/usr/bin/env bash
# Проверка подменной библиотеки трея (на живом столе или автоматически под xvfb-run).
# Собирает библиотеку и тестовую программу, которая грузит трей как Tauri
# (dlopen по имени, dlsym), и проверяет контракт меню, локалей и open_chooser.
# Запуск: tests/tray-shim-check.sh

set -euo pipefail

if [[ -z ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]]; then
  if command -v xvfb-run >/dev/null 2>&1; then
    exec xvfb-run -a -- "$(readlink -f -- "${BASH_SOURCE[0]}")" "$@"
  fi
  echo "tray-shim-check: нет DISPLAY/WAYLAND_DISPLAY и не найден xvfb-run" >&2
  exit 1
fi

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=tests/lib.sh
source "$repo_root/tests/lib.sh"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

"$repo_root/tray/build.sh" "$work/tray"

cat >"$work/probe.c" <<'EOF'
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <gtk/gtk.h>

typedef void *(*new_fn)(const char *, const char *, int);
typedef void (*status_fn)(void *, int);
typedef void (*menu_fn)(void *, GtkMenu *);
typedef GtkMenu *(*get_menu_fn)(void *);

static GtkWidget *make_menu(const char *a, const char *b) {
  GtkWidget *menu = gtk_menu_new();
  const char *labels[] = {a, b};
  for (int i = 0; i < 2; i++) {
    GtkWidget *item = gtk_menu_item_new_with_label(labels[i]);
    gtk_widget_show(item);
    gtk_menu_shell_append(GTK_MENU_SHELL(menu), item);
  }
  return menu;
}

static void print_menu(const char *prefix, GtkWidget *menu) {
  GList *children = gtk_container_get_children(GTK_CONTAINER(menu));
  for (GList *l = children; l != NULL; l = l->next) {
    if (GTK_IS_SEPARATOR_MENU_ITEM(l->data)) {
      printf("%s: ---\n", prefix);
    } else {
      printf("%s: %s\n", prefix, gtk_menu_item_get_label(GTK_MENU_ITEM(l->data)));
    }
  }
  g_list_free(children);
}

static void destroy_child(GtkWidget *w, gpointer data) {
  (void)data;
  gtk_widget_destroy(w);
}

int main(int argc, char **argv) {
  if (!gtk_init_check(&argc, &argv)) {
    fprintf(stderr, "gtk_init_check failed\n");
    return 1;
  }
  void *lib = dlopen("libayatana-appindicator3.so.1", RTLD_LAZY | RTLD_LOCAL);
  if (lib == NULL) {
    fprintf(stderr, "dlopen: %s\n", dlerror());
    return 2;
  }
  new_fn indicator_new = (new_fn)dlsym(lib, "app_indicator_new");
  status_fn set_status = (status_fn)dlsym(lib, "app_indicator_set_status");
  menu_fn set_menu = (menu_fn)dlsym(lib, "app_indicator_set_menu");
  get_menu_fn get_menu = (get_menu_fn)dlsym(lib, "app_indicator_get_menu");
  if (indicator_new == NULL || set_status == NULL || set_menu == NULL || get_menu == NULL) {
    fprintf(stderr, "dlsym: %s\n", dlerror());
    return 3;
  }
  Dl_info info;
  dladdr((void *)set_menu, &info);
  printf("set_menu from %s\n", info.dli_fname);

  GtkWidget *menu = make_menu("Магазин", "Закрыть");
  g_object_ref_sink(menu);
  void *indicator = indicator_new("epic-games-fedora-tray-check", "applications-games", 0);
  set_status(indicator, 1);
  set_menu(indicator, GTK_MENU(menu));
  set_menu(indicator, GTK_MENU(menu));
  printf("get_menu_same=%d\n", get_menu(indicator) == GTK_MENU(menu) ? 1 : 0);
  print_menu("item", menu);

  if (getenv("PROBE_EXTRA") != NULL) {
    // NULL menu не падает.
    set_menu(indicator, NULL);

    // Новый GtkMenu тоже получает пункт.
    GtkWidget *menu2 = make_menu("A", "B");
    set_menu(indicator, GTK_MENU(menu2));
    printf("get_menu2_same=%d\n", get_menu(indicator) == GTK_MENU(menu2) ? 1 : 0);
    print_menu("menu2", menu2);

    // Пересборка детей существующего GtkMenu сбрасывает ITEM_KEY и добавляет пункт снова.
    gtk_container_foreach(GTK_CONTAINER(menu), destroy_child, NULL);
    GtkWidget *rebuilt = gtk_menu_item_new_with_label("После очистки");
    gtk_widget_show(rebuilt);
    gtk_menu_shell_append(GTK_MENU_SHELL(menu), rebuilt);
    set_menu(indicator, GTK_MENU(menu));
    print_menu("rebuilt", menu);
  }

  if (getenv("PROBE_ACTIVATE") != NULL) {
    GList *children = gtk_container_get_children(GTK_CONTAINER(menu));
    if (children != NULL && GTK_IS_MENU_ITEM(children->data)) {
      gtk_menu_item_activate(GTK_MENU_ITEM(children->data));
    }
    g_list_free(children);
    while (g_main_context_iteration(NULL, FALSE)) {
    }
  }

  return 0;
}
EOF

read -ra gtk_flags <<<"$(pkg-config --cflags --libs gtk+-3.0)"
mkdir -p "$work/bin"
gcc -O2 -Wall -Wextra "$work/probe.c" -o "$work/bin/EpicGamesLauncher" "${gtk_flags[@]}" -ldl
cp "$work/bin/EpicGamesLauncher" "$work/bin/other-app"

cat >"$work/fake-chooser" <<EOF
#!/bin/sh
printf '%s\n' "\${LD_LIBRARY_PATH-UNSET}" >"$work/chooser.ld.tmp"
mv -f "$work/chooser.ld.tmp" "$work/chooser.ld"
EOF
chmod 0755 "$work/fake-chooser"

probe_out=""
run_probe() {
  local err_file="$work/probe.err"
  local rc=0
  probe_out=$("$@" 2>"$err_file") || rc=$?
  if ((rc != 0)); then
    echo "tray-shim-check: команда завершилась с кодом $rc; stderr:" >&2
    cat "$err_file" >&2
    return "$rc"
  fi
  if grep -q 'epic-games-fedora:' "$err_file"; then
    echo "tray-shim-check: неожиданные предупреждения epic-games-fedora в stderr:" >&2
    cat "$err_file" >&2
    failures=$((failures + 1))
  fi
}

wait_for_file() {
  local tries=100
  while ((tries--)); do
    [[ -e $1 ]] && return 0
    sleep 0.02
  done
  return 1
}

# 1. Основной контракт + get_menu + NULL + новый GtkMenu + пересборка детей.
run_probe env -u LC_ALL -u LC_MESSAGES LANG=ru_RU.UTF-8 LANGUAGE=ru PROBE_EXTRA=1 LD_LIBRARY_PATH="$work/tray" "$work/bin/EpicGamesLauncher"
epic=$probe_out
check "dlopen по имени берёт подменную библиотеку" "set_menu from $work/tray/libayatana-appindicator3.so.1" "$(sed -n 1p <<<"$epic")"
check "app_indicator_get_menu возвращает переданный GtkMenu" "get_menu_same=1" "$(sed -n 2p <<<"$epic")"
check "пункт добавлен первым и один раз" \
  "$(printf 'item: Выбрать Proton для игр\nitem: ---\nitem: Магазин\nitem: Закрыть')" \
  "$(grep '^item: ' <<<"$epic")"
check "новый GtkMenu подключён через get_menu" "get_menu2_same=1" "$(grep '^get_menu2_same=' <<<"$epic")"
check "новый GtkMenu получает пункт первым" \
  "$(printf 'menu2: Выбрать Proton для игр\nmenu2: ---\nmenu2: A\nmenu2: B')" \
  "$(grep '^menu2: ' <<<"$epic")"
check "пересборка детей GtkMenu сбрасывает ITEM_KEY и добавляет пункт заново" \
  "$(printf 'rebuilt: Выбрать Proton для игр\nrebuilt: ---\nrebuilt: После очистки')" \
  "$(grep '^rebuilt: ' <<<"$epic")"

# 2. В чужой программе пункта нет.
run_probe env -u LC_ALL -u LC_MESSAGES LANG=ru_RU.UTF-8 LANGUAGE=ru LD_LIBRARY_PATH="$work/tray" "$work/bin/other-app"
other=$probe_out
check "в чужой программе пункта нет" "$(printf 'item: Магазин\nitem: Закрыть')" "$(grep '^item: ' <<<"$other")"

# 3. Приоритет локалей (LANGUAGE важнее LANG).
run_probe env -u LC_ALL -u LC_MESSAGES LANG=ru_RU.UTF-8 LANGUAGE=en LD_LIBRARY_PATH="$work/tray" "$work/bin/EpicGamesLauncher"
english=$probe_out
check "LANGUAGE=en перекрывает LANG=ru_RU.UTF-8" "item: Choose Proton for games" "$(grep -m1 '^item: ' <<<"$english")"

run_probe env -u LANGUAGE -u LC_ALL -u LC_MESSAGES LANG=ru_RU.UTF-8 LD_LIBRARY_PATH="$work/tray" "$work/bin/EpicGamesLauncher"
ru_lang=$probe_out
check "LANG=ru_RU.UTF-8 без LANGUAGE даёт русскую подпись" "item: Выбрать Proton для игр" "$(grep -m1 '^item: ' <<<"$ru_lang")"

# 4. Активация пункта меню (open_chooser): вырезается строго каталог трея из LD_LIBRARY_PATH.
rm -f "$work/chooser.ld"
run_probe env -u LC_ALL -u LC_MESSAGES LANG=C.UTF-8 PROBE_ACTIVATE=1 EPIC_GAMES_PROTON_BIN="$work/fake-chooser" \
  LD_LIBRARY_PATH="$work/tray/::/usr/lib64/epic-games-fedora/tray//:/opt/custom/lib" \
  "$work/bin/EpicGamesLauncher"
wait_for_file "$work/chooser.ld" || true
check "open_chooser удаляет только путь трея и сохраняет пользовательский LD_LIBRARY_PATH" \
  "/opt/custom/lib" "$(cat "$work/chooser.ld" 2>/dev/null)"

rm -f "$work/chooser.ld"
run_probe env -u LC_ALL -u LC_MESSAGES LANG=C.UTF-8 PROBE_ACTIVATE=1 EPIC_GAMES_PROTON_BIN="$work/fake-chooser" \
  LD_LIBRARY_PATH="$work/tray" \
  "$work/bin/EpicGamesLauncher"
wait_for_file "$work/chooser.ld" || true
check "open_chooser снимает LD_LIBRARY_PATH, если был только каталог трея" \
  "UNSET" "$(cat "$work/chooser.ld" 2>/dev/null)"

# 5. Без LD_LIBRARY_PATH грузится системная библиотека (динамический readlink -f).
run_probe env -u LD_LIBRARY_PATH LANG=ru_RU.UTF-8 "$work/bin/EpicGamesLauncher"
plain=$probe_out
plain_lib=$(sed -n 's/^set_menu from //p' <<<"$plain")
expected_sys_lib=$(readlink -f /usr/lib64/libayatana-appindicator3.so.1)
check "без LD_LIBRARY_PATH грузится системная библиотека" "$expected_sys_lib" "$(readlink -f "$plain_lib")"

finish_checks
