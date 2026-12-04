# Общие помощники для shell-тестов epic-games-fedora.
# shellcheck shell=bash

failures=0

check() {
  local name=$1 expected=$2 actual=$3
  if [[ $expected == "$actual" ]]; then
    printf 'ok   %s\n' "$name"
  else
    printf 'FAIL %s\n     ожидалось: %s\n     получено:  %s\n' "$name" "$expected" "$actual"
    failures=$((failures + 1))
  fi
}

finish_checks() {
  if ((failures)); then
    echo "Провалено проверок: $failures" >&2
    exit 1
  fi
  echo "Все проверки пройдены."
}
