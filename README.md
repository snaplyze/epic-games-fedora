# Epic Games Launcher for Fedora

[![Package](https://github.com/snaplyze/epic-games-fedora/actions/workflows/package.yml/badge.svg)](https://github.com/snaplyze/epic-games-fedora/actions/workflows/package.yml)
[![Release](https://github.com/snaplyze/epic-games-fedora/actions/workflows/release.yml/badge.svg)](https://github.com/snaplyze/epic-games-fedora/actions/workflows/release.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

An unofficial RPM of the Epic Games Launcher for Fedora, maintained by
[snaplyze](https://github.com/snaplyze). This project is not affiliated with or
endorsed by Epic Games. The Epic Games Launcher and the EOS SDK inside the
package remain proprietary Epic Games software.

![Proton selection window](docs/screenshots/proton-selection.png)

## What you get

- **Epic Games Launcher in your app menu.** It is taken from the official
  AppImage and runs on the system WebKitGTK 4.1, GTK 3 and libsoup 3, natively
  on Wayland.
- **Signed DNF repository & automatic updates.** Install via the project's
  OpenPGP-signed DNF repository so `dnf upgrade` (and GNOME Software / Discover)
  keeps the package current; an hourly timer also checks GitHub Releases and
  installs newer versions automatically.
- **Proton selection.** The "Epic Games: Proton selection" window opens right
  from the Epic tray icon. In it you choose which Proton runs your games: the
  GE-Proton that Epic downloads itself, DW-Proton, Proton-CachyOS, Proton from
  Steam and others. You can set one Proton for all games or a separate one for
  each game.

The Proton selection window and notifications follow the system language:
English, or Russian on a Russian locale.

## Installation

1. Add the signed DNF repository and install the package (works on active stable
   Fedora releases, `x86_64`):

   ```sh
   sudo dnf config-manager addrepo --from-repofile=https://snaplyze.github.io/epic-games-fedora/epic-games-fedora.repo
   sudo dnf install epic-games-launcher
   ```

   On first install, `dnf` fetches the signing key from the repository, shows
   its fingerprint (`D3FE B3F2 2E98 F554 0B24  99BE 8209 0A28 7225 3FA2`), and
   asks you to confirm importing it.

2. Open Epic Games Launcher from the app menu and sign in.

If you prefer installing an RPM file manually from the latest
[release](https://github.com/snaplyze/epic-games-fedora/releases/latest), import
the OpenPGP key first so `dnf` can verify the package signature:

```sh
sudo rpmkeys --import https://github.com/snaplyze/epic-games-fedora/releases/latest/download/RPM-GPG-KEY-epic-games-fedora
sudo dnf install ./epic-games-launcher-*.x86_64.rpm
```

## Choosing Proton

The "Epic Games: Proton selection" window opens in three ways:

- "Choose Proton for games" in the Epic tray menu (the first item);
- right-click the Epic Games Launcher entry in the app menu, then
  "Choose Proton";
- the "Choose Proton" button in a notification. It appears the first time each
  game starts and says which Proton the game is running on. If you have already
  chosen a Proton for that game, there is no notification.

The window has no entry of its own in the app menu, so it is not confused with
the launcher itself.

The tray item appears when Epic is started from the app menu or through a
`com.epicgames.launcher://` link. If Epic is set to start with the system, it
starts directly and the tray item is missing; in that case open the window by
right-clicking the Epic entry (this also reconnects Proton selection if Epic
updated its Proton runtime in place without creating a new runtime directory).

In the window:

- "Default" sets the Proton for all games.
- The "Games" section lets you choose a separate Proton for any installed
  Windows game.
- Newer Proton builds (DW-Proton, Proton-CachyOS, the latest GE-Proton) are
  easiest to install with
  [ProtonPlus](https://flathub.org/apps/com.vysp3r.ProtonPlus) (select Steam as
  the launcher). The chooser scans Steam libraries (native and Flatpak) and
  `compatibilitytools.d` directories; press Refresh in the window after
  installing.

Selection works once Epic has downloaded its own Proton: launching any Windows
game once is enough. If the chosen Proton is removed, the game runs on Epic's
Proton.

How it works: Epic launches games with the `proton` file in its directory
`~/.local/share/com.epicgames.eglv2/compat/runtime/<version>/`. The package
replaces this file with a small stub and keeps the original next to it as
`proton.epic`. The stub reads `${XDG_CONFIG_HOME:-~/.config}/epic-games-fedora/proton.conf` and
runs the chosen Proton. For DW-Proton, GE-Proton and other builds with
protonfixes it also passes the game ID, so the fixes for that particular game
apply. Launch log: `${XDG_STATE_HOME:-~/.local/state}/epic-games-fedora/proton.log`.

The tray item is added by a small `libayatana-appindicator3.so.1` in
`/usr/lib64/epic-games-fedora/tray/`. The Epic app menu entry puts this directory
first in `LD_LIBRARY_PATH`, the launcher loads its tray library from there,
and the library adds the item to the menu and passes everything else to the
real system library. The Epic binary itself is not modified.

## Diagnostics

The Proton chooser can print the state it sees in the terminal:

```sh
epic-games-proton --list
```

Additional diagnostics:

- Hook status without modifying runtimes: `/usr/libexec/epic-games-fedora/epic-games-proton-hook status`
- Proton launch log: `${XDG_STATE_HOME:-~/.local/state}/epic-games-fedora/proton.log`
- Systemd units: `systemctl status epic-games-fedora-update.timer` and `systemctl --user status epic-games-fedora-proton-hook.path`

## Updates

If installed from the DNF repository, updates are delivered through regular
`sudo dnf upgrade` (and desktop software centers) as well as automatically once
an hour via `epic-games-fedora-update.timer`.

Check manually:

```sh
/usr/libexec/epic-games-fedora/epic-games-update --check
```

Install an available update immediately:

```sh
sudo /usr/libexec/epic-games-fedora/epic-games-update
```

Turn off automatic updates:

```sh
sudo systemctl disable --now epic-games-fedora-update.timer
```

The launcher's built-in self-update does not work in an RPM install: Epic
supports it only for .deb and AppImage. New versions come through this
repository.

## Uninstall

```sh
sudo dnf remove epic-games-launcher
```

To also remove the DNF repository definition:

```sh
sudo rm -f /etc/yum.repos.d/epic-games-fedora.repo
```

Your games and Epic settings stay in `~/.local/share/com.epicgames.eglv2`, and
your Proton choice and launch logs stay in
`${XDG_CONFIG_HOME:-~/.config}/epic-games-fedora/` and
`${XDG_STATE_HOME:-~/.local/state}/epic-games-fedora/`. After the package is
removed, games run on Epic's Proton.

## Building

You need Fedora (`x86_64`), `rpm-build`, `systemd-rpm-macros`, `squashfs-tools`,
`binutils`, `cargo`, `rust`, `gcc`, `gawk`, `gnupg2`, `gtk3-devel`, `gtk4-devel`,
`libadwaita-devel`, `libayatana-appindicator-gtk3`, `patchelf`,
`desktop-file-utils`, `git`, `tar`, `xz`, `jq` and `curl` (plus `rpmlint` and
`cpio` for `verify-package.sh`, and `shellcheck` for script linting).

```sh
packaging/scripts/build-rpm.sh build
```

The script downloads the official AppImage of the current stable version and
builds a source archive with vendored crates and the RPM in
`build/RPMS/x86_64/`.

`%check` runs `tests/proton-hook-test.sh`, `tests/launch-test.sh`, `tests/update-test.sh`, `tests/dnf-repo-test.sh`, the `proton-gui` Rust unit tests
(`cargo test --release --offline --locked`) and `desktop-file-validate`. To run
the full package verification and script lint checks locally:

```sh
packaging/scripts/verify-package.sh build/RPMS/x86_64/epic-games-launcher-*.rpm
shellcheck -s bash libexec/epic-games-proton-hook libexec/epic-games-update packaging/scripts/*.sh tests/*.sh tray/build.sh
shellcheck -s sh libexec/epic-games-proton-router libexec/epic-games-launch
```

The tray item is tested by `tests/tray-shim-check.sh` (runs in CI and headless
automatically via `xvfb-run`, or directly on a running desktop).

## Releases

Releases are built by GitHub Actions (`.github/workflows/release.yml`). Every 4
hours (and immediately on pushes to `main` that modify `packaging/RELEASE`, or
when triggered manually via `workflow_dispatch`) it checks the Epic version. If
there is no release yet for the pair "Epic version + packaging revision", it
builds and verifies RPMs for active stable Fedora releases (`N` and `N-1`),
signs each RPM, `SHA256SUMS*`, and DNF `repodata/repomd.xml` with the project
OpenPGP release signing key (installed by the package at
`/etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora`), attaches GitHub Artifact
Attestations, publishes the GitHub Release, and deploys the signed DNF
repository (`epic-games-fedora.repo`, public key, and `repodata/` referencing
GitHub Releases via `xml:base`) to GitHub Pages. Installed copies verify the
OpenPGP signatures (`gpgv` + `rpmkeys`, or `dnf` with `gpgcheck=1` and
`repo_gpgcheck=1`) and pick up updates via `dnf upgrade` or within an hour via
the timer.

The packaging revision is stored in `packaging/RELEASE`. To release changes in
this repository without a new Epic version, increase it.

## License

The code in this repository is licensed under MIT, see [LICENSE](LICENSE).
