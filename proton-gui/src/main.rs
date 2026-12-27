//! «Epic Games: выбор Proton»: выбор Proton для игр Epic Games Launcher.
//!
//! Окно пишет proton.conf, а запуск выбранного Proton делает epic-games-proton-router.
//! Подписи на английском, при русской локали на русском (см. i18n.rs).

mod config;
mod epic;
mod fs_util;
mod i18n;
mod protons;

use std::cell::RefCell;
use std::collections::BTreeMap;
use std::fs;
use std::path::PathBuf;
use std::rc::Rc;

use adw::prelude::*;
use gtk::{gio, glib};

use config::{DEFAULT, EPIC, ProtonConfig};
use epic::{Game, HookState};
use i18n::{russian, tr};
use protons::ProtonInstall;

const APP_ID: &str = "io.github.snaplyze.EpicGamesProton";
const PROTONPLUS_DESKTOP_ID: &str = "com.vysp3r.ProtonPlus.desktop";
const PROTONPLUS_STORE_URI: &str = "appstream://com.vysp3r.ProtonPlus";

fn main() -> glib::ExitCode {
    if std::env::args().nth(1).as_deref() == Some("--list") {
        print_list();
        return glib::ExitCode::SUCCESS;
    }
    let app = adw::Application::builder().application_id(APP_ID).build();
    app.connect_activate(build_window);
    app.run()
}

/// Форматирует диагностический вывод `epic-games-proton --list`.
fn format_list(
    hook: &HookState,
    config: &ProtonConfig,
    installs: &[ProtonInstall],
    games: &[Game],
    ru: bool,
) -> String {
    use std::fmt::Write as _;

    let pick = |en: &'static str, r: &'static str| if ru { r } else { en };
    let status = match hook {
        HookState::Active(runtimes) => {
            let runtimes = runtimes.join(", ");
            if ru {
                format!("работает ({runtimes})")
            } else {
                format!("active ({runtimes})")
            }
        }
        HookState::Incomplete(runtimes) => {
            let runtimes = runtimes.join(", ");
            if ru {
                format!("распаковывается ({runtimes})")
            } else {
                format!("unpacking ({runtimes})")
            }
        }
        HookState::NoRuntime => pick(
            "Epic has not downloaded Proton yet",
            "Epic ещё не скачал Proton",
        )
        .to_owned(),
        HookState::Failed(error) => {
            if ru {
                format!("не подключён: {error}")
            } else {
                format!("not connected: {error}")
            }
        }
    };

    let mut text = String::new();
    let _ = writeln!(
        text,
        "{} {status}",
        pick("Proton selection:", "Выбор Proton:")
    );
    let _ = writeln!(
        text,
        "{} {}",
        pick("Default:", "По умолчанию:"),
        config.default
    );
    let _ = writeln!(
        text,
        "{}",
        pick("Proton builds found:", "Найденные Proton:")
    );
    for install in installs {
        let _ = writeln!(text, "  {}\t{}", install.label(), install.dir.display());
    }
    let _ = writeln!(text, "{}", pick("Games:", "Игры:"));
    for game in games {
        let choice = config
            .games
            .get(&game.app_name)
            .map_or(DEFAULT, String::as_str);
        let _ = writeln!(text, "  {}\t{}\t{}", game.title, game.app_name, choice);
    }
    text
}

/// `epic-games-proton --list`: read-only диагностический вывод без модификации runtime.
fn print_list() {
    use std::io::Write as _;

    let home = glib::home_dir();
    let hook = epic::hook_status();
    let config_path = ProtonConfig::path();
    let config = match ProtonConfig::load(&config_path) {
        Ok(config) => config,
        Err(error) => {
            eprintln!(
                "epic-games-proton: could not read {}: {error}",
                config_path.display()
            );
            ProtonConfig::default()
        }
    };
    let installs = protons::discover(&home);
    let games = epic::installed_games(&epic::data_home(std::env::var_os("XDG_DATA_HOME"), &home));
    let text = format_list(&hook, &config, &installs, &games, russian());
    // Оборванный вывод (например, `| head`) не ошибка.
    let _ = std::io::stdout().write_all(text.as_bytes());
}

struct State {
    config_path: PathBuf,
    config: ProtonConfig,
    /// Если исходный proton.conf не удалось прочитать, запрещаем перезапись.
    load_error: Option<String>,
    /// app_name -> название игры, для комментариев в proton.conf.
    titles: BTreeMap<String, String>,
}

impl State {
    fn apply_and_save(
        &mut self,
        value: String,
        apply: impl Fn(&mut ProtonConfig, String),
    ) -> String {
        if let Some(load_error) = &self.load_error {
            let path = self.config_path.display();
            return if russian() {
                format!("Сохранение заблокировано: не удалось прочитать {path}: {load_error}")
            } else {
                format!("Saving blocked: could not read {path}: {load_error}")
            };
        }
        let mut next = self.config.clone();
        apply(&mut next, value);
        match next.save(&self.config_path, &self.titles) {
            Ok(()) => {
                self.config = next;
                tr(
                    "Saved. The choice applies the next time the game starts.",
                    "Сохранено. Выбор заработает при следующем запуске игры.",
                )
                .to_owned()
            }
            Err(error) => {
                let path = self.config_path.display();
                if russian() {
                    format!("Не удалось сохранить {path}: {error}")
                } else {
                    format!("Could not save {path}: {error}")
                }
            }
        }
    }
}

/// Вариант выпадающего списка: значение для proton.conf, название и версия.
struct Choice {
    value: String,
    title: String,
    detail: Option<String>,
}

impl Choice {
    fn new(value: &str, title: &str, detail: Option<&str>) -> Self {
        Self {
            value: value.to_owned(),
            title: title.to_owned(),
            detail: detail.map(str::to_owned),
        }
    }

    /// Одной строкой, для подзаголовка строки с выбранным Proton.
    fn label(&self) -> String {
        match &self.detail {
            Some(detail) => format!("{} ({detail})", self.title),
            None => self.title.clone(),
        }
    }
}

fn proton_choices(installs: &[ProtonInstall], epic_detail: Option<&str>) -> Vec<Choice> {
    let mut choices = vec![Choice::new(
        EPIC,
        tr("Epic's GE-Proton", "GE-Proton от Epic"),
        epic_detail,
    )];
    choices.extend(installs.iter().filter_map(|install| {
        let dir = install.dir.to_str()?;
        let detail = install
            .version
            .as_deref()
            .filter(|version| *version != install.name);
        Some(Choice::new(dir, &install.name, detail))
    }));
    choices
}

/// Индекс текущего значения. Если выбранного Proton больше нет, он остаётся в списке с пометкой.
fn select_index(choices: &mut Vec<Choice>, value: &str) -> u32 {
    let exact = choices.iter().position(|choice| choice.value == value);
    let canonical_match = if exact.is_none() && value.starts_with('/') {
        fs::canonicalize(value).ok().and_then(|target| {
            choices.iter().position(|choice| {
                choice.value.starts_with('/')
                    && fs::canonicalize(&choice.value).ok().as_ref() == Some(&target)
            })
        })
    } else {
        None
    };

    let index = match exact.or(canonical_match) {
        Some(index) => index,
        None => {
            choices.push(Choice::new(
                value,
                value,
                Some(tr("not found", "не найден")),
            ));
            choices.len() - 1
        }
    };
    u32::try_from(index).unwrap_or(0)
}

/// Пункт списка в две строки (название и версия) без обрезки текста, с галочкой у выбранного.
fn list_factory(choices: &[Choice]) -> gtk::SignalListItemFactory {
    let lines: Rc<Vec<(String, Option<String>)>> = Rc::new(
        choices
            .iter()
            .map(|choice| (choice.title.clone(), choice.detail.clone()))
            .collect(),
    );
    let factory = gtk::SignalListItemFactory::new();
    factory.connect_setup(|_, object| {
        let Some(item) = object.downcast_ref::<gtk::ListItem>() else {
            return;
        };
        let title = gtk::Label::builder()
            .xalign(0.0)
            .wrap(true)
            .max_width_chars(44)
            .build();
        let detail = gtk::Label::builder()
            .xalign(0.0)
            .wrap(true)
            .max_width_chars(44)
            .css_classes(["dim-label", "caption"])
            .build();
        let column = gtk::Box::builder()
            .orientation(gtk::Orientation::Vertical)
            .spacing(2)
            .hexpand(true)
            .build();
        column.append(&title);
        column.append(&detail);
        let check = gtk::Image::from_icon_name("object-select-symbolic");
        item.property_expression("selected")
            .bind(&check, "visible", gtk::Widget::NONE);
        let line = gtk::Box::new(gtk::Orientation::Horizontal, 12);
        line.append(&column);
        line.append(&check);
        item.set_child(Some(&line));
    });
    factory.connect_bind(move |_, object| {
        let Some(item) = object.downcast_ref::<gtk::ListItem>() else {
            return;
        };
        let Some(column) = item
            .child()
            .and_then(|line| line.first_child())
            .and_downcast::<gtk::Box>()
        else {
            return;
        };
        let (Some(title), Some(detail)) = (
            column.first_child().and_downcast::<gtk::Label>(),
            column.last_child().and_downcast::<gtk::Label>(),
        ) else {
            return;
        };
        let Some((text, extra)) = usize::try_from(item.position())
            .ok()
            .and_then(|index| lines.get(index))
        else {
            return;
        };
        title.set_text(text);
        detail.set_text(extra.as_deref().unwrap_or_default());
        detail.set_visible(extra.is_some());
    });
    factory
}

/// Выбранный Proton показывается подзаголовком: справа длинные названия обрезаются.
fn combo_row(title: &str, choices: &[Choice], selected: u32) -> adw::ComboRow {
    let labels: Vec<String> = choices.iter().map(Choice::label).collect();
    let labels: Vec<&str> = labels.iter().map(String::as_str).collect();
    adw::ComboRow::builder()
        .title(title)
        .use_subtitle(true)
        .use_markup(false)
        .model(&gtk::StringList::new(&labels))
        .list_factory(&list_factory(choices))
        .selected(selected)
        .build()
}

fn connect_save(
    row: &adw::ComboRow,
    values: Vec<String>,
    state: Rc<RefCell<State>>,
    toasts: &adw::ToastOverlay,
    apply: impl Fn(&mut ProtonConfig, String) + 'static,
) {
    let toasts = toasts.downgrade();
    row.connect_selected_notify(move |row| {
        let Some(value) = usize::try_from(row.selected())
            .ok()
            .and_then(|index| values.get(index))
        else {
            return;
        };
        let mut state = state.borrow_mut();
        let message = state.apply_and_save(value.clone(), &apply);
        if let Some(toasts) = toasts.upgrade() {
            let toast = adw::Toast::new(&message);
            toast.set_use_markup(false);
            toast.set_timeout(3);
            toasts.add_toast(toast);
        }
    });
}

fn status_group(hook: &HookState, load_error: Option<&str>) -> adw::PreferencesGroup {
    let (title, subtitle, icon) = match hook {
        HookState::Active(runtimes) => {
            let runtimes = runtimes.join(", ");
            (
                tr("Proton selection is active", "Выбор Proton работает"),
                if russian() {
                    format!("Epic запускает игры через Proton, выбранный ниже. Proton от Epic: {runtimes}.")
                } else {
                    format!("Epic runs games with the Proton chosen below. Epic's Proton: {runtimes}.")
                },
                "emblem-ok-symbolic",
            )
        }
        HookState::Incomplete(runtimes) => {
            let runtimes = runtimes.join(", ");
            (
                tr("Epic is unpacking its Proton", "Epic распаковывает свой Proton"),
                if russian() {
                    format!("Дождитесь окончания распаковки ({runtimes}) и нажмите «Обновить».")
                } else {
                    format!("Wait until unpacking finishes ({runtimes}) and press Refresh.")
                },
                "dialog-information-symbolic",
            )
        }
        HookState::NoRuntime => (
            tr(
                "Epic has not downloaded its Proton yet",
                "Epic ещё не скачал свой Proton",
            ),
            tr(
                "Launch any Windows game in Epic once. After that the choice made here takes effect.",
                "Запустите любую Windows-игру в Epic один раз. После этого выбор отсюда начнёт работать.",
            )
            .to_owned(),
            "dialog-information-symbolic",
        ),
        HookState::Failed(error) => (
            tr("Proton selection is not connected", "Выбор Proton не подключён"),
            if russian() {
                format!("Игры запускаются через Proton от Epic. Причина: {error}")
            } else {
                format!("Games run on Epic's Proton. Reason: {error}")
            },
            "dialog-warning-symbolic",
        ),
    };
    let row = adw::ActionRow::builder()
        .title(title)
        .subtitle(subtitle.as_str())
        .use_markup(false)
        .build();
    row.add_prefix(&gtk::Image::from_icon_name(icon));
    let group = adw::PreferencesGroup::builder()
        .title(tr("Status", "Состояние"))
        .build();
    group.add(&row);

    if let Some(error) = load_error {
        let warn_subtitle = if russian() {
            format!("Файл настроек не перезаписывается, чтобы не потерять данные: {error}")
        } else {
            format!("The config file will not be overwritten to avoid data loss: {error}")
        };
        let warn = adw::ActionRow::builder()
            .title(tr(
                "Could not read proton.conf",
                "Не удалось прочитать proton.conf",
            ))
            .subtitle(warn_subtitle.as_str())
            .use_markup(false)
            .build();
        warn.add_prefix(&gtk::Image::from_icon_name("dialog-warning-symbolic"));
        group.add(&warn);
    }

    group
}

fn default_group(
    installs: &[ProtonInstall],
    epic_detail: Option<&str>,
    state: &Rc<RefCell<State>>,
    toasts: &adw::ToastOverlay,
) -> adw::PreferencesGroup {
    let mut choices = proton_choices(installs, epic_detail);
    let selected = select_index(&mut choices, &state.borrow().config.default);
    let row = combo_row(
        tr("Proton for all games", "Proton для всех игр"),
        &choices,
        selected,
    );
    let values = choices.into_iter().map(|choice| choice.value).collect();
    connect_save(&row, values, state.clone(), toasts, |config, value| {
        config.default = value;
    });

    let group = adw::PreferencesGroup::builder()
        .title(tr("Default", "По умолчанию"))
        .description(tr(
            "Used for every game unless a different Proton is chosen for it below.",
            "Используется для всех игр, если для игры ниже не выбран другой Proton.",
        ))
        .build();
    group.add(&row);
    group
}

fn games_group(
    games: &[Game],
    installs: &[ProtonInstall],
    epic_detail: Option<&str>,
    state: &Rc<RefCell<State>>,
    toasts: &adw::ToastOverlay,
) -> adw::PreferencesGroup {
    let group = adw::PreferencesGroup::builder()
        .title(tr("Games", "Игры"))
        .description(tr(
            "A separate Proton for a game. After switching Proton the first launch can take \
             longer while Proton updates the game prefix.",
            "Отдельный Proton для игры. После смены Proton первый запуск игры может идти дольше: \
             Proton обновит её префикс.",
        ))
        .build();

    if games.is_empty() {
        let row = adw::ActionRow::builder()
            .title(tr("No games yet", "Игр пока нет"))
            .subtitle(tr(
                "Install a Windows game in Epic Games Launcher and press Refresh at the top.",
                "Установите Windows-игру в Epic Games Launcher и нажмите «Обновить» вверху.",
            ))
            .build();
        group.add(&row);
        return group;
    }

    for game in games {
        let mut choices = vec![Choice::new(
            DEFAULT,
            tr("Same as all games", "Как для всех игр"),
            None,
        )];
        choices.extend(proton_choices(installs, epic_detail));
        let current = state
            .borrow()
            .config
            .games
            .get(&game.app_name)
            .cloned()
            .unwrap_or_else(|| DEFAULT.to_owned());
        let selected = select_index(&mut choices, &current);
        let row = combo_row(&game.title, &choices, selected);
        row.set_tooltip_text(Some(&game.dir));
        let values = choices.into_iter().map(|choice| choice.value).collect();
        let app_name = game.app_name.clone();
        connect_save(&row, values, state.clone(), toasts, move |config, value| {
            config.set_game(app_name.clone(), value);
        });
        group.add(&row);
    }
    group
}

fn desktop_app_info(desktop_id: &str) -> Option<gio::AppInfo> {
    use gtk::glib::translate::from_glib_full;

    unsafe extern "C" {
        fn g_desktop_app_info_new(desktop_id: *const std::ffi::c_char) -> *mut gio::ffi::GAppInfo;
    }

    let c_id = std::ffi::CString::new(desktop_id).ok()?;
    // SAFETY: g_desktop_app_info_new возвращает владеющую ссылку на GDesktopAppInfo
    // (GObject, реализующий интерфейс GAppInfo) или NULL; from_glib_full принимает владение и
    // преобразует NULL в None.
    let app: Option<gio::AppInfo> =
        unsafe { from_glib_full(g_desktop_app_info_new(c_id.as_ptr())) };
    app.filter(|info| info.should_show())
}

fn more_protons_group(window: &adw::ApplicationWindow) -> adw::PreferencesGroup {
    let installed = desktop_app_info(PROTONPLUS_DESKTOP_ID);
    let button = gtk::Button::builder()
        .label(if installed.is_some() {
            tr("Open", "Открыть")
        } else {
            tr("Install", "Установить")
        })
        .valign(gtk::Align::Center)
        .build();
    let window = window.downgrade();
    button.connect_clicked(move |_| {
        if let Some(app_info) = &installed {
            if let Err(error) = app_info.launch(&[], None::<&gio::AppLaunchContext>) {
                eprintln!("epic-games-proton: could not start ProtonPlus: {error}");
            }
            return;
        }
        let launcher = gtk::UriLauncher::new(PROTONPLUS_STORE_URI);
        launcher.launch(
            window.upgrade().as_ref(),
            gio::Cancellable::NONE,
            |result| {
                if let Err(error) = result {
                    eprintln!("epic-games-proton: could not open the software store: {error}");
                }
            },
        );
    });

    let row = adw::ActionRow::builder()
        .title("ProtonPlus")
        .subtitle(tr(
            "Installs DW-Proton, Proton-CachyOS, the latest GE-Proton and other builds.",
            "Ставит DW-Proton, Proton-CachyOS, свежий GE-Proton и другие версии.",
        ))
        .build();
    row.add_suffix(&button);
    row.set_activatable_widget(Some(&button));

    let group = adw::PreferencesGroup::builder()
        .title(tr("Other Proton builds", "Другие версии Proton"))
        .description(tr(
            "The list above is collected from Steam and ProtonPlus. Install the build you need \
             with ProtonPlus and press Refresh at the top.",
            "Список выше собирается из Steam и ProtonPlus. Поставьте нужную версию \
             через ProtonPlus и нажмите «Обновить» вверху.",
        ))
        .build();
    group.add(&row);
    group
}

fn build_page(window: &adw::ApplicationWindow, toasts: &adw::ToastOverlay) -> adw::PreferencesPage {
    let home = glib::home_dir();
    let hook = epic::apply_hook();
    let installs = protons::discover(&home);
    let games = epic::installed_games(&epic::data_home(std::env::var_os("XDG_DATA_HOME"), &home));

    let config_path = ProtonConfig::path();
    let (config, load_error) = match ProtonConfig::load(&config_path) {
        Ok(config) => (config, None),
        Err(error) => {
            eprintln!(
                "epic-games-proton: could not read {}: {error}",
                config_path.display()
            );
            (ProtonConfig::default(), Some(error.to_string()))
        }
    };
    let titles = games
        .iter()
        .map(|game| (game.app_name.clone(), game.title.clone()))
        .collect();
    let state = Rc::new(RefCell::new(State {
        config_path,
        config,
        load_error: load_error.clone(),
        titles,
    }));

    let epic_detail = match &hook {
        HookState::Active(runtimes) => Some(runtimes.join(", ")),
        _ => None,
    };

    let page = adw::PreferencesPage::new();
    page.add(&status_group(&hook, load_error.as_deref()));
    page.add(&default_group(
        &installs,
        epic_detail.as_deref(),
        &state,
        toasts,
    ));
    page.add(&games_group(
        &games,
        &installs,
        epic_detail.as_deref(),
        &state,
        toasts,
    ));
    page.add(&more_protons_group(window));
    page
}

fn build_window(app: &adw::Application) {
    if let Some(window) = app.active_window() {
        window.present();
        return;
    }

    let toasts = adw::ToastOverlay::new();
    let refresh = gtk::Button::builder()
        .icon_name("view-refresh-symbolic")
        .tooltip_text(tr("Refresh", "Обновить"))
        .build();
    let header = adw::HeaderBar::new();
    header.pack_start(&refresh);
    let view = adw::ToolbarView::new();
    view.add_top_bar(&header);
    view.set_content(Some(&toasts));

    let window = adw::ApplicationWindow::builder()
        .application(app)
        .title(tr(
            "Epic Games: Proton selection",
            "Epic Games: выбор Proton",
        ))
        .default_width(680)
        .default_height(760)
        .content(&view)
        .build();
    toasts.set_child(Some(&build_page(&window, &toasts)));

    let weak_window = window.downgrade();
    let weak_toasts = toasts.downgrade();
    refresh.connect_clicked(move |_| {
        let (Some(window), Some(toasts)) = (weak_window.upgrade(), weak_toasts.upgrade()) else {
            return;
        };
        toasts.set_child(Some(&build_page(&window, &toasts)));
    });

    window.present();
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fs_util::TempDir;

    #[test]
    fn select_index_matches_symlink_via_canonical_fallback() {
        let dir = TempDir::new("main-select");
        let real = dir.path().join("real-proton");
        let link = dir.path().join("symlink-proton");
        fs::create_dir_all(&real).unwrap();
        std::os::unix::fs::symlink(&real, &link).unwrap();

        let mut choices = vec![
            Choice::new(EPIC, "Epic", None),
            Choice::new(real.to_str().unwrap(), "Real Proton", None),
        ];
        let idx = select_index(&mut choices, link.to_str().unwrap());
        assert_eq!(idx, 1);
        assert_eq!(choices.len(), 2);

        let missing = select_index(&mut choices, "/nonexistent/proton");
        assert_eq!(missing, 2);
        assert_eq!(choices.len(), 3);

        assert!(desktop_app_info("io.github.snaplyze.NonexistentApp.desktop").is_none());
    }

    #[test]
    fn state_blocks_overwrite_on_load_error_and_rolls_back_on_save_error() {
        let td = TempDir::new("state-save");
        let conf_path = td.path().join("proton.conf");
        fs::write(&conf_path, "original-corrupt-bytes").unwrap();

        let mut blocked = State {
            config_path: conf_path.clone(),
            config: ProtonConfig::default(),
            load_error: Some("invalid utf-8".to_owned()),
            titles: BTreeMap::new(),
        };
        let _ = blocked.apply_and_save("/protons/DW".to_owned(), |c, v| c.default = v);
        assert_eq!(
            fs::read_to_string(&conf_path).unwrap(),
            "original-corrupt-bytes"
        );
        assert_eq!(blocked.config.default, EPIC);

        // При ошибке save() (цель — каталог) состояние в памяти откатывается.
        let dir_target = td.path().join("dir-target");
        fs::create_dir(&dir_target).unwrap();
        let mut failing = State {
            config_path: dir_target,
            config: ProtonConfig::default(),
            load_error: None,
            titles: BTreeMap::new(),
        };
        let _ = failing.apply_and_save("/protons/DW".to_owned(), |c, v| c.default = v);
        assert_eq!(failing.config.default, EPIC);
    }

    #[test]
    fn format_list_renders_en_ru_and_all_hook_states() {
        let mut config = ProtonConfig {
            default: "/protons/DW".to_owned(),
            ..ProtonConfig::default()
        };
        config.set_game("app1".to_owned(), "/protons/Custom".to_owned());
        config.set_game("app2".to_owned(), "/protons/Temporary".to_owned());
        assert!(config.games.contains_key("app2"));
        config.set_game("app2".to_owned(), DEFAULT.to_owned());
        assert!(!config.games.contains_key("app2"));

        let installs = vec![ProtonInstall {
            dir: PathBuf::from("/protons/DW"),
            name: "DW-Proton".to_owned(),
            version: Some("10.0-26".to_owned()),
        }];
        let games = vec![
            Game {
                app_name: "app1".to_owned(),
                title: "Game One".to_owned(),
                dir: "/g/one".to_owned(),
            },
            Game {
                app_name: "app2".to_owned(),
                title: "Game Two".to_owned(),
                dir: "/g/two".to_owned(),
            },
        ];

        let en = format_list(
            &HookState::Active(vec!["GE-Proton10-34".to_owned()]),
            &config,
            &installs,
            &games,
            false,
        );
        assert!(en.contains("Proton selection: active (GE-Proton10-34)\n"));
        assert!(en.contains("Default: /protons/DW\n"));
        assert!(en.contains("  DW-Proton (10.0-26)\t/protons/DW\n"));
        assert!(en.contains("  Game One\tapp1\t/protons/Custom\n"));
        assert!(en.contains("  Game Two\tapp2\tdefault\n"));

        let ru_inc = format_list(
            &HookState::Incomplete(vec!["GE-11".to_owned()]),
            &ProtonConfig::default(),
            &[],
            &[],
            true,
        );
        assert!(ru_inc.contains("Выбор Proton: распаковывается (GE-11)\n"));
        assert!(ru_inc.contains("По умолчанию: epic\n"));

        let en_none = format_list(
            &HookState::NoRuntime,
            &ProtonConfig::default(),
            &[],
            &[],
            false,
        );
        assert!(en_none.contains("Epic has not downloaded Proton yet"));

        let ru_fail = format_list(
            &HookState::Failed("err".to_owned()),
            &ProtonConfig::default(),
            &[],
            &[],
            true,
        );
        assert!(ru_fail.contains("не подключён: err"));
    }

    #[test]
    fn proton_choices_and_choice_label_format_details() {
        let installs = vec![
            ProtonInstall {
                dir: PathBuf::from("/protons/Same"),
                name: "GE-Proton".to_owned(),
                version: Some("GE-Proton".to_owned()),
            },
            ProtonInstall {
                dir: PathBuf::from("/protons/Diff"),
                name: "DW".to_owned(),
                version: Some("10.0".to_owned()),
            },
        ];
        let choices = proton_choices(&installs, Some("GE-Epic"));
        assert_eq!(choices.len(), 3);
        assert_eq!(choices[0].value, EPIC);
        assert!(choices[0].label().ends_with("(GE-Epic)"));
        assert_eq!(choices[1].label(), "GE-Proton");
        assert_eq!(choices[2].label(), "DW (10.0)");
    }
}
