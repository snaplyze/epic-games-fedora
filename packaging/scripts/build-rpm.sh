#!/usr/bin/env bash
# Собирает RPM epic-games-launcher. Используется и в CI, и локально.
#
# Использование:
#   build-rpm.sh <каталог сборки> [--epic-version <V> --epic-gitrev <REV>] [--release-seq <SEQ>]
# Если в <каталог>/SOURCES уже есть AppImage и epic-version.env (от
# fetch-appimage.sh), повторно он не скачивается.
# Результат: <каталог>/RPMS/x86_64/epic-games-launcher-*.rpm

set -euo pipefail

topdir_arg=${1:?Использование: build-rpm.sh <каталог сборки> [--epic-version <V> --epic-gitrev <REV>] [--release-seq <SEQ>]}
shift

pinned_version=""
pinned_gitrev=""
release_seq=""
while (($#)); do
  case $1 in
    --epic-version) pinned_version=${2:?--epic-version требует значение}; shift 2 ;;
    --epic-gitrev) pinned_gitrev=${2:?--epic-gitrev требует значение}; shift 2 ;;
    --release-seq) release_seq=${2:?--release-seq требует значение}; shift 2 ;;
    *) echo "build-rpm: неизвестный аргумент: $1" >&2; exit 2 ;;
  esac
done

if [[ -n $pinned_version || -n $pinned_gitrev ]]; then
  if [[ ! $pinned_version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ || ! $pinned_gitrev =~ ^[0-9a-f]{7,40}$ ]]; then
    echo "build-rpm: необходимо передать оба валидных параметра --epic-version и --epic-gitrev" >&2
    exit 2
  fi
fi

topdir=$(realpath -m "$topdir_arg")
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
pkgrel=$(tr -d '\r\n' <"$repo_root/packaging/RELEASE")
[[ $pkgrel =~ ^[1-9][0-9]*$ ]] || { echo "build-rpm: packaging/RELEASE должен быть числом" >&2; exit 1; }

if [[ -z $release_seq ]]; then
  release_seq=$(date -u +%Y%m%d%H%M)
fi
[[ $release_seq =~ ^[0-9]+$ ]] || { echo "build-rpm: некорректный release_seq: $release_seq" >&2; exit 1; }

# Безопасный разбор KEY=VALUE без source (исключает исполнение shell-кода из файла).
read_version_env() {
  local env_file=$1 line key val
  EPIC_VERSION=""
  EPIC_GITREV=""
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ -z $line || $line == \#* ]] && continue
    if [[ $line != *=* ]]; then
      echo "build-rpm: некорректная строка в $env_file: $line" >&2
      return 1
    fi
    key=${line%%=*}
    val=${line#*=}
    case $key in
      EPIC_VERSION)
        [[ $val =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "build-rpm: некорректный EPIC_VERSION: $val" >&2; return 1; }
        EPIC_VERSION=$val
        ;;
      EPIC_GITREV)
        [[ $val =~ ^[0-9a-f]{7,40}$ ]] || { echo "build-rpm: некорректный EPIC_GITREV: $val" >&2; return 1; }
        EPIC_GITREV=$val
        ;;
      *)
        echo "build-rpm: неизвестный ключ в $env_file: $key" >&2
        return 1
        ;;
    esac
  done <"$env_file"
  [[ -n $EPIC_VERSION && -n $EPIC_GITREV ]] || { echo "build-rpm: в $env_file отсутствуют EPIC_VERSION или EPIC_GITREV" >&2; return 1; }
}

mkdir -p "$topdir"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
sources="$topdir/SOURCES"
if [[ ! -f $sources/EpicGamesLauncher-x86_64.AppImage || ! -f $sources/epic-version.env ]]; then
  if [[ -n $pinned_version || -n $pinned_gitrev ]]; then
    "$repo_root/packaging/scripts/fetch-appimage.sh" "$sources" "$pinned_version" "$pinned_gitrev"
  else
    "$repo_root/packaging/scripts/fetch-appimage.sh" "$sources"
  fi
fi

read_version_env "$sources/epic-version.env"
if [[ -n $pinned_version && $EPIC_VERSION != "$pinned_version" ]] || [[ -n $pinned_gitrev && $EPIC_GITREV != "$pinned_gitrev" ]]; then
  echo "build-rpm: кэшированный epic-version.env ($EPIC_VERSION+g$EPIC_GITREV) не совпадает с запрошенным ($pinned_version+g$pinned_gitrev)" >&2
  exit 1
fi

"$repo_root/packaging/scripts/create-source-archive.sh" "$sources" "$pkgrel" "$topdir"

# Готовим временную копию spec с актуальной верхней записью %changelog для текущей
# динамической сборки (не изменяя исторические записи исходного spec).
build_spec="$topdir/SPECS/epic-games-launcher.spec"
changelog_evr="${EPIC_VERSION}-${pkgrel}.${release_seq}.git${EPIC_GITREV}"
changelog_date=$(LC_ALL=C date -u '+%a %b %d %Y')
awk -v entry="* ${changelog_date} snaplyze <github@snaplyze.me> - ${changelog_evr}\n- Automated build for Epic Games Launcher ${EPIC_VERSION}+g${EPIC_GITREV}" '
  { print }
  $0 == "%changelog" && !inserted {
    print entry
    print ""
    inserted = 1
  }
  END { if (!inserted) exit 1 }
' "$repo_root/packaging/rpm/epic-games-launcher.spec" >"$build_spec"

rpmbuild -bb \
  --define "_topdir $topdir" \
  --define "epic_version $EPIC_VERSION" \
  --define "epic_gitrev $EPIC_GITREV" \
  --define "pkgrel $pkgrel" \
  --define "release_seq $release_seq" \
  "$build_spec"
