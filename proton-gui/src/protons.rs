//! Поиск установленных Proton: ProtonPlus и ручные установки (compatibilitytools.d),
//! Steam (обычный и Flatpak) и системные пакеты.

use std::collections::BTreeSet;
use std::fs;
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProtonInstall {
    /// Каталог с исполняемым `proton`; это значение пишется в proton.conf.
    pub dir: PathBuf,
    pub name: String,
    /// Версия из файла `version` (вторая колонка), если есть.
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
    fs::metadata(path)
        .map(|meta| meta.is_file() && meta.permissions().mode() & 0o111 != 0)
        .unwrap_or(false)
}

/// Значение `"key" "value"` из VDF-файла Steam (первое вхождение).
fn vdf_value(text: &str, key: &str) -> Option<String> {
    vdf_values(text, key).into_iter().next()
}

/// Все значения `"key" "value"` из VDF-файла Steam.
fn vdf_values(text: &str, key: &str) -> Vec<String> {
    let needle = format!("\"{key}\"");
    text.lines()
        .filter_map(|line| {
            let rest = line.trim().strip_prefix(&needle)?.trim();
            let value = rest.strip_prefix('"')?.split('"').next()?;
            (!value.is_empty()).then(|| value.to_owned())
        })
        .collect()
}

pub fn read_install(dir: &Path) -> Option<ProtonInstall> {
    if !is_executable(&dir.join("proton")) {
        return None;
    }
    let dir_name = dir.file_name()?.to_string_lossy().into_owned();
    let name = fs::read_to_string(dir.join("compatibilitytool.vdf"))
        .ok()
        .and_then(|text| vdf_value(&text, "display_name"))
        .unwrap_or(dir_name);
    let version = fs::read_to_string(dir.join("version"))
        .ok()
        .and_then(|text| text.split_whitespace().nth(1).map(str::to_owned));
    Some(ProtonInstall {
        dir: dir.to_path_buf(),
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
    for root in steam_roots(home) {
        dirs.push(root.join("compatibilitytools.d"));
        let library_file = root.join("steamapps/libraryfolders.vdf");
        let mut libraries = vec![root.clone()];
        if let Ok(text) = fs::read_to_string(&library_file) {
            libraries.extend(vdf_values(&text, "path").into_iter().map(PathBuf::from));
        }
        dirs.extend(
            libraries
                .into_iter()
                .map(|library| library.join("steamapps/common")),
        );
    }
    dirs.extend(system_dirs.iter().cloned());
    dirs
}

pub fn discover_in(home: &Path, system_dirs: &[PathBuf]) -> Vec<ProtonInstall> {
    let mut seen = BTreeSet::new();
    let mut found = Vec::new();
    for dir in search_dirs_with_system(home, system_dirs) {
        let Ok(entries) = fs::read_dir(&dir) else {
            continue;
        };
        for entry in entries.flatten() {
            let path = entry.path();
            let Ok(canonical) = fs::canonicalize(&path) else {
                continue;
            };
            if seen.contains(&canonical) {
                continue;
            }
            if let Some(install) = read_install(&path) {
                seen.insert(canonical);
                found.push(install);
            }
        }
    }
    found.sort_by_key(|install| install.label().to_lowercase());
    found
}

pub fn discover(home: &Path) -> Vec<ProtonInstall> {
    discover_in(home, &default_system_dirs())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::sync::atomic::{AtomicUsize, Ordering};

    struct TempDir(PathBuf);

    impl TempDir {
        fn new(name: &str) -> Self {
            static COUNTER: AtomicUsize = AtomicUsize::new(0);
            let seq = COUNTER.fetch_add(1, Ordering::Relaxed);
            let dir = std::env::temp_dir().join(format!(
                "epic-games-proton-test-{name}-{}-{seq}",
                std::process::id()
            ));
            let _ = fs::remove_dir_all(&dir);
            fs::create_dir_all(&dir).unwrap();
            Self(dir)
        }

        fn path(&self) -> &Path {
            &self.0
        }
    }

    impl Drop for TempDir {
        fn drop(&mut self) {
            let _ = fs::remove_dir_all(&self.0);
        }
    }

    fn fake_proton(dir: &Path, executable: bool) {
        fs::create_dir_all(dir).unwrap();
        let proton = dir.join("proton");
        fs::write(&proton, "#!/bin/sh\n").unwrap();
        let mode = if executable { 0o755 } else { 0o644 };
        fs::set_permissions(&proton, fs::Permissions::from_mode(mode)).unwrap();
    }

    #[test]
    fn reads_display_name_and_version() {
        let home = TempDir::new("names");
        let dw = home
            .path()
            .join(".local/share/Steam/compatibilitytools.d/DW-Proton Latest");
        fake_proton(&dw, true);
        fs::write(
            dw.join("compatibilitytool.vdf"),
            "\"compatibilitytools\"\n{\n  \"compat_tools\"\n  {\n    \"DW-Proton Latest\" // name\n    {\n      \"display_name\" \"DW-Proton Latest\"\n    }\n  }\n}\n",
        )
        .unwrap();
        fs::write(dw.join("version"), "1777248153 dwproton-10.0-26\n").unwrap();

        let found = discover_in(home.path(), &[]);
        assert_eq!(found.len(), 1);
        assert_eq!(found[0].label(), "DW-Proton Latest (dwproton-10.0-26)");
    }

    #[test]
    fn finds_steam_library_protons_and_skips_non_protons() {
        let home = TempDir::new("libraries");
        let library = home.path().join("library");
        let steam = home.path().join(".local/share/Steam/steamapps");
        fs::create_dir_all(&steam).unwrap();
        fs::write(
            steam.join("libraryfolders.vdf"),
            format!(
                "\"libraryfolders\"\n{{\n  \"1\"\n  {{\n    \"path\"\t\t\"{}\"\n  }}\n}}\n",
                library.display()
            ),
        )
        .unwrap();
        fake_proton(&library.join("steamapps/common/Proton 10.0"), true);
        fake_proton(
            &library.join("steamapps/common/Proton EasyAntiCheat Runtime"),
            false,
        );
        fs::create_dir_all(library.join("steamapps/common/SteamLinuxRuntime_sniper")).unwrap();

        let labels: Vec<String> = discover_in(home.path(), &[])
            .iter()
            .map(ProtonInstall::label)
            .collect();
        assert_eq!(labels, vec!["Proton 10.0".to_owned()]);
    }

    #[test]
    fn deduplicates_symlinked_steam_roots() {
        let home = TempDir::new("symlinks");
        fake_proton(
            &home
                .path()
                .join(".local/share/Steam/compatibilitytools.d/GE-Proton10-34"),
            true,
        );
        fs::create_dir_all(home.path().join(".steam")).unwrap();
        std::os::unix::fs::symlink(
            home.path().join(".local/share/Steam"),
            home.path().join(".steam/root"),
        )
        .unwrap();

        assert_eq!(discover_in(home.path(), &[]).len(), 1);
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
}
