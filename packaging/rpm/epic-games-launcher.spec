# Неофициальная упаковка Epic Games Launcher для Fedora (epic-games-fedora).
# Собирать через packaging/scripts/build-rpm.sh: он скачивает официальный AppImage
# и передаёт версию Epic и ревизию упаковки.

%{!?epic_version:%{error:epic_version не задан, собирайте через packaging/scripts/build-rpm.sh}}
%{!?epic_gitrev:%{error:epic_gitrev не задан, собирайте через packaging/scripts/build-rpm.sh}}
%{!?pkgrel:%{error:pkgrel не задан, собирайте через packaging/scripts/build-rpm.sh}}

%global appname     epic-games-launcher
%global srcname     epic-games-fedora-%{pkgrel}
%global update_repo snaplyze/epic-games-fedora

# Бинарники Epic уже собраны: без debuginfo и strip, RUNPATH как в оригинале.
# Наш epic-games-proton стрипается при установке (install -s): Fedora RUSTFLAGS задают -Cstrip=none.
%global debug_package   %{nil}
%global _build_id_links none
%global __strip         /bin/true
# Многопоточное zstd-сжатие ускоряет сборку ~320 МиБ бинарников Epic на порядок при близком размере RPM.
%global _binary_payload w12T0.zstdio

# EOS SDK и подменная библиотека трея лежат внутри пакета: не объявляем их общесистемными библиотеками.
%global __provides_exclude_from ^(%{_prefix}/lib/.*\\.so|%{_libdir}/epic-games-fedora/.*)$
%global __requires_exclude      ^libEOSSDK-Linux-Shipping\\.so

Name:           %{appname}
Version:        %{epic_version}
Release:        %{pkgrel}%{?release_seq:.%{release_seq}}.git%{epic_gitrev}%{?dist}
Summary:        Epic Games Launcher with automatic updates and Proton selection (unofficial)
License:        LicenseRef-Proprietary AND MIT
URL:            https://github.com/%{update_repo}
Source0:        EpicGamesLauncher-x86_64.AppImage
Source1:        %{srcname}.tar.xz
ExclusiveArch:  x86_64

BuildRequires:  /usr/bin/flock
BuildRequires:  /usr/bin/gpg
BuildRequires:  /usr/bin/gpgv
BuildRequires:  /usr/bin/rpmkeys
BuildRequires:  binutils
BuildRequires:  cargo
BuildRequires:  desktop-file-utils
BuildRequires:  findutils
BuildRequires:  gawk
BuildRequires:  gcc
BuildRequires:  grep
BuildRequires:  gtk3-devel
BuildRequires:  gtk4-devel
BuildRequires:  libadwaita-devel
BuildRequires:  libayatana-appindicator-gtk3%{?_isa}
BuildRequires:  patchelf
BuildRequires:  pkgconf-pkg-config
BuildRequires:  rust
BuildRequires:  squashfs-tools
BuildRequires:  systemd-rpm-macros

Requires:       xdg-utils
Requires:       hicolor-icon-theme
# подменная библиотека трея подключает настоящую по абсолютному пути
Requires:       libayatana-appindicator-gtk3%{?_isa}
# epic-games-update и скрипты Proton
Requires:       /usr/bin/dnf
Requires:       /usr/bin/flock
Requires:       /usr/bin/gpgv
Requires:       /usr/bin/rpmkeys
Requires:       /usr/bin/setsid
Requires:       coreutils
Requires:       curl
Requires:       gawk
Requires:       grep
# подсказка о выборе Proton при первом запуске игры
Requires:       /usr/bin/notify-send
%{?systemd_ordering}

%description
Epic Games Launcher %{version}+g%{epic_gitrev} from the official x86_64 AppImage,
installed system-wide and running on the system WebKitGTK 4.1, GTK 3 and
libsoup 3.

The package adds:
- an hourly update check that installs newer packages from GitHub Releases;
- "Epic Games: Proton selection", a window to choose which Proton (GE from Epic,
  DW-Proton, Proton-CachyOS, Steam Proton and others) runs each game.

This package is not affiliated with or endorsed by Epic Games.

%prep
%setup -q -c -T -a 1
# Смещение squashfs = конец ELF-рантайма AppImage (e_shoff + e_shentsize * e_shnum).
offset=$(LC_ALL=C readelf -h %{SOURCE0} | awk '
  /Start of section headers/  {s = $5}
  /Size of section headers/   {z = $5}
  /Number of section headers/ {n = $5}
  END {print s + z * n}')
if ! [[ $offset =~ ^[1-9][0-9]*$ ]]; then
  echo "Некорректное смещение squashfs в AppImage: $offset" >&2
  exit 1
fi
unsquashfs -q -no-xattrs -o "$offset" -d appdir %{SOURCE0} \
  usr/bin/EpicGamesLauncher \
  usr/lib/libEOSSDK-Linux-Shipping.so \
  usr/lib/%{appname} \
  usr/share/icons
if [[ -n $(find appdir \( -type l -o \( ! -type f ! -type d \) -o -perm /6000 -o -perm -0002 \) -print -quit) ]]; then
  echo "В распакованном AppImage обнаружены симлинки, спецфайлы или небезопасные права" >&2
  exit 1
fi
# В EGLv2 >= 0.132.0 User-Agent `EpicGamesLauncher/<ver>` собирается в рантайме,
# а в .rodata бинарника лежит строка `<ver>+g<gitrev>`.
if ! LC_ALL=C grep -aqF -- "%{epic_version}+g%{epic_gitrev}" appdir/usr/bin/EpicGamesLauncher; then
  echo "Версия в AppImage не совпадает с %{epic_version}+g%{epic_gitrev}" >&2
  exit 1
fi

# Нормализация Fedora RUSTFLAGS: debug_package отключён, бинарник стрипается, поэтому
# убираем отбрасываемый -Cdebuginfo=2 и принудительный -Ccodegen-units=1 с границами токенов.
%define adjust_rustflags \
RUSTFLAGS=" ${RUSTFLAGS} "; \
RUSTFLAGS="${RUSTFLAGS// -Cdebuginfo=2 / -Cdebuginfo=0 }"; \
RUSTFLAGS="${RUSTFLAGS// -Ccodegen-units=1 / }"; \
RUSTFLAGS="${RUSTFLAGS# }"; \
RUSTFLAGS="${RUSTFLAGS% }"; \
export RUSTFLAGS

%build
cd %{srcname}
%set_build_flags
%adjust_rustflags
tray/build.sh tray-build
cd proton-gui
cargo build --release --offline --locked

%install
# EOS SDK собран Epic с ${ORIGIN}-путями Unreal Engine; check-rpaths считает их
# невалидными (0x0002) и неправильно упорядоченными (0x0008). Файл не меняем.
export QA_RPATHS=$(( 0x0002 | 0x0008 ))

cd appdir
install -Dpm0755 usr/bin/EpicGamesLauncher %{buildroot}%{_bindir}/EpicGamesLauncher
# RUNPATH бинарника: $ORIGIN/../lib, то есть /usr/lib.
install -Dpm0755 usr/lib/libEOSSDK-Linux-Shipping.so \
  %{buildroot}%{_prefix}/lib/libEOSSDK-Linux-Shipping.so
# Tauri ищет ресурсы в <каталог бинарника>/../lib/<имя пакета>.
install -dm0755 %{buildroot}%{_prefix}/lib/%{appname}
cp -R --no-dereference usr/lib/%{appname}/. %{buildroot}%{_prefix}/lib/%{appname}/
find %{buildroot}%{_prefix}/lib/%{appname} -type d -exec chmod 0755 {} +
find %{buildroot}%{_prefix}/lib/%{appname} -type f -exec chmod 0644 {} +
chmod 0755 %{buildroot}%{_prefix}/lib/%{appname}/libEOSSDK-Linux-Shipping.so
for icon in usr/share/icons/hicolor/*/apps/EpicGamesLauncher.png; do
  install -Dpm0644 "$icon" "%{buildroot}%{_datadir}/${icon#usr/share/}"
done

cd ../%{srcname}
for script in epic-games-launch epic-games-proton-hook epic-games-proton-router; do
  install -Dpm0755 libexec/$script %{buildroot}%{_libexecdir}/epic-games-fedora/$script
done
sed 's|@UPDATE_REPO@|%{update_repo}|g' libexec/epic-games-update >epic-games-update
install -Dpm0755 epic-games-update %{buildroot}%{_libexecdir}/epic-games-fedora/epic-games-update
install -Dpsm0755 proton-gui/target/release/epic-games-proton %{buildroot}%{_bindir}/epic-games-proton
install -Dpsm0755 tray-build/libayatana-appindicator3.so.1 \
  %{buildroot}%{_libdir}/epic-games-fedora/tray/libayatana-appindicator3.so.1

for unit in epic-games-fedora-update.service epic-games-fedora-update.timer; do
  sed 's|@UPDATE_REPO@|%{update_repo}|g' data/systemd/system/$unit >$unit
  install -Dpm0644 $unit %{buildroot}%{_unitdir}/$unit
done
for unit in epic-games-fedora-proton-hook.path epic-games-fedora-proton-hook.service; do
  install -Dpm0644 data/systemd/user/$unit %{buildroot}%{_userunitdir}/$unit
done
install -Dpm0644 data/systemd/system-preset/80-epic-games-fedora.preset \
  %{buildroot}%{_presetdir}/80-epic-games-fedora.preset
install -Dpm0644 data/systemd/user-preset/80-epic-games-fedora.preset \
  %{buildroot}%{_userpresetdir}/80-epic-games-fedora.preset

desktop-file-install --dir=%{buildroot}%{_datadir}/applications \
  data/applications/%{appname}.desktop \
  data/applications/io.github.snaplyze.EpicGamesProton.desktop

install -Dpm0644 packaging/rpm/RPM-GPG-KEY-epic-games-fedora \
  %{buildroot}%{_sysconfdir}/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora
install -dm0755 %{buildroot}%{_sharedstatedir}/epic-games-fedora

%check
cd %{srcname}
%set_build_flags
%adjust_rustflags
tests/proton-hook-test.sh
tests/launch-test.sh
tests/update-test.sh
tests/dnf-repo-test.sh
(cd proton-gui && cargo test --release --offline --locked)
desktop-file-validate %{buildroot}%{_datadir}/applications/*.desktop

%post
%systemd_post epic-games-fedora-update.timer
%systemd_user_post epic-games-fedora-proton-hook.path
# Presets применяются один раз, в том числе при обновлении с пакета без этих юнитов.
# Если владелец потом выключит таймер, повторно он не включится.
if [ ! -e %{_sharedstatedir}/epic-games-fedora/presets-applied ] && command -v systemctl >/dev/null 2>&1; then
  presets_ok=1
  if [ "$1" -ge 2 ]; then
    systemctl --no-reload preset epic-games-fedora-update.timer >/dev/null 2>&1 || presets_ok=0
    systemctl --no-reload --global preset epic-games-fedora-proton-hook.path >/dev/null 2>&1 || presets_ok=0
  fi
  if [ "$presets_ok" -eq 1 ]; then
    (umask 022; : >%{_sharedstatedir}/epic-games-fedora/presets-applied) 2>/dev/null || :
  fi
  if [ -d /run/systemd/system ] && systemctl is-enabled -q epic-games-fedora-update.timer >/dev/null 2>&1; then
    systemctl start epic-games-fedora-update.timer >/dev/null 2>&1 || :
  fi
fi

%preun
%systemd_preun epic-games-fedora-update.timer epic-games-fedora-update.service
%systemd_user_preun epic-games-fedora-proton-hook.path epic-games-fedora-proton-hook.service

%postun
# Без перезапуска: обновление ставит сама epic-games-fedora-update.service.
%systemd_postun epic-games-fedora-update.timer epic-games-fedora-update.service
%systemd_user_postun epic-games-fedora-proton-hook.path epic-games-fedora-proton-hook.service

%files
%license %{srcname}/LICENSE
%doc %{srcname}/README.md
%{_bindir}/EpicGamesLauncher
%{_bindir}/epic-games-proton
%{_prefix}/lib/libEOSSDK-Linux-Shipping.so
%{_prefix}/lib/%{appname}/
%{_libexecdir}/epic-games-fedora/
%{_libdir}/epic-games-fedora/
%{_unitdir}/epic-games-fedora-update.service
%{_unitdir}/epic-games-fedora-update.timer
%{_userunitdir}/epic-games-fedora-proton-hook.path
%{_userunitdir}/epic-games-fedora-proton-hook.service
%{_presetdir}/80-epic-games-fedora.preset
%{_userpresetdir}/80-epic-games-fedora.preset
%{_datadir}/applications/%{appname}.desktop
%{_datadir}/applications/io.github.snaplyze.EpicGamesProton.desktop
%{_datadir}/icons/hicolor/*/apps/EpicGamesLauncher.png
%{_sysconfdir}/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora
%dir %{_sharedstatedir}/epic-games-fedora
%ghost %attr(0644,root,root) %{_sharedstatedir}/epic-games-fedora/presets-applied

%changelog
* Fri Dec 04 2026 snaplyze <github@snaplyze.me> - 0.128.0-2
- Rebuild the package with the project license text
