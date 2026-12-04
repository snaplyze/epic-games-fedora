//! Поиск установленных Proton: ProtonPlus и ручные установки (compatibilitytools.d),
//! Steam (обычный и Flatpak) и системные пакеты.

use std::collections::BTreeSet;
use std::ffi::{CString, c_char, c_int};
use std::fs;
use std::os::unix::ffi::OsStrExt;
use std::path::{Component, Path, PathBuf};

use crate::fs_util::{MAX_TEXT_CONFIG_BYTES, read_to_string_limited};

unsafe extern "C" {
    fn access(pathname: *const c_char, mode: c_int) -> c_int;
}

const X_OK: c_int = 1;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProtonInstall {
    /// Каталог с исполняемым `proton`; это значение пишется в proton.conf.
    pub dir: PathBuf,
    pub name: String,
    /// Версия из файла `version` (после опционального timestamp), если есть.
    pub version: Option<String>,
}

impl ProtonInstall {
    pub fn label(&self) -> String {
        match &self.version {
            Some(version) if version != &self.name => format!("{} ({version})", self.name),
            _ => self.name.clone(),
        }
    }
}

fn is_executable(path: &Path) -> bool {
    let Ok(meta) = fs::metadata(path) else {
        return false;
    };
    if !meta.is_file() {
        return false;
    }
    let Ok(c_path) = CString::new(path.as_os_str().as_bytes()) else {
        return false;
    };
    // SAFETY: `c_path` — валидная NUL-терминированная строка на время вызова libc::access.
    unsafe { access(c_path.as_ptr(), X_OK) == 0 }
}

#[derive(Debug, Clone, PartialEq, Eq)]
enum VdfToken {
    Str(String),
    LBrace,
    RBrace,
}

fn tokenize_vdf(text: &str) -> Vec<VdfToken> {
    let mut tokens = Vec::new();
    let mut chars = text.chars().peekable();
    while let Some(ch) = chars.next() {
        if ch.is_whitespace() {
            continue;
        }
        if ch == '/' && chars.peek() == Some(&'/') {
            for c in chars.by_ref() {
                if c == '\n' {
                    break;
                }
            }
            continue;
        }
        match ch {
            '{' => tokens.push(VdfToken::LBrace),
            '}' => tokens.push(VdfToken::RBrace),
            '"' => {
                let mut val = String::new();
                while let Some(c) = chars.next() {
                    if c == '"' {
                        break;
                    }
                    if c == '\\' {
                        match chars.next() {
                            Some('n') => val.push('\n'),
                            Some('t') => val.push('\t'),
                            Some('r') => val.push('\r'),
                            Some(other) => val.push(other),
                            None => break,
                        }
                    } else {
                        val.push(c);
                    }
                }
                tokens.push(VdfToken::Str(val));
            }
            _ => {
                let mut val = String::from(ch);
                while let Some(&c) = chars.peek() {
                    if c.is_whitespace() || c == '{' || c == '}' || c == '"' {
                        break;
                    }
                    val.push(c);
                    chars.next();
                }
                tokens.push(VdfToken::Str(val));
            }
        }
    }
    tokens
}

/// Все пары `(depth, key, value)` из VDF-файла (исключая заголовки блоков `key {`).
fn vdf_pairs(text: &str) -> Vec<(usize, String, String)> {
    let tokens = tokenize_vdf(text);
    let mut pairs = Vec::new();
    let mut depth = 0usize;
    let mut i = 0usize;
    while i < tokens.len() {
        match &tokens[i] {
            VdfToken::LBrace => {
                depth += 1;
                i += 1;
            }
            VdfToken::RBrace => {
                depth = depth.saturating_sub(1);
                i += 1;
            }
            VdfToken::Str(key) => {
                if let Some(VdfToken::Str(value)) = tokens.get(i + 1) {
                    pairs.push((depth, key.clone(), value.clone()));
                    i += 2;
                } else {
                    i += 1;
                }
            }
        }
    }
    pairs
}

fn vdf_value_ci(text: &str, key: &str) -> Option<String> {
    vdf_pairs(text)
        .into_iter()
        .find(|(_, k, v)| k.eq_ignore_ascii_case(key) && !v.is_empty())
        .map(|(_, _, v)| v)
}

fn parse_library_paths(text: &str) -> Vec<PathBuf> {
    let mut paths = Vec::new();
    for (depth, key, value) in vdf_pairs(text) {
        if value.is_empty() || !value.starts_with('/') {
            continue;
        }
        if key.eq_ignore_ascii_case("path") {
            paths.push(PathBuf::from(value));
        } else if depth == 1 && !key.is_empty() && key.chars().all(|c| c.is_ascii_digit()) {
            // Legacy Steam libraryfolders.vdf: `"1" "/path/to/SteamLibrary"`.
            paths.push(PathBuf::from(value));
        }
    }
    paths
}

fn parse_version_text(text: &str) -> Option<String> {
    let line = text.lines().map(str::trim).find(|line| !line.is_empty())?;
    let mut parts = line.splitn(2, char::is_whitespace);
    let first = parts.next().unwrap_or_default();
    if let Some(rest) = parts.next() {
        let rest = rest.trim();
        if !rest.is_empty() && first.chars().all(|c| c.is_ascii_digit()) {
            return Some(rest.to_owned());
        }
    }
    Some(line.to_owned())
}

fn resolve_install_dir(base: &Path, raw: &str) -> PathBuf {
    let p = Path::new(raw);
    let mut out = if p.is_absolute() {
        PathBuf::new()
    } else {
        base.to_path_buf()
    };
    for comp in p.components() {
        if comp != Component::CurDir {
            out.push(comp.as_os_str());
        }
    }
    out
}

pub fn read_install(dir: &Path) -> Option<ProtonInstall> {
    let vdf_text =
        read_to_string_limited(&dir.join("compatibilitytool.vdf"), MAX_TEXT_CONFIG_BYTES).ok();
    let install_dir = vdf_text
        .as_deref()
        .and_then(|text| vdf_value_ci(text, "install_path"))
        .map(|rel| resolve_install_dir(dir, &rel))
        .unwrap_or_else(|| dir.to_path_buf());

    // Путь будет записываться в текстовый proton.conf: пропускаем non-UTF-8 и запрещённые символы.
    let dir_str = install_dir.to_str()?;
    if dir_str.contains(['\n', '\r', '\0']) {
        return None;
    }

    if !is_executable(&install_dir.join("proton")) {
        return None;
    }

    let dir_name = dir.file_name()?.to_str()?.to_owned();
    let name = vdf_text
        .as_deref()
        .and_then(|text| vdf_value_ci(text, "display_name"))
        .unwrap_or(dir_name);
    let version = read_to_string_limited(&install_dir.join("version"), MAX_TEXT_CONFIG_BYTES)
        .ok()
        .and_then(|text| parse_version_text(&text));
    Some(ProtonInstall {
        dir: install_dir,
        name,
        version,
    })
}

fn steam_roots(home: &Path) -> Vec<PathBuf> {
    vec![
        home.join(".local/share/Steam"),
        home.join(".steam/root"),
        home.join(".steam/steam"),
        home.join(".var/app/com.valvesoftware.Steam/data/Steam"),
    ]
}

fn default_system_dirs() -> Vec<PathBuf> {
    vec![
        PathBuf::from("/usr/share/steam/compatibilitytools.d"),
        PathBuf::from("/usr/local/share/steam/compatibilitytools.d"),
    ]
}

fn search_dirs_with_system(home: &Path, system_dirs: &[PathBuf]) -> Vec<PathBuf> {
    let mut dirs = Vec::new();
    let mut seen_roots = BTreeSet::new();
    for root in steam_roots(home) {
        let Ok(canonical_root) = fs::canonicalize(&root) else {
            continue;
        };
        if !seen_roots.insert(canonical_root) {
            continue;
        }
        dirs.push(root.join("compatibilitytools.d"));
        let library_file = root.join("steamapps/libraryfolders.vdf");
        let mut libraries = vec![root.clone()];
        if let Ok(text) = read_to_string_limited(&library_file, MAX_TEXT_CONFIG_BYTES) {
            libraries.extend(parse_library_paths(&text));
        }
        dirs.extend(
            libraries
                .into_iter()
                .map(|library| library.join("steamapps/common")),
        );
    }
    dirs.extend(system_dirs.iter().cloned());

    // Дедуплицируем родительские каталоги поиска по каноническому пути,
    // чтобы не сканировать одни и те же каталоги повторно и при этом сохранить
    // symlink-алиасы подкаталогов (например, DW-Proton Latest).
    let mut unique_dirs = Vec::new();
    let mut seen_dirs = BTreeSet::new();
    for dir in dirs {
        let Ok(canonical_dir) = fs::canonicalize(&dir) else {
            continue;
        };
        if seen_dirs.insert(canonical_dir) {
            unique_dirs.push(dir);
        }
    }
    unique_dirs
}

pub fn discover_in(home: &Path, system_dirs: &[PathBuf]) -> Vec<ProtonInstall> {
    let mut seen_entries = BTreeSet::new();
    let mut found = Vec::new();
    for dir in search_dirs_with_system(home, system_dirs) {
        let Ok(entries) = fs::read_dir(&dir) else {
            continue;
        };
        for entry in entries.flatten() {
            let path = entry.path();
            if !fs::metadata(&path).is_ok_and(|meta| meta.is_dir()) {
                continue;
            }
            if !seen_entries.insert(path.clone()) {
                continue;
            }
            if let Some(install) = read_install(&path) {
                found.push(install);
            }
        }
    }
    found.sort_by_cached_key(|install| (install.label().to_lowercase(), install.dir.clone()));
    found
}

pub fn discover(home: &Path) -> Vec<ProtonInstall> {
    discover_in(home, &default_system_dirs())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fs_util::TempDir;
    use std::fs;
    use std::os::unix::fs::PermissionsExt;

    fn fake_proton(dir: &Path, executable: bool) {
        fs::create_dir_all(dir).unwrap();
        let proton = dir.join("proton");
        fs::write(&proton, "#!/bin/sh\n").unwrap();
        let mode = if executable { 0o755 } else { 0o644 };
        fs::set_permissions(&proton, fs::Permissions::from_mode(mode)).unwrap();
    }

    #[test]
    fn reads_display_name_and_version_with_spaces_and_without_timestamp() {
        let home = TempDir::new("names");
        let dw = home
            .path()
            .join(".local/share/Steam/compatibilitytools.d/DW-Proton Latest");
        fake_proton(&dw, true);
        fs::write(
            dw.join("compatibilitytool.vdf"),
            "\"compatibilitytools\"\n{\n  \"compat_tools\"\n  {\n    \"DW-Proton Latest\" // name\n    {\n      \"Display_Name\" \"DW-Proton \\\"Quoted\\\" \\\\ Latest\"\n    }\n  }\n}\n",
        )
        .unwrap();
        fs::write(dw.join("version"), "1777248153 dwproton 10.0 beta\n").unwrap();

        let no_ts = home
            .path()
            .join(".local/share/Steam/compatibilitytools.d/Plain");
        fake_proton(&no_ts, true);
        fs::write(no_ts.join("version"), "GE-Proton10-34\n").unwrap();

        let found = discover_in(home.path(), &[]);
        assert_eq!(found.len(), 2);
        assert_eq!(
            found[0].label(),
            "DW-Proton \"Quoted\" \\ Latest (dwproton 10.0 beta)"
        );
        assert_eq!(found[1].label(), "Plain (GE-Proton10-34)");
    }

    #[test]
    fn supports_install_path_and_legacy_and_uppercase_libraryfolders() {
        let home = TempDir::new("libraries");
        let library1 = home.path().join("library1");
        let library2 = home.path().join("library2");
        let steam = home.path().join(".local/share/Steam/steamapps");
        fs::create_dir_all(&steam).unwrap();
        fs::write(
            steam.join("libraryfolders.vdf"),
            format!(
                "\"libraryfolders\"\n{{\n  \"1\"\n  {{\n    \"Path\"\t\t\"{}\"\n  }}\n  \"2\"\t\t\"{}\"\n}}\n",
                library1.display(),
                library2.display()
            ),
        )
        .unwrap();
        fake_proton(&library1.join("steamapps/common/Proton 10.0"), true);
        fake_proton(
            &library1.join("steamapps/common/Proton EasyAntiCheat Runtime"),
            false,
        );
        fake_proton(&library2.join("steamapps/common/Proton Legacy"), true);

        // compatibilitytool.vdf с вложенным install_path и "./".
        let wrapper = home
            .path()
            .join(".local/share/Steam/compatibilitytools.d/WrapperTool");
        let nested = wrapper.join("inner");
        fake_proton(&nested, true);
        fs::write(
            wrapper.join("compatibilitytool.vdf"),
            "\"compatibilitytools\" { \"compat_tools\" { \"w\" { \"install_path\" \"./inner\" \"display_name\" \"Nested Proton\" } } }\n",
        )
        .unwrap();

        let dot_tool = home
            .path()
            .join(".local/share/Steam/compatibilitytools.d/DotSlashTool");
        fake_proton(&dot_tool, true);
        fs::write(
            dot_tool.join("compatibilitytool.vdf"),
            "\"compatibilitytools\" { \"compat_tools\" { \"d\" { \"install_path\" \"./\" \"display_name\" \"Dot Slash\" } } }\n",
        )
        .unwrap();

        let found = discover_in(home.path(), &[]);
        let labels: Vec<String> = found.iter().map(ProtonInstall::label).collect();
        assert_eq!(
            labels,
            vec![
                "Dot Slash".to_owned(),
                "Nested Proton".to_owned(),
                "Proton 10.0".to_owned(),
                "Proton Legacy".to_owned(),
            ]
        );
        assert_eq!(found[0].dir, dot_tool);
        assert_eq!(found[1].dir, nested);
    }

    #[test]
    fn keeps_symlink_alias_while_deduplicating_steam_root_symlink() {
        let home = TempDir::new("symlinks");
        let compat = home.path().join(".local/share/Steam/compatibilitytools.d");
        let real = compat.join("dwproton-10.0-26");
        fake_proton(&real, true);
        std::os::unix::fs::symlink(&real, compat.join("DW-Proton Latest")).unwrap();

        // Дубль корня Steam через симлинк не должен удваивать результаты.
        fs::create_dir_all(home.path().join(".steam")).unwrap();
        std::os::unix::fs::symlink(
            home.path().join(".local/share/Steam"),
            home.path().join(".steam/root"),
        )
        .unwrap();

        let found = discover_in(home.path(), &[]);
        let names: Vec<String> = found.iter().map(|i| i.name.clone()).collect();
        assert_eq!(
            names,
            vec!["DW-Proton Latest".to_owned(), "dwproton-10.0-26".to_owned()]
        );
    }

    #[test]
    fn scans_explicit_system_dirs_without_host_bleed() {
        let root = TempDir::new("sysdir");
        let home = root.path().join("home");
        let sys = root.path().join("sys-compat");
        fs::create_dir_all(&home).unwrap();
        fake_proton(&sys.join("System-Proton"), true);

        let found = discover_in(&home, &[sys]);
        assert_eq!(found.len(), 1);
        assert_eq!(found[0].label(), "System-Proton");
    }

    #[test]
    fn handles_broken_symlinks_flatpak_version_eq_name_and_case_insensitive_sort() {
        let home = TempDir::new("edge-cases");
        let flatpak_compat = home
            .path()
            .join(".var/app/com.valvesoftware.Steam/data/Steam/compatibilitytools.d");
        fs::create_dir_all(&flatpak_compat).unwrap();

        // Битый симлинк молча пропускается.
        std::os::unix::fs::symlink(
            home.path().join("does-not-exist"),
            flatpak_compat.join("Broken-Proton"),
        )
        .unwrap();

        // version == name не дублирует скобки в label().
        let z_proton = flatpak_compat.join("z-proton");
        fake_proton(&z_proton, true);
        fs::write(z_proton.join("version"), "123 z-proton\n").unwrap();

        // В ASCII 'B'(66) < 'a'(97), но без учёта регистра "alpha-proton" идёт раньше "Beta-Proton".
        let a_proton = flatpak_compat.join("alpha-proton");
        fake_proton(&a_proton, true);

        let b_proton = flatpak_compat.join("Beta-Proton");
        fake_proton(&b_proton, true);

        let found = discover_in(home.path(), &[]);
        let labels: Vec<String> = found.iter().map(ProtonInstall::label).collect();
        assert_eq!(
            labels,
            vec![
                "alpha-proton".to_owned(),
                "Beta-Proton".to_owned(),
                "z-proton".to_owned(),
            ]
        );
    }
}
