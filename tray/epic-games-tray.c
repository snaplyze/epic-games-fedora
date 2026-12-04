// SPDX-License-Identifier: MIT
//
// Подменная libayatana-appindicator3.so.1 для Epic Games Launcher (epic-games-fedora).
//
// Лаунчер (Tauri, tray-icon) загружает библиотеку трея через dlopen по имени и
// берёт из неё функции через dlsym. epic-games-launch ставит каталог с этой библиотекой
// первым в LD_LIBRARY_PATH. Здесь определена только app_indicator_set_menu: перед
// передачей меню она добавляет пункт «Выбрать Proton для игр». Остальные функции
// dlsym находит в настоящей библиотеке: она подключена зависимостью по
// абсолютному пути (patchelf при сборке), поэтому имена не путаются.

#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>

#include <gtk/gtk.h>

#define REAL_LIBRARY "/usr/lib64/libayatana-appindicator3.so.1"
#define TRAY_DIR "/usr/lib64/epic-games-fedora/tray"
#define ITEM_KEY "epic-games-fedora-proton-item"
#define EPIC_PROCESS "EpicGamesLauncher"
#define CHOOSER "/usr/bin/epic-games-proton"

typedef void (*set_menu_fn)(void *indicator, GtkMenu *menu);

void app_indicator_set_menu(void *indicator, GtkMenu *menu);

// Каталог библиотеки мог попасть в LD_LIBRARY_PATH других программ: пункт
// добавляем только в трей самого лаунчера.
static gboolean is_epic_launcher(void) {
  return program_invocation_short_name != NULL &&
         strcmp(program_invocation_short_name, EPIC_PROCESS) == 0;
}

static const char *item_label(void) {
  const gchar *const *languages = g_get_language_names();
  if (languages != NULL && languages[0] != NULL && g_str_has_prefix(languages[0], "ru")) {
    return "Выбрать Proton для игр";
  }
  return "Choose Proton for games";
}

static gboolean path_matches_dir(const char *segment, const char *dir) {
  if (segment == NULL || dir == NULL || dir[0] == '\0') {
    return FALSE;
  }
  size_t seg_len = strlen(segment);
  size_t dir_len = strlen(dir);
  while (seg_len > 1 && segment[seg_len - 1] == '/') {
    seg_len--;
  }
  while (dir_len > 1 && dir[dir_len - 1] == '/') {
    dir_len--;
  }
  return seg_len == dir_len && strncmp(segment, dir, seg_len) == 0;
}

static gchar *self_library_dir(void) {
  Dl_info info;
  if (dladdr((void *)app_indicator_set_menu, &info) != 0 &&
      info.dli_fname != NULL && info.dli_fname[0] != '\0') {
    return g_path_get_dirname(info.dli_fname);
  }
  return NULL;
}

static gchar **strip_tray_from_ld_library_path(gchar **envp) {
  const gchar *current = g_environ_getenv(envp, "LD_LIBRARY_PATH");
  if (current == NULL) {
    return envp;
  }
  gchar *self_dir = self_library_dir();
  gchar **parts = g_strsplit(current, ":", -1);
  GPtrArray *kept = g_ptr_array_new();

  for (gsize i = 0; parts[i] != NULL; i++) {
    if (parts[i][0] == '\0') {
      continue;
    }
    if (path_matches_dir(parts[i], TRAY_DIR) || path_matches_dir(parts[i], self_dir)) {
      continue;
    }
    g_ptr_array_add(kept, parts[i]);
  }

  if (kept->len == 0) {
    envp = g_environ_unsetenv(envp, "LD_LIBRARY_PATH");
  } else {
    g_ptr_array_add(kept, NULL);
    gchar *joined = g_strjoinv(":", (gchar **)kept->pdata);
    envp = g_environ_setenv(envp, "LD_LIBRARY_PATH", joined, TRUE);
    g_free(joined);
  }

  g_ptr_array_free(kept, TRUE);
  g_strfreev(parts);
  g_free(self_dir);
  return envp;
}

static void open_chooser(GtkMenuItem *item, gpointer data) {
  (void)item;
  (void)data;
  const char *chooser = secure_getenv("EPIC_GAMES_PROTON_BIN");
  if (chooser == NULL || chooser[0] != '/') {
    chooser = CHOOSER;
  }
  gchar *argv[] = {(gchar *)chooser, NULL};
  gchar **envp = strip_tray_from_ld_library_path(g_get_environ());
  GError *error = NULL;
  if (!g_spawn_async(NULL, argv, envp, G_SPAWN_DEFAULT, NULL, NULL, NULL, &error)) {
    g_warning("epic-games-fedora: не удалось открыть %s: %s", chooser, error->message);
    g_error_free(error);
  }
  g_strfreev(envp);
}

static void on_item_destroyed(GtkWidget *item, gpointer data) {
  GObject *menu = G_OBJECT(data);
  if (g_object_get_data(menu, ITEM_KEY) == item) {
    g_object_set_data(menu, ITEM_KEY, NULL);
  }
}

static void add_proton_item(GtkMenu *menu) {
  if (g_object_get_data(G_OBJECT(menu), ITEM_KEY) != NULL) {
    return;
  }
  GtkWidget *item = gtk_menu_item_new_with_label(item_label());
  GtkWidget *separator = gtk_separator_menu_item_new();
  g_signal_connect(item, "activate", G_CALLBACK(open_chooser), NULL);
  g_signal_connect_object(item, "destroy", G_CALLBACK(on_item_destroyed), menu, 0);
  gtk_menu_shell_insert(GTK_MENU_SHELL(menu), separator, 0);
  gtk_menu_shell_insert(GTK_MENU_SHELL(menu), item, 0);
  gtk_widget_show(separator);
  gtk_widget_show(item);
  g_object_set_data(G_OBJECT(menu), ITEM_KEY, item);
}

static set_menu_fn resolve_real_set_menu(void) {
  static gsize init_once = 0;
  static set_menu_fn real_set_menu = NULL;

  if (g_once_init_enter(&init_once)) {
    // Уже загружена как зависимость этой библиотеки.
    void *real = dlopen(REAL_LIBRARY, RTLD_LAZY | RTLD_NOLOAD);
    if (real != NULL) {
      real_set_menu = (set_menu_fn)dlsym(real, "app_indicator_set_menu");
      dlclose(real);
    }
    if (real_set_menu == NULL) {
      g_warning("epic-games-fedora: не найдена app_indicator_set_menu в %s", REAL_LIBRARY);
    }
    g_once_init_leave(&init_once, 1);
  }
  return real_set_menu;
}

void app_indicator_set_menu(void *indicator, GtkMenu *menu) {
  set_menu_fn real_set_menu = resolve_real_set_menu();
  if (real_set_menu == NULL) {
    return;
  }
  if (menu != NULL && GTK_IS_MENU(menu) && is_epic_launcher()) {
    add_proton_item(menu);
  }
  real_set_menu(indicator, menu);
}
