#!/usr/bin/env bash
# Проверяет собранный RPM: состав файлов, зависимости, подстановки и rpmlint --strict.
# Использование: verify-package.sh <файл.rpm>

set -euo pipefail

rpm_file=$(realpath "${1:?Использование: verify-package.sh <файл.rpm>}")
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
failures=0

fail() {
  echo "verify-package: $*" >&2
  failures=$((failures + 1))
}

files=$(rpm -qlp "$rpm_file")
for path in \
  /usr/bin/EpicGamesLauncher \
  /usr/bin/epic-games-proton \
  /usr/lib/libEOSSDK-Linux-Shipping.so \
  /usr/lib/epic-games-launcher/libEOSSDK-Linux-Shipping.so \
  /usr/lib/epic-games-launcher/resources/ThirdPartyNotices.txt \
  /usr/libexec/epic-games-fedora/epic-games-launch \
  /usr/libexec/epic-games-fedora/epic-games-proton-hook \
  /usr/libexec/epic-games-fedora/epic-games-proton-router \
  /usr/libexec/epic-games-fedora/epic-games-update \
  /usr/lib/systemd/system/epic-games-fedora-update.service \
  /usr/lib/systemd/system/epic-games-fedora-update.timer \
  /usr/lib/systemd/user/epic-games-fedora-proton-hook.path \
  /usr/lib/systemd/user/epic-games-fedora-proton-hook.service \
  /usr/lib/systemd/system-preset/80-epic-games-fedora.preset \
  /usr/lib/systemd/user-preset/80-epic-games-fedora.preset \
  /usr/share/applications/epic-games-launcher.desktop \
  /usr/share/applications/io.github.snaplyze.EpicGamesProton.desktop \
  /usr/share/icons/hicolor/128x128/apps/EpicGamesLauncher.png \
  /etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora; do
  grep -qxF "$path" <<<"$files" || fail "нет файла $path"
done
grep -q '^/usr/lib64/' <<<"$files" && fail "пакет ставит свои библиотеки в /usr/lib64"

requires=$(rpm -qp --requires "$rpm_file")
grep -q '^libEOSSDK' <<<"$requires" && fail "пакет требует libEOSSDK извне"
grep -q 'appindicator' <<<"$requires" && fail "пакет требует appindicator: EGLv2 рисует трей сам"
for dep in \
  'libwebkit2gtk-4.1.so.0()(64bit)' \
  'libadwaita-1.so.0()(64bit)' \
  '/usr/bin/dnf' \
  '/usr/bin/flock' \
  '/usr/bin/gpgv' \
  '/usr/bin/rpmkeys' \
  '/usr/bin/setsid' \
  '/usr/bin/notify-send' \
  curl; do
  grep -qxF "$dep" <<<"$requires" || fail "нет зависимости $dep"
done

provides=$(rpm -qp --provides "$rpm_file")
grep -q '^libEOSSDK' <<<"$provides" && fail "пакет объявляет libEOSSDK как общую библиотеку"

# Адрес релизов подставлен во всех 3 файлах с @UPDATE_REPO@.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Потоковое извлечение через bsdtar: без временного payload.cpio (~326 МиБ) и в ~4× быстрее rpm2cpio.
bsdtar -xf "$rpm_file" -C "$work" \
  ./usr/libexec/epic-games-fedora/epic-games-update \
  ./usr/lib/systemd/system/epic-games-fedora-update.service \
  ./usr/lib/systemd/system/epic-games-fedora-update.timer \
  ./etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora

if [[ ! -f $work/etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora ]] ||
  ! cmp -s "$work/etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora" "$repo_root/packaging/rpm/RPM-GPG-KEY-epic-games-fedora"; then
  fail "публичный GPG-ключ в RPM не совпадает с packaging/rpm/RPM-GPG-KEY-epic-games-fedora"
fi

for text_file in \
  "$work/usr/libexec/epic-games-fedora/epic-games-update" \
  "$work/usr/lib/systemd/system/epic-games-fedora-update.service" \
  "$work/usr/lib/systemd/system/epic-games-fedora-update.timer"; do
  [[ -f $text_file ]] || { fail "не извлечён $text_file"; continue; }
  grep -qF '@UPDATE_REPO@' "$text_file" && fail "не подставлен @UPDATE_REPO@ в $(basename "$text_file")"
done

rpmlint --strict -r "$repo_root/packaging/rpm/epic-games-launcher.rpmlintrc" "$rpm_file" || fail "rpmlint --strict нашёл замечания"

if ((failures)); then
  echo "verify-package: ошибок: $failures" >&2
  exit 1
fi
echo "verify-package: $(basename "$rpm_file") в порядке"
