//! Настройка выбора Proton: ${XDG_CONFIG_HOME}/epic-games-fedora/proton.conf.
//!
//! Формат читает epic-games-proton-router: строки `default=<значение>` и
//! `game.<app_name>=<значение>`, где значение `epic`, `default` (только для игры)
//! или абсолютный путь к каталогу Proton.

use std::collections::BTreeMap;
use std::fs::{self, File, OpenOptions};
use std::io::{self, Write};
use std::os::unix::fs::OpenOptionsExt;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicUsize, Ordering};

use crate::fs_util::{MAX_TEXT_CONFIG_BYTES, read_to_string_limited};

pub const EPIC: &str = "epic";
pub const DEFAULT: &str = "default";

pub fn is_valid_app_name(app_name: &str) -> bool {
    !app_name.is_empty()
        && app_name != "."
        && app_name != ".."
        && !app_name.contains(['\n', '\r', '\0', '=', '/'])
}

pub fn is_valid_value(value: &str) -> bool {
    !value.is_empty() && !value.contains(['\n', '\r', '\0'])
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProtonConfig {
    pub default: String,
    pub games: BTreeMap<String, String>,
}

impl Default for ProtonConfig {
    fn default() -> Self {
        Self {
            default: EPIC.to_owned(),
            games: BTreeMap::new(),
        }
    }
}

impl ProtonConfig {
    pub fn path() -> PathBuf {
        gtk::glib::user_config_dir()
            .join("epic-games-fedora")
            .join("proton.conf")
    }

    pub fn parse(text: &str) -> Self {
        let mut config = Self::default();
        for raw_line in text.lines() {
            let line = raw_line.trim_end_matches('\r');
            if line.starts_with('#') {
                continue;
            }
            let Some((key, value)) = line.split_once('=') else {
                continue;
            };
            if !is_valid_value(value) {
                continue;
            }
            if key == "default" {
                if value != DEFAULT {
                    config.default = value.to_owned();
                }
            } else if let Some(app_name) = key.strip_prefix("game.") {
                if !is_valid_app_name(app_name) {
                    continue;
                }
                if value == DEFAULT {
                    config.games.remove(app_name);
                } else {
                    config.games.insert(app_name.to_owned(), value.to_owned());
                }
            }
        }
        config
    }

    pub fn set_game(&mut self, app_name: String, value: String) {
        if !is_valid_app_name(&app_name) || !is_valid_value(&value) {
            return;
        }
        if value == DEFAULT {
            self.games.remove(&app_name);
        } else {
            self.games.insert(app_name, value);
        }
    }

    /// Текст файла; `titles` нужны только для комментариев с названиями игр.
    pub fn serialize(&self, titles: &BTreeMap<String, String>) -> io::Result<String> {
        if !is_valid_value(&self.default) || self.default == DEFAULT {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "invalid default value in proton.conf",
            ));
        }
        let mut text = String::from(
            "# Proton for Epic Games Launcher games, written by \"Epic Games: Proton selection\" (epic-games-proton).\n\
             # epic = the GE-Proton that Epic downloads itself; otherwise the path to a Proton directory.\n",
        );
        text.push_str(&format!("default={}\n", self.default));
        for (app_name, value) in &self.games {
            if !is_valid_app_name(app_name) {
                return Err(io::Error::new(
                    io::ErrorKind::InvalidInput,
                    format!("invalid game key: {app_name:?}"),
                ));
            }
            if !is_valid_value(value) {
                return Err(io::Error::new(
                    io::ErrorKind::InvalidInput,
                    format!("invalid proton value for {app_name:?}"),
                ));
            }
            if let Some(title) = titles.get(app_name) {
                let title = title.replace(['\n', '\r', '\0'], " ");
                text.push_str(&format!("# {title}\n"));
            }
            text.push_str(&format!("game.{app_name}={value}\n"));
        }
        Ok(text)
    }

    pub fn load(path: &Path) -> io::Result<Self> {
        match read_to_string_limited(path, MAX_TEXT_CONFIG_BYTES) {
            Ok(text) => Ok(Self::parse(&text)),
            Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(Self::default()),
            Err(error) => Err(error),
        }
    }

    /// Атомарная запись через уникальный create_new-файл (0600) + fsync файла и каталога.
    pub fn save(&self, path: &Path, titles: &BTreeMap<String, String>) -> io::Result<()> {
        let content = self.serialize(titles)?;
        let parent = path
            .parent()
            .filter(|dir| !dir.as_os_str().is_empty())
            .unwrap_or_else(|| Path::new("."));
        fs::create_dir_all(parent)?;

        let (tmp_path, mut tmp_file) = create_unique_temp(parent)?;
        let write_result = (|| -> io::Result<()> {
            tmp_file.write_all(content.as_bytes())?;
            tmp_file.sync_all()?;
            drop(tmp_file);
            fs::rename(&tmp_path, path)?;
            if let Ok(dir) = File::open(parent) {
                let _ = dir.sync_all();
            }
            Ok(())
        })();

        if write_result.is_err() {
            let _ = fs::remove_file(&tmp_path);
        }
        write_result
    }
}

fn create_unique_temp(parent: &Path) -> io::Result<(PathBuf, File)> {
    static COUNTER: AtomicUsize = AtomicUsize::new(0);
    let pid = std::process::id();
    for _ in 0..64 {
        let seq = COUNTER.fetch_add(1, Ordering::Relaxed);
        let candidate = parent.join(format!(".proton.conf.tmp.{pid}.{seq}"));
        match OpenOptions::new()
            .write(true)
            .create_new(true)
            .mode(0o600)
            .open(&candidate)
        {
            Ok(file) => return Ok((candidate, file)),
            Err(err) if err.kind() == io::ErrorKind::AlreadyExists => continue,
            Err(err) => return Err(err),
        }
    }
    Err(io::Error::new(
        io::ErrorKind::AlreadyExists,
        "could not allocate temporary file for proton.conf",
    ))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fs_util::TempDir;
    use std::os::unix::fs::PermissionsExt;

    #[test]
    fn parses_router_format() {
        let config = ProtonConfig::parse(
            "# comment\r\n\
             default=/protons/DW\r\n\
             default=\r\n\
             default=default\r\n\
             game.aaa=epic\r\n\
             game.aaa=\r\n\
             game.bbb=/protons/Cachy=v1\r\n\
             game.ccc=default\r\n\
             game.=/protons/bad\r\n\
             game.bad/name=/protons/bad\r\n\
             game.aaa=/protons/GE\r\n\
             broken line\r\n",
        );
        assert_eq!(config.default, "/protons/DW");
        assert_eq!(
            config.games.get("aaa").map(String::as_str),
            Some("/protons/GE")
        );
        assert_eq!(
            config.games.get("bbb").map(String::as_str),
            Some("/protons/Cachy=v1")
        );
        assert!(!config.games.contains_key("ccc"));
        assert!(!config.games.contains_key(""));
        assert!(!config.games.contains_key("bad/name"));
    }

    #[test]
    fn empty_file_means_epic() {
        assert_eq!(ProtonConfig::parse(""), ProtonConfig::default());
    }

    #[test]
    fn serialize_round_trip() {
        let mut config = ProtonConfig {
            default: "/protons/DW-Proton Latest".to_owned(),
            ..ProtonConfig::default()
        };
        config.set_game("525aa".to_owned(), EPIC.to_owned());
        let titles = BTreeMap::from([("525aa".to_owned(), "Zenless\r\nZone Zero".to_owned())]);
        let text = config.serialize(&titles).unwrap();
        assert!(text.contains("# Zenless  Zone Zero\ngame.525aa=epic\n"));
        assert_eq!(ProtonConfig::parse(&text), config);
    }

    #[test]
    fn rejects_newline_and_invalid_keys_on_serialize() {
        let mut config = ProtonConfig {
            default: "/protons/DW\ngame.injected=epic".to_owned(),
            ..ProtonConfig::default()
        };
        assert!(config.serialize(&BTreeMap::new()).is_err());

        config.default = EPIC.to_owned();
        config
            .games
            .insert("bad=key".to_owned(), "/protons/DW".to_owned());
        assert!(config.serialize(&BTreeMap::new()).is_err());
    }

    #[test]
    fn save_is_atomic_0600_and_ignores_predetermined_tmp_symlink() {
        let td = TempDir::new("save");
        let conf_path = td.path().join("proton.conf");
        let decoy = td.path().join("decoy");
        fs::write(&decoy, "untouched").unwrap();
        std::os::unix::fs::symlink(&decoy, td.path().join("proton.conf.tmp")).unwrap();

        let mut config = ProtonConfig {
            default: "/protons/DW".to_owned(),
            ..ProtonConfig::default()
        };
        config.set_game("app1".to_owned(), EPIC.to_owned());
        config.save(&conf_path, &BTreeMap::new()).unwrap();

        assert_eq!(fs::read_to_string(&decoy).unwrap(), "untouched");
        let mode = fs::metadata(&conf_path).unwrap().permissions().mode() & 0o777;
        assert_eq!(mode, 0o600);
        assert_eq!(ProtonConfig::load(&conf_path).unwrap(), config);

        // Ошибка при save не оставляет временные файлы.
        let bad_target = td.path().join("is-a-dir");
        fs::create_dir(&bad_target).unwrap();
        assert!(config.save(&bad_target, &BTreeMap::new()).is_err());
        let leftovers: Vec<_> = fs::read_dir(td.path())
            .unwrap()
            .flatten()
            .filter(|e| {
                e.file_name()
                    .to_string_lossy()
                    .starts_with(".proton.conf.tmp.")
            })
            .collect();
        assert!(leftovers.is_empty());
    }

    #[test]
    fn load_returns_err_on_non_utf8_and_oversized_file() {
        let td = TempDir::new("load-err");
        let bad_utf8 = td.path().join("bad.conf");
        fs::write(&bad_utf8, [0xff, 0xfe, b'\n']).unwrap();
        assert!(ProtonConfig::load(&bad_utf8).is_err());

        let big = td.path().join("big.conf");
        fs::write(&big, vec![b'a'; (MAX_TEXT_CONFIG_BYTES as usize) + 16]).unwrap();
        assert!(ProtonConfig::load(&big).is_err());
    }
}
