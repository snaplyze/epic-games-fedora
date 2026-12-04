//! Язык подписей: русский при русской локали, иначе английский.
//!
//! Язык берётся так же, как в пункте трея (tray/epic-games-tray.c): первый из
//! g_get_language_names(), то есть из LANGUAGE, LC_ALL, LC_MESSAGES и LANG.

use std::sync::OnceLock;

use gtk::glib;

pub(crate) fn is_russian_names<S: AsRef<str>>(names: &[S]) -> bool {
    names
        .first()
        .is_some_and(|name| name.as_ref().starts_with("ru"))
}

pub fn russian() -> bool {
    static RUSSIAN: OnceLock<bool> = OnceLock::new();
    *RUSSIAN.get_or_init(|| is_russian_names(&glib::language_names()))
}

/// Подпись на языке окна.
pub fn tr<'a>(english: &'a str, russian: &'a str) -> &'a str {
    if self::russian() { russian } else { english }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn detects_russian_only_from_first_language_name() {
        assert!(is_russian_names(&["ru_RU.UTF-8", "en_US"]));
        assert!(is_russian_names(&["ru"]));
        assert!(!is_russian_names(&["en_US.UTF-8", "ru_RU.UTF-8"]));
        assert!(!is_russian_names(&["C"]));
        assert!(!is_russian_names::<&str>(&[]));
    }
}
