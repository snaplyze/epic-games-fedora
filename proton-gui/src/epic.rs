//! Данные Epic Games Launcher: установленные Windows-игры и состояние перехвата Proton.

use std::collections::BTreeMap;
use std::fs::File;
use std::io::{BufRead, BufReader, Read};
use std::path::{Path, PathBuf};
use std::process::Command;

use serde_json::Value;

use crate::config::is_valid_app_name;
use crate::fs_util::{MAX_CATALOG_BYTES, MAX_INSTALLATIONS_BYTES, read_to_string_limited};
use crate::i18n::russian;

pub const HOOK: &str = "/usr/libexec/epic-games-fedora/epic-games-proton-hook";

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Game {
    /// Имя префикса Proton (artifactId), ключ `game.<app_name>` в proton.conf.
    pub app_name: String,
    pub title: String,
    pub dir: String,
}

pub fn data_dir(home: &Path) -> PathBuf {
    home.join(".local/share/com.epicgames.eglv2")
}

/// Названия из кэша каталога: items.<itemId>.item.title.
fn catalog_titles(data_dir: &Path) -> BTreeMap<String, String> {
    let Ok(text) = read_to_string_limited(
        &data_dir.join("cache/prod/catalog-cache.json"),
        MAX_CATALOG_BYTES,
    ) else {
        return BTreeMap::new();
    };
    let Ok(Value::Object(root)) = serde_json::from_str::<Value>(&text) else {
        return BTreeMap::new();
    };
    let Some(Value::Object(items)) = root.get("items") else {
        return BTreeMap::new();
    };
    items
        .iter()
        .filter_map(|(item_id, entry)| {
            let title = entry.get("item")?.get("title")?.as_str()?.trim();
            (!title.is_empty()).then(|| (item_id.clone(), title.to_owned()))
        })
        .collect()
}

/// Установленные Windows-игры из installations.jsonl (последняя запись на installationId,
/// с приоритетом `(complete == true, seq)` на одинаковый artifactId).
#[cfg(test)]
pub fn parse_installations(text: &str, titles: &BTreeMap<String, String>) -> Vec<Game> {
    parse_installations_lines(text.lines(), titles)
}

fn parse_installations_lines<'a>(
    lines: impl Iterator<Item = &'a str>,
    titles: &BTreeMap<String, String>,
) -> Vec<Game> {
    let mut latest: BTreeMap<String, (usize, Option<Value>)> = BTreeMap::new();
    for (seq, line) in lines.enumerate() {
        let Ok(record) = serde_json::from_str::<Value>(line) else {
            continue;
        };
        let Some(id) = record.get("installationId").and_then(Value::as_str) else {
            continue;
        };
        let deleted = record.get("deleted").and_then(Value::as_bool) == Some(true);
        latest.insert(id.to_owned(), (seq, (!deleted).then_some(record)));
    }

    let mut games: BTreeMap<String, (bool, usize, Game)> = BTreeMap::new();
    for (seq, maybe_record) in latest.into_values() {
        let Some(record) = maybe_record else {
            continue;
        };
        if record.get("platform").and_then(Value::as_str) != Some("Windows") {
            continue;
        }
        let Some(app_name) = record.get("artifactId").and_then(Value::as_str) else {
            continue;
        };
        if !is_valid_app_name(app_name) {
            continue;
        }
        let complete = record.get("complete").and_then(Value::as_bool) == Some(true);
        let dir = record
            .get("dir")
            .and_then(Value::as_str)
            .unwrap_or_default()
            .to_owned();
        let title = record
            .get("itemId")
            .and_then(Value::as_str)
            .and_then(|item_id| titles.get(item_id))
            .map(|title| title.trim())
            .filter(|title| !title.is_empty())
            .map(str::to_owned)
            .or_else(|| {
                Path::new(&dir)
                    .file_name()
                    .and_then(|name| name.to_str())
                    .map(str::trim)
                    .filter(|name| !name.is_empty())
                    .map(str::to_owned)
            })
            .unwrap_or_else(|| app_name.to_owned());

        let candidate = (
            complete,
            seq,
            Game {
                app_name: app_name.to_owned(),
                title,
                dir,
            },
        );
        match games.get(app_name) {
            Some((prev_complete, prev_seq, _))
                if (*prev_complete, *prev_seq) >= (complete, seq) => {}
            _ => {
                games.insert(app_name.to_owned(), candidate);
            }
        }
    }
    let mut games: Vec<Game> = games.into_values().map(|(_, _, game)| game).collect();
    games.sort_by_cached_key(|game| (game.title.to_lowercase(), game.app_name.clone()));
    games
}

fn read_installations_limited(path: &Path, max_bytes: u64) -> Option<Vec<String>> {
    let Ok(file) = File::open(path) else {
        return None;
    };
    let mut reader = BufReader::new(file.take(max_bytes.saturating_add(1)));
    let mut valid_lines = Vec::new();
    let mut raw = Vec::new();
    let mut total_bytes = 0u64;
    let mut line_no = 0usize;
    loop {
        raw.clear();
        match reader.read_until(b'\n', &mut raw) {
            Ok(0) => break,
            Ok(n) => {
                total_bytes = total_bytes.saturating_add(n as u64);
                if total_bytes > max_bytes {
                    eprintln!(
                        "epic-games-proton: {} exceeds limit of {max_bytes} bytes; skipping",
                        path.display()
                    );
                    return None;
                }
                line_no += 1;
                match std::str::from_utf8(&raw) {
                    Ok(line) => valid_lines.push(line.trim_end_matches(['\r', '\n']).to_owned()),
                    Err(error) => {
                        eprintln!(
                            "epic-games-proton: skipping non-UTF-8 line {line_no} in {}: {error}",
                            path.display()
                        );
                    }
                }
            }
            Err(error) => {
                eprintln!(
                    "epic-games-proton: error reading {}: {error}",
                    path.display()
                );
                break;
            }
        }
    }
    Some(valid_lines)
}

pub fn installed_games(home: &Path) -> Vec<Game> {
    let data_dir = data_dir(home);
    let path = data_dir.join("installations.jsonl");
    let Some(valid_lines) = read_installations_limited(&path, MAX_INSTALLATIONS_BYTES) else {
        return Vec::new();
    };
    if valid_lines.is_empty() {
        return Vec::new();
    }
    let titles = catalog_titles(&data_dir);
    parse_installations_lines(valid_lines.iter().map(String::as_str), &titles)
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum HookState {
    /// Выбор Proton работает для всех готовых runtime Epic.
    Active(Vec<String>),
    /// Epic ещё скачивает/распаковывает свой Proton (нет активных и нет неактивных).
    Incomplete(Vec<String>),
    /// Epic ещё не скачал свой Proton.
    NoRuntime,
    Failed(String),
}

fn run_hook(hook_bin: &Path, args: &[&str]) -> Result<String, String> {
    let output = Command::new(hook_bin)
        .args(args)
        .output()
        .map_err(|error| {
            let bin = hook_bin.display();
            if russian() {
                format!("не удалось запустить {bin}: {error}")
            } else {
                format!("could not run {bin}: {error}")
            }
        })?;
    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Err(format!(
            "{} {}: {}",
            hook_bin.display(),
            args.join(" "),
            stderr.trim()
        ));
    }
    Ok(String::from_utf8_lossy(&output.stdout).into_owned())
}

pub fn parse_status(text: &str) -> HookState {
    let mut active = Vec::new();
    let mut incomplete = Vec::new();
    let mut problems = Vec::new();
    for line in text.lines() {
        match line.split_once('\t') {
            Some((runtime, "active")) => active.push(runtime.to_owned()),
            Some((runtime, "incomplete")) => incomplete.push(runtime.to_owned()),
            Some((runtime, state)) => problems.push(format!("{runtime}: {state}")),
            None => {}
        }
    }
    if !problems.is_empty() {
        let list = problems.join(", ");
        return HookState::Failed(if russian() {
            format!("перехват не подключён ({list})")
        } else {
            format!("the hook is not installed ({list})")
        });
    }
    if !active.is_empty() {
        HookState::Active(active)
    } else if !incomplete.is_empty() {
        HookState::Incomplete(incomplete)
    } else {
        HookState::NoRuntime
    }
}

/// Читает состояние перехвата без модификации каталогов runtime (read-only для `--list`).
pub fn hook_status() -> HookState {
    hook_status_with(Path::new(HOOK))
}

fn hook_status_with(hook_bin: &Path) -> HookState {
    match run_hook(hook_bin, &["status"]) {
        Ok(text) => parse_status(&text),
        Err(error) => HookState::Failed(error),
    }
}

/// Ставит заглушку во все готовые runtime и возвращает состояние за один запуск процесса.
pub fn apply_hook() -> HookState {
    apply_hook_with(Path::new(HOOK))
}

fn apply_hook_with(hook_bin: &Path) -> HookState {
    match run_hook(hook_bin, &["apply", "--status"]) {
        Ok(text) => parse_status(&text),
        Err(error) => HookState::Failed(error),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fs_util::TempDir;
    use std::fs;
    use std::os::unix::fs::PermissionsExt;

    const INSTALLATIONS: &str = r#"{"version":1,"writtenAt":"2026-10-16T08:40:42Z","entries":0}
{"installationId":"F8","complete":true,"dir":"/home/user/Games/ZenlessZoneZero","platform":"Windows","itemId":"825cd","artifactId":"525aa"}
{"installationId":"F8","deleted":true}
{"installationId":"6A","complete":false,"dir":"/mnt/games/EpicGames/ZenlessZoneZero","platform":"Windows","itemId":"825cd","artifactId":"525aa"}
{"installationId":"6A","complete":true,"dir":"/mnt/games/EpicGames/ZenlessZoneZero","platform":"Windows","itemId":"825cd","artifactId":"525aa"}
{"installationId":"UE","complete":true,"dir":"/home/user/Games/UE","platform":"Linux","itemId":"ue","artifactId":"UE_5"}
{"installationId":"XX","complete":true,"dir":"/home/user/Games/Mystery","platform":"Windows","itemId":"unknown","artifactId":"mystery"}
not json
"#;

    #[test]
    fn keeps_latest_windows_installs() {
        let titles = BTreeMap::from([("825cd".to_owned(), "Zenless Zone Zero".to_owned())]);
        let games = parse_installations(INSTALLATIONS, &titles);
        assert_eq!(
            games,
            vec![
                Game {
                    app_name: "mystery".to_owned(),
                    title: "Mystery".to_owned(),
                    dir: "/home/user/Games/Mystery".to_owned(),
                },
                Game {
                    app_name: "525aa".to_owned(),
                    title: "Zenless Zone Zero".to_owned(),
                    dir: "/mnt/games/EpicGames/ZenlessZoneZero".to_owned(),
                },
            ]
        );
    }

    #[test]
    fn prefers_complete_and_later_sequence_regardless_of_installation_id() {
        let data = r#"
{"installationId":"AA","complete":true,"dir":"/games/Good","platform":"Windows","itemId":"id1","artifactId":"app1"}
{"installationId":"ZZ","complete":false,"dir":"/games/Incomplete","platform":"Windows","itemId":"id1","artifactId":"app1"}
{"installationId":"B1","complete":true,"dir":"/games/Old","platform":"Windows","itemId":"id2","artifactId":"app2"}
{"installationId":"A1","complete":true,"dir":"/games/Newer","platform":"Windows","itemId":"id2","artifactId":"app2"}
{"installationId":"C1","complete":true,"dir":"/games/Bad1","platform":"Windows","itemId":"id3","artifactId":"bad=id"}
{"installationId":"C2","complete":true,"dir":"/games/Bad2","platform":"Windows","itemId":"id4","artifactId":""}
{"installationId":"C3","complete":true,"dir":"   ","platform":"Windows","itemId":"blank","artifactId":"fallback_app"}
"#;
        let titles = BTreeMap::from([
            ("id1".to_owned(), "Game One".to_owned()),
            ("blank".to_owned(), "   ".to_owned()),
        ]);
        let games = parse_installations(data, &titles);
        assert_eq!(games.len(), 3);
        let by_id: BTreeMap<_, _> = games.into_iter().map(|g| (g.app_name.clone(), g)).collect();
        assert_eq!(by_id["app1"].dir, "/games/Good");
        assert_eq!(by_id["app2"].dir, "/games/Newer");
        assert_eq!(by_id["fallback_app"].title, "fallback_app");
    }

    #[test]
    fn installed_games_skips_non_utf8_line_and_handles_whitespace_catalog_title() {
        let home = TempDir::new("nonutf8");
        let dd = data_dir(home.path());
        fs::create_dir_all(dd.join("cache/prod")).unwrap();
        fs::write(
            dd.join("cache/prod/catalog-cache.json"),
            r#"{"items":{"blank":{"item":{"title":"   "}},"real":{"item":{"title":"Real Title"}}}}"#,
        )
        .unwrap();

        let mut raw = Vec::new();
        raw.extend_from_slice(b"{\"installationId\":\"1\",\"complete\":true,\"dir\":\"/g/Bad\",\"platform\":\"Windows\",\"artifactId\":\"\xff\"}\n");
        raw.extend_from_slice(b"{\"installationId\":\"2\",\"complete\":true,\"dir\":\"/g/FallbackDir\",\"platform\":\"Windows\",\"itemId\":\"blank\",\"artifactId\":\"app_blank\"}\n");
        raw.extend_from_slice(b"{\"installationId\":\"3\",\"complete\":true,\"dir\":\"/g/Other\",\"platform\":\"Windows\",\"itemId\":\"real\",\"artifactId\":\"app_real\"}\n");
        fs::write(dd.join("installations.jsonl"), raw).unwrap();

        let games = installed_games(home.path());
        assert_eq!(games.len(), 2);
        assert_eq!(games[0].title, "FallbackDir");
        assert_eq!(games[1].title, "Real Title");
    }

    #[test]
    fn installed_games_falls_back_on_corrupt_catalog_cache() {
        let home = TempDir::new("corrupt-catalog");
        let dd = data_dir(home.path());
        fs::create_dir_all(dd.join("cache/prod")).unwrap();
        fs::write(dd.join("cache/prod/catalog-cache.json"), "{not-valid-json").unwrap();
        fs::write(
            dd.join("installations.jsonl"),
            "{\"installationId\":\"1\",\"complete\":true,\"dir\":\"/games/FallbackTitle\",\"platform\":\"Windows\",\"itemId\":\"id1\",\"artifactId\":\"app1\"}\n",
        )
        .unwrap();

        let games = installed_games(home.path());
        assert_eq!(games.len(), 1);
        assert_eq!(games[0].title, "FallbackTitle");

        // catalog-cache.json с non-object `items` тоже не ломает список игр.
        fs::write(dd.join("cache/prod/catalog-cache.json"), r#"{"items":[]}"#).unwrap();
        let games = installed_games(home.path());
        assert_eq!(games.len(), 1);
        assert_eq!(games[0].title, "FallbackTitle");
    }

    #[test]
    fn read_installations_limited_rejects_oversized_journal() {
        let td = TempDir::new("jsonl-limit");
        let path = td.path().join("installations.jsonl");
        let line = "{\"installationId\":\"1\",\"complete\":true}\n";
        fs::write(&path, format!("{line}{line}")).unwrap();

        assert_eq!(
            read_installations_limited(&path, (line.len() * 2) as u64)
                .unwrap()
                .len(),
            2
        );
        assert!(read_installations_limited(&path, (line.len() * 2 - 1) as u64).is_none());
    }

    #[test]
    fn parse_status_distinguishes_incomplete_and_active_plus_inactive() {
        assert_eq!(
            parse_status("GE-Proton10-34\tactive\nGE-Proton11-1\tincomplete\n"),
            HookState::Active(vec!["GE-Proton10-34".to_owned()])
        );
        assert_eq!(
            parse_status("GE-Proton11-1\tincomplete\n"),
            HookState::Incomplete(vec!["GE-Proton11-1".to_owned()])
        );
        assert_eq!(parse_status(""), HookState::NoRuntime);
        assert!(matches!(
            parse_status("GE-Proton10-34\tactive\nGE-Proton10-35\tinactive\n"),
            HookState::Failed(_)
        ));
        assert!(matches!(
            parse_status("GE-Proton10-34\tinactive\n"),
            HookState::Failed(_)
        ));
    }

    #[test]
    fn apply_hook_spawns_one_process_and_hook_status_is_read_only() {
        let td = TempDir::new("hook-procs");
        let log = td.path().join("calls.log");
        let fake_hook = td.path().join("fake-hook");
        fs::write(
            &fake_hook,
            format!(
                "#!/bin/sh\nprintf '%s\\n' \"$*\" >> '{}'\nprintf 'GE-Proton10-34\\tactive\\n'\n",
                log.display()
            ),
        )
        .unwrap();
        fs::set_permissions(&fake_hook, fs::Permissions::from_mode(0o755)).unwrap();

        assert_eq!(
            apply_hook_with(&fake_hook),
            HookState::Active(vec!["GE-Proton10-34".to_owned()])
        );
        assert_eq!(fs::read_to_string(&log).unwrap(), "apply --status\n");

        fs::write(&log, "").unwrap();
        assert_eq!(
            hook_status_with(&fake_hook),
            HookState::Active(vec!["GE-Proton10-34".to_owned()])
        );
        assert_eq!(fs::read_to_string(&log).unwrap(), "status\n");
    }
}
