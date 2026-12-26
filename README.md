<div align="center">

**English** · [Русский](README.ru.md)

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hero-en-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/hero-en-light.png">
  <img src="docs/assets/hero-en-light.png" alt="Epic Games Launcher for Fedora — Unofficial OpenPGP-signed RPM and DNF repository" width="100%">
</picture>

<h1 align="center">Epic Games Launcher for Fedora</h1>

<p align="center"><sub>Unofficial OpenPGP-signed RPM package and DNF repository for Fedora Linux (<code>x86_64</code>)</sub></p>

[![Latest release](https://img.shields.io/github/v/release/snaplyze/epic-games-fedora?style=for-the-badge&label=Release&color=3c6eb4)](https://github.com/snaplyze/epic-games-fedora/releases/latest)
[![Package CI](https://img.shields.io/github/actions/workflow/status/snaplyze/epic-games-fedora/package.yml?branch=main&style=for-the-badge&label=Package%20CI)](https://github.com/snaplyze/epic-games-fedora/actions/workflows/package.yml)
[![Release pipeline](https://img.shields.io/github/actions/workflow/status/snaplyze/epic-games-fedora/release.yml?branch=main&style=for-the-badge&label=Release%20Pipeline)](https://github.com/snaplyze/epic-games-fedora/actions/workflows/release.yml)
[![Fedora N & N-1 x86_64](https://img.shields.io/badge/Fedora-N%20%26%20N--1%20%28x86__64%29-3c6eb4?style=for-the-badge&logo=fedora&logoColor=white)](https://snaplyze.github.io/epic-games-fedora/)
[![Signed with OpenPGP and SLSA](https://img.shields.io/badge/Signed-OpenPGP%20%2B%20SLSA-2ea043?style=for-the-badge)](#security-and-verification)
[![MIT License (packaging)](https://img.shields.io/badge/License-MIT%20%28packaging%29-6e7681?style=for-the-badge)](LICENSE)

<br>

**[Quick Start](#quick-start)** · **[Features](#features)** · **[Choosing Proton](#choosing-proton)** · **[Security](#security-and-verification)** · **[Updates & Diagnostics](#updates-and-diagnostics)** · **[Building](#building-and-releases)** · **[Portal](https://snaplyze.github.io/epic-games-fedora/)**

</div>

---

## Quick Start

| Step | Action |
| :---: | --- |
| **1** | Add the signed DNF repository (`Fedora N` and `N-1`, `x86_64`, resolves `$releasever` automatically). |
| **2** | Install `epic-games-launcher` with `dnf` and confirm the OpenPGP signing key on first run. |
| **3** | Launch **Epic Games Launcher** from your application menu and sign in. |

```sh
sudo dnf config-manager addrepo --from-repofile=https://snaplyze.github.io/epic-games-fedora/epic-games-fedora.repo
sudo dnf install epic-games-launcher
```

> [!NOTE]
> On first install, `dnf` fetches the OpenPGP signing key from the repository (`gpgcheck=1`, `repo_gpgcheck=1`) and asks you to confirm importing it:
> ```text
> D3FE B3F2 2E98 F554 0B24  99BE 8209 0A28 7225 3FA2
> Epic Games Launcher for Fedora (Release Signing Key) <github@snaplyze.me>
> ```

<details>
<summary>Alternative: install an RPM manually from GitHub Releases</summary>

1. Download the `epic-games-launcher-*.fc<version>.x86_64.rpm` matching your Fedora release from the latest [GitHub Release](https://github.com/snaplyze/epic-games-fedora/releases/latest).
2. Import the signing key and install the package:

   ```sh
   sudo rpmkeys --import https://github.com/snaplyze/epic-games-fedora/releases/latest/download/RPM-GPG-KEY-epic-games-fedora
   sudo dnf install ./epic-games-launcher-*.x86_64.rpm
   ```

</details>

---

## Features

| Area | What it provides |
| --- | --- |
| **Native Fedora runtime** | Packages the official x86_64 AppImage system-wide against system WebKitGTK 4.1, GTK 3, and libsoup 3, with native Wayland support, app menu integration, and `com.epicgames.launcher://` URI handling. |
| **Signed DNF repository** | Hosted on [GitHub Pages](https://snaplyze.github.io/epic-games-fedora/) with `repodata` signed by OpenPGP (`repo_gpgcheck=1` + `gpgcheck=1`), resolving `$releasever` automatically and streaming RPM payloads from GitHub Releases. |
| **Automatic updates** | Updates arrive through regular `dnf upgrade` (and GNOME Software / KDE Discover), plus a hardened hourly `systemd` timer that verifies signatures before upgrading. |
| **Per-game Proton chooser** | Native GTK 4 / libadwaita window (`epic-games-proton`) to set a default Proton or per-game overrides across Epic's GE-Proton, DW-Proton, Proton-CachyOS, Steam Proton (native & Flatpak), and `compatibilitytools.d`. |
| **Protonfixes (`UMU_ID`)** | Passes `UMU_ID` and `STORE=egs` (parsed from the selected Proton's `umu-database.csv` via RFC 4180) so game-specific protonfixes apply automatically. |
| **Safe fallback & i18n** | Removing a third-party Proton or uninstalling this package cleanly falls back to Epic's own Proton (`proton.epic`). UI, tray menu, and notifications automatically follow the system locale (English / Russian). |

---

## Choosing Proton

<div align="center">
  <img src="docs/screenshots/proton-selection.png" alt="Epic Games: Proton selection window (GTK 4 / libadwaita)" width="680">
  <br>
  <sub><code>epic-games-proton</code> — native GTK 4 / libadwaita utility bundled with the package (localized in English and Russian).</sub>
</div>

<br>

Open **Epic Games: Proton selection** in any of three ways:

| Entry point | How to open |
| --- | --- |
| **Tray menu** | Click **Choose Proton for games** (first entry in the Epic Games Launcher tray icon). |
| **Application menu** | Right-click **Epic Games Launcher** and select **Choose Proton** (no duplicate launcher icon — `NoDisplay=true`). |
| **First-launch notification** | Click **Choose Proton** in the desktop notification shown the first time each Windows game starts (suppressed once you pick a Proton for that game). |

Inside the window:

- **Default** sets the Proton build used for all Windows games.
- **Games** lets you assign a separate Proton build to any installed Windows game.
- **Installing newer builds:** [ProtonPlus](https://flathub.org/apps/com.vysp3r.ProtonPlus) (with Steam selected as the launcher) is the easiest way to install DW-Proton, Proton-CachyOS, or the latest GE-Proton. Click **Refresh** in the chooser afterward; it scans native Steam libraries, Flatpak Steam, and `compatibilitytools.d`.

Proton selection activates automatically once Epic has downloaded its own Proton runtime (starting any Windows game once is enough).

> [!TIP]
> The tray menu item is injected when Epic is launched from the app menu or via a `com.epicgames.launcher://` URI. If you enable Epic's built-in "Run on startup" option, Epic starts directly without the tray wrapper; in that case open the chooser via right-click → **Choose Proton** in the app menu (which also reconnects the hook if Epic updates its Proton runtime in place).

<details>
<summary>Architecture: how Proton routing and tray integration work</summary>

```mermaid
flowchart LR
  Menu["App menu / URI"] --> Launch["epic-games-launch"]
  Launch -->|"LD_LIBRARY_PATH += tray shim"| EGL["EpicGamesLauncher (unmodified)"]
  EGL -->|"tray menu"| Shim["libayatana-appindicator3.so.1 shim"]
  Shim -->|"forwards via absolute DT_NEEDED"| SysTray["/usr/lib64/libayatana-appindicator3.so.1"]
  Shim -->|"Choose Proton"| GUI["epic-games-proton (GTK 4 / libadwaita)"]
  GUI <-->|"atomic save"| Conf["proton.conf"]
  EGL -->|"game start"| Stub["compat/runtime/.../proton (stub)"]
  Stub --> Router["epic-games-proton-router"]
  Router -->|"reads"| Conf
  Router -->|"strips tray dir from LD_LIBRARY_PATH"| Selected["Chosen Proton (+ UMU_ID / STORE=egs)"]
  Stub -.->|"fallback if removed / error"| Orig["proton.epic (Epic runtime)"]
```

- **Proton hook (`epic-games-proton-hook`):** watches `~/.local/share/com.epicgames.eglv2/compat/runtime/` via `epic-games-fedora-proton-hook.path`, atomically preserves Epic's original launcher script as `proton.epic`, and installs a lightweight stub that invokes `epic-games-proton-router`. If the package is removed or the chosen Proton disappears, the stub falls back directly to `proton.epic`.
- **Configuration & logs:**
  - Config: `${XDG_CONFIG_HOME:-~/.config}/epic-games-fedora/proton.conf`
  - Launch log: `${XDG_STATE_HOME:-~/.local/state}/epic-games-fedora/proton.log` (rotates to `proton.log.1` at ≥256 KiB)
- **Tray library shim (`/usr/lib64/epic-games-fedora/tray/libayatana-appindicator3.so.1`):** built with its own `SONAME` (`libepic-games-fedora-tray.so`) and an absolute `DT_NEEDED` pointing to `/usr/lib64/libayatana-appindicator3.so.1` to prevent `dlopen` recursion. It injects the menu entry only into `EpicGamesLauncher`, and the tray directory is stripped from `LD_LIBRARY_PATH` before launching games or `epic-games-proton`.

</details>

---

## Security and Verification

Every release goes through an automated, cryptographically verified pipeline:

- **OpenPGP signing (Ed25519):** signed with an offline certify-only primary key (`D3FE B3F2 2E98 F554 0B24  99BE 8209 0A28 7225 3FA2`) and a dedicated sign-only subkey isolated in a `main`-only GitHub Environment (`release`). Every RPM (`gpgcheck=1`), DNF `repodata/repomd.xml` (`repo_gpgcheck=1`), and `SHA256SUMS*` (`*.asc`) is signed; the public key is installed at `/etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora`.
- **SLSA Build Provenance attestations:** every release RPM, checksum manifest, and public key carries a GitHub Artifact Attestation tied to `.github/workflows/release.yml@refs/heads/main`.
- **Hardened updater:** `epic-games-fedora-update.service` runs with systemd sandboxing. Before upgrading, `epic-games-update` verifies the host Fedora release match, `gpgv` signature on `SHA256SUMS.fc<N>.asc`, SHA-256 digest, isolated `rpmkeys --checksig`, and RPM header metadata (`NAME`, `ARCH`, `EPOCHNUM`, `EVR`).
- **Unmodified proprietary binaries:** `EpicGamesLauncher` and `libEOSSDK-Linux-Shipping.so` are extracted verbatim from Epic's official AppImage (cross-checked against Epic's `stable-target.json` and download redirect) and are never patched, stripped, or exported as system libraries.

<details>
<summary>Verify release artifacts independently</summary>

```sh
# 1. Verify GitHub SLSA Build Provenance attestation for a downloaded RPM
gh attestation verify ./epic-games-launcher-*.x86_64.rpm --repo snaplyze/epic-games-fedora

# 2. Verify SHA256SUMS signature and checksum against the packaged public key
fc=$(rpm --eval '%{?fedora}')
gpg --dearmor --output /tmp/epic-key.gpg /etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora
gpgv --keyring /tmp/epic-key.gpg "SHA256SUMS.fc${fc}.asc" "SHA256SUMS.fc${fc}"
sha256sum --check "SHA256SUMS.fc${fc}"

# 3. Verify the RPM OpenPGP signature in an isolated rpmdb
rpmkeys --dbpath /tmp/epic-rpmdb --import /etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora
rpmkeys --dbpath /tmp/epic-rpmdb --checksig ./epic-games-launcher-*.x86_64.rpm
```

</details>

---

## Updates and Diagnostics

Packages installed from the DNF repository receive updates through standard `sudo dnf upgrade` (and desktop software centers), as well as automatically once an hour via `epic-games-fedora-update.timer`.

> [!NOTE]
> Epic's built-in self-updater only supports `.deb` and AppImage installations and does not run in an RPM install. All launcher updates are delivered through this repository.

### Useful commands

| Task | Command / Path |
| --- | --- |
| Check for updates manually | `/usr/libexec/epic-games-fedora/epic-games-update --check` |
| Apply an update immediately | `sudo /usr/libexec/epic-games-fedora/epic-games-update` |
| Disable hourly auto-updates | `sudo systemctl disable --now epic-games-fedora-update.timer` |
| Inspect detected Proton builds & games | `epic-games-proton --list` |
| Check Proton hook status (read-only) | `/usr/libexec/epic-games-fedora/epic-games-proton-hook status` |
| Check systemd units | `systemctl status epic-games-fedora-update.timer` · `systemctl --user status epic-games-fedora-proton-hook.path` |
| Proton config & launch log | `${XDG_CONFIG_HOME:-~/.config}/epic-games-fedora/proton.conf` · `${XDG_STATE_HOME:-~/.local/state}/epic-games-fedora/proton.log` |

---

## Uninstall

```sh
sudo dnf remove epic-games-launcher
```

To also remove the DNF repository file:

```sh
sudo rm -f /etc/yum.repos.d/epic-games-fedora.repo
```

Your games and Epic settings in `~/.local/share/com.epicgames.eglv2`, as well as Proton settings/logs in `~/.config/epic-games-fedora/` and `~/.local/state/epic-games-fedora/`, are preserved. After removal, games run on Epic's own Proton.

---

## Building and Releases

### Local build

Requires Fedora (`x86_64`) with `rpm-build`, `rpm` (`/usr/bin/rpmkeys`), `util-linux` (`/usr/bin/flock`), `systemd-rpm-macros`, `squashfs-tools`, `binutils`, `cargo`, `rust`, `gcc`, `gawk`, `grep`, `findutils`, `gnupg2`, `gtk3-devel`, `gtk4-devel`, `libadwaita-devel`, `libayatana-appindicator-gtk3`, `patchelf`, `pkgconf-pkg-config`, `desktop-file-utils`, `git`, `tar`, `xz`, `jq`, and `curl` (plus `rpmlint`, `bsdtar`, `createrepo_c`, `zstd`, `shellcheck`, and `xorg-x11-server-Xvfb` for full verification; `rustfmt` and `clippy` are used in CI).

```sh
packaging/scripts/build-rpm.sh build
```

The build fetches Epic's current stable AppImage, vendors Rust crates (`--locked`), builds the RPM in `build/RPMS/x86_64/`, and runs `%check` (`tests/proton-hook-test.sh`, `tests/launch-test.sh`, `tests/update-test.sh`, `tests/dnf-repo-test.sh`, `cargo test --release --offline --locked`, and `desktop-file-validate`).

Run the remaining verification and lint checks locally:

```sh
packaging/scripts/verify-package.sh build/RPMS/x86_64/epic-games-launcher-*.rpm
tests/dnf-repo-test.sh build/RPMS/x86_64/epic-games-launcher-*.rpm
tests/tray-shim-check.sh
shellcheck -s bash libexec/epic-games-proton-hook libexec/epic-games-update packaging/scripts/*.sh tests/*.sh tray/build.sh
shellcheck -s sh libexec/epic-games-proton-router libexec/epic-games-launch
```

### Automated release pipeline

`.github/workflows/release.yml` runs every 4 hours (plus on `workflow_dispatch` and pushes to `main` touching `packaging/RELEASE`):

1. Resolves Epic's stable version and verifies its redirect URL.
2. Builds, verifies, and tests clean installation on active stable Fedora releases (`N` and `N-1`) via `.github/workflows/package.yml`.
3. Signs every RPM, `SHA256SUMS*`, and `repodata/repomd.xml` inside the protected `release` environment, generates GitHub SLSA attestations, publishes the GitHub Release, and deploys + verifies the signed DNF repository and web portal on [GitHub Pages](https://snaplyze.github.io/epic-games-fedora/).

The packaging revision lives in [`packaging/RELEASE`](packaging/RELEASE); bump it to publish packaging or portal (`site/`) changes without waiting for a new upstream Epic version.

---

## Contributing and tracking

Tasks, hypotheses, and release planning are tracked exclusively in [GitHub Issues](https://github.com/snaplyze/epic-games-fedora/issues); see [CONTRIBUTING.md](CONTRIBUTING.md) for the issue/PR workflow and [AGENTS.md](AGENTS.md) for repository structure, invariants, and checks. Evergreen architecture and build documentation lives in this README, [README.ru.md](README.ru.md), and `AGENTS.md` — local plan or audit files are not used.

---

## License

This project is an unofficial community package maintained by [snaplyze](https://github.com/snaplyze) and is **not** affiliated with or endorsed by Epic Games, Inc.

- Packaging scripts, systemd units, tray shim (`tray/epic-games-tray.c`), static portal (`site/`, excluding the embedded Epic Games logo), and `epic-games-proton` are licensed under the **MIT License** — see [LICENSE](LICENSE).
- `EpicGamesLauncher`, `libEOSSDK-Linux-Shipping.so`, and the official Epic Games logo artwork (used in `site/assets/favicon.svg` and `docs/assets/hero-*.png`) remain proprietary software and trademarks of Epic Games, Inc.
