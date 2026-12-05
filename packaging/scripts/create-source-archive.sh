#!/usr/bin/env bash
# Собирает архив исходников epic-games-fedora с vendored crates для офлайн-сборки RPM.
#
# Использование: create-source-archive.sh <каталог> <ревизия упаковки> [<каталог исключения>]
# Результат: <каталог>/epic-games-fedora-<ревизия>.tar.xz
# В архив идут отслеживаемые и новые неигнорируемые файлы рабочего дерева,
# поэтому локальная сборка не требует коммита.

set -euo pipefail
umask 022

out_dir=${1:?Использование: create-source-archive.sh <каталог> <ревизия> [<каталог исключения>]}
pkgrel=${2:?Использование: create-source-archive.sh <каталог> <ревизия> [<каталог исключения>]}
exclude_dir=${3:-$out_dir}
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
repo_real=$(realpath "$repo_root")
out_real=$(realpath -m "$out_dir")
exclude_real=$(realpath -m "$exclude_dir")

rel_prefix() {
  local target=$1
  if [[ $target == "$repo_real/"* ]]; then
    printf '%s\n' "${target#"$repo_real"/}"
  fi
}

exclude_rel_1=$(rel_prefix "$out_real")
exclude_rel_2=$(rel_prefix "$exclude_real")

name="epic-games-fedora-$pkgrel"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

mkdir -p "$stage/$name" "$out_dir"
(
  cd "$repo_root"
  git ls-files -z --cached --others --exclude-standard |
    while IFS= read -r -d '' path; do
      if [[ -n $exclude_rel_1 && ( $path == "$exclude_rel_1" || $path == "$exclude_rel_1/"* ) ]]; then
        continue
      fi
      if [[ -n $exclude_rel_2 && ( $path == "$exclude_rel_2" || $path == "$exclude_rel_2/"* ) ]]; then
        continue
      fi
      if [[ -e $path || -L $path ]]; then
        printf '%s\0' "$path"
      fi
    done |
    tar --null --files-from=- --create --file=-
) | tar --extract --file=- --directory="$stage/$name"

(
  cd "$stage/$name/proton-gui"
  mkdir -p .cargo
  cargo vendor --locked --versioned-dirs vendor >.cargo/config.toml
)

XZ_OPT="${XZ_OPT:--T0}" tar --create --xz --file="$out_dir/$name.tar.xz" \
  --mode='u+rwX,go+rX,go-w' \
  --sort=name --owner=0 --group=0 --numeric-owner --mtime='@0' \
  --directory="$stage" "$name"
echo "Архив исходников: $out_dir/$name.tar.xz"
