//! Чтение внешних файлов с жёстким лимитом размера (защита от OOM на битых/подменённых файлах).

use std::fs::File;
use std::io::{self, Read};
use std::path::Path;

pub const MAX_CATALOG_BYTES: u64 = 64 * 1024 * 1024;
pub const MAX_INSTALLATIONS_BYTES: u64 = 16 * 1024 * 1024;
pub const MAX_TEXT_CONFIG_BYTES: u64 = 1024 * 1024;

pub fn read_to_string_limited(path: &Path, max_bytes: u64) -> io::Result<String> {
    let file = File::open(path)?;
    let mut buf = Vec::new();
    file.take(max_bytes.saturating_add(1))
        .read_to_end(&mut buf)?;
    if buf.len() as u64 > max_bytes {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            format!("file exceeds limit of {max_bytes} bytes"),
        ));
    }
    String::from_utf8(buf).map_err(|error| io::Error::new(io::ErrorKind::InvalidData, error))
}

#[cfg(test)]
pub(crate) struct TempDir(std::path::PathBuf);

#[cfg(test)]
impl TempDir {
    pub(crate) fn new(name: &str) -> Self {
        use std::sync::atomic::{AtomicUsize, Ordering};
        static COUNTER: AtomicUsize = AtomicUsize::new(0);
        let dir = std::env::temp_dir().join(format!(
            "epic-games-test-{name}-{}-{}",
            std::process::id(),
            COUNTER.fetch_add(1, Ordering::Relaxed)
        ));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        Self(dir)
    }

    pub(crate) fn path(&self) -> &Path {
        &self.0
    }
}

#[cfg(test)]
impl Drop for TempDir {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;

    #[test]
    fn rejects_file_larger_than_limit() {
        let dir = TempDir::new("fs-util");
        let path = dir.path().join("big.txt");
        fs::write(&path, "0123456789ABCDEF").unwrap();

        assert_eq!(
            read_to_string_limited(&path, 16).unwrap(),
            "0123456789ABCDEF"
        );
        let err = read_to_string_limited(&path, 15).unwrap_err();
        assert_eq!(err.kind(), io::ErrorKind::InvalidData);
    }
}
