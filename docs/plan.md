# План проекта `epic-games-fedora`

Трекер: https://github.com/snaplyze/epic-games-fedora/issues; сверено 2026-12-04T22:11:17Z

## Порядок этапов и вех

1. **Аудит 2026-12-05** ([milestone/1](https://github.com/snaplyze/epic-games-fedora/milestone/1)) — единственный активный этап; порядок выполнения: `P1` → `P2` → `P3` с соблюдением зависимостей.

## Аудит 2026-12-05

- **Паспорт:** дата `2026-12-05`; базовый коммит аудита `b3d6e54bb086da58d2e493c66116d4a943fb6ce8`; план упорядочен от `42fd23fb65509ec14543e7956e2b799afb49a435`.
- **Видимость и правило 14:** репозиторий и трекер публичные (`snaplyze/epic-games-fedora`); подробности неустранённых уязвимостей безопасности не публикуются в плане, трекере и PR (переданы владельцу в итоге).
- **Разграничение:** *продукт проверен* в неизменяемом снимке `b3d6e54` (`shellcheck`, `desktop-file-validate`, `tests/proton-hook-test.sh`, `systemd-analyze verify`, замеры `router`/`hook`, воспроизведение CSV/CRLF/`proton.conf`/`rpm.ver`) и по логам CI `Package` `47422096789`; *описание исправлено* в `README.md` (PR `#28`); *учтено* в плане — 25 задач (`AUD-01`..`AUD-25`) и 13 гипотез (`H-01`..`H-13`).
- **Решения владельца (приняты с явного разрешения владельца от 2026-12-05):** для `AUD-04` выбран вариант GitHub Releases + матрица активных стабильных Fedora (`N`, `N-1`) + `SHA256SUMS.fc<VERSION_ID>` (фактический размер RPM `98.55 МБ` у порога 100 МБ git-файлов исключает git/GitHub Pages); для `AUD-23` подтверждены удаление legacy-ветки `epic-dw-proton` и уточнение `LICENSE:23-24`.

### Статус областей аудита

| Область | Статус | Примечание / непройденное и причина |
| --- | --- | --- |
| Архитектура | проверено | Шаги 3, 5 по всем компонентам; живое поведение EGLv2 — `H-03`, `H-13`. |
| Безопасность | проверено | Шаги 3, 5, 7 по коду, CI и GitHub API; приватные находки — владельцу (правило 14); `cargo audit` и ELF AppImage — `H-11`. |
| Данные | проверено | Шаги 3, 5 по всем потокам данных, дефекты воспроизведены в снимке; поведение EGLv2 — `H-01`..`H-05`. |
| Производительность | частично | Замерены `router`, `hook`, `proton-hook-test.sh` и CI `47422096789`. **Не пройдено:** замеры Rust GUI (`protons::discover`, `epic::catalog_titles`, `build_page`, `games_group`) и `bsdtar` vs `rpm2cpio` — на хосте нет `cargo`/`rustc`/`gtk4-devel`/`libadwaita-devel`/`rpmbuild` (`H-06`..`H-09`). |
| Тесты | проверено | Шаг 6 по shell-/Rust-тестам и `verify-package.sh`; `xvfb-run` и `embed-bitcode` — `H-09`, `H-12`. |
| Сборка и доставка | проверено | Шаг 7 по workflows, `spec`, скриптам, GitHub API (0 self-hosted, hosted `ubuntu-24.04`, 40-hex SHA, `persist-credentials: false`, `pull_request`) и логу `47422096789`; `409 Conflict` Re-run — `H-10`. |
| Документация | проверено | Шаг 8 по всем документам; 6 неточностей `README.md` исправлены в PR `#28`, расхождения `AGENTS.md`, `%changelog`, `LICENSE` и комментариев — `AUD-18`, `AUD-21`, `AUD-23`. |

### Сводная очередь (`Аудит 2026-12-05`)

**Первая выполнимая очередь (без блокеров):** P1 — `AUD-04`; P2 — `AUD-19`; P3 — `AUD-22`, `AUD-25`.

| ID | Приор. | Область / категория | Зависимости | Трекер | Статус |
| --- | --- | --- | --- | --- | --- |
| [AUD-01](#aud-01) | P1 | Продукт (hook/router, гонка + форки) | нет | [#4](https://github.com/snaplyze/epic-games-fedora/issues/4) | DONE |
| [AUD-02](#aud-02) | P1 | Продукт (systemd `.path`/`.service`) | `AUD-01` | [#5](https://github.com/snaplyze/epic-games-fedora/issues/5) | DONE |
| [AUD-03](#aud-03) | P1 | Данные (`umu-database.csv` RFC 4180) | нет | [#6](https://github.com/snaplyze/epic-games-fedora/issues/6) | DONE |
| [AUD-04](#aud-04) | P1 | Доставка (мульти-Fedora релизы) | `AUD-06`, `AUD-09` | [#7](https://github.com/snaplyze/epic-games-fedora/issues/7) | OPEN |
| [AUD-05](#aud-05) | P1 | CI (`install-test` в чистом контейнере) | нет | [#8](https://github.com/snaplyze/epic-games-fedora/issues/8) | DONE |
| [AUD-06](#aud-06) | P1 | Тесты + данные (`epic-games-update`) | нет | [#9](https://github.com/snaplyze/epic-games-fedora/issues/9) | DONE |
| [AUD-07](#aud-07) | P1 | Тесты (`proton-hook-test`, `protons.rs`, `lib.sh`) | `AUD-01` | [#10](https://github.com/snaplyze/epic-games-fedora/issues/10) | DONE |
| [AUD-08](#aud-08) | P1 | Тесты (`tray-shim-check` + CI `xvfb-run`) | `AUD-07`, `AUD-11` | [#11](https://github.com/snaplyze/epic-games-fedora/issues/11) | DONE |
| [AUD-09](#aud-09) | P1 | CI (стоимость `Package` и `Build RPM`) | `AUD-05`, `AUD-06`, `AUD-07` | [#12](https://github.com/snaplyze/epic-games-fedora/issues/12) | DONE |
| [AUD-10](#aud-10) | P2 | Данные (`proton.conf` + атомарный `save`) | нет | [#13](https://github.com/snaplyze/epic-games-fedora/issues/13) | DONE |
| [AUD-11](#aud-11) | P2 | Продукт + тесты (`tray`, `LD_LIBRARY_PATH`, `launch`) | нет | [#14](https://github.com/snaplyze/epic-games-fedora/issues/14) | DONE |
| [AUD-12](#aud-12) | P2 | Продукт (`router` `--`, `-f && -x`, `notify-send`) | нет | [#15](https://github.com/snaplyze/epic-games-fedora/issues/15) | DONE |
| [AUD-13](#aud-13) | P2 | Проверки в рантайме (`parse_status`, `--list`, `apply --status`) | `AUD-01` | [#16](https://github.com/snaplyze/epic-games-fedora/issues/16) | DONE |
| [AUD-14](#aud-14) | P2 | Данные (`installations.jsonl`, `catalog-cache.json`) | нет | [#17](https://github.com/snaplyze/epic-games-fedora/issues/17) | DONE |
| [AUD-15](#aud-15) | P2 | Данные (`protons.rs`: VDF, `version`, `X_OK`, симлинки) | `AUD-07` | [#18](https://github.com/snaplyze/epic-games-fedora/issues/18) | DONE |
| [AUD-16](#aud-16) | P2 | Доставка (монотонность `Release` + `release.yml`) | нет | [#19](https://github.com/snaplyze/epic-games-fedora/issues/19) | DONE |
| [AUD-17](#aud-17) | P2 | Сборка (`create-source-archive`, `build-rpm`, `unsquashfs`, `package.yml`) | нет | [#20](https://github.com/snaplyze/epic-games-fedora/issues/20) | DONE |
| [AUD-18](#aud-18) | P2 | Проверки (`verify-package`, `%changelog`, `rpmlint --strict`, `clippy`) | нет | [#21](https://github.com/snaplyze/epic-games-fedora/issues/21) | DONE |
| [AUD-19](#aud-19) | P2 | Упаковка (`spec` скриптлеты + hardening `.service`) | `AUD-02` | [#22](https://github.com/snaplyze/epic-games-fedora/issues/22) | OPEN |
| [AUD-20](#aud-20) | P2 | Тесты (unit-тесты `proton-gui` + вывод `--list` в CI) | `AUD-05`, `AUD-07`, `AUD-13`, `AUD-14`, `AUD-15` | [#23](https://github.com/snaplyze/epic-games-fedora/issues/23) | DONE |
| [AUD-21](#aud-21) | P2 | Документация (актуализация `AGENTS.md`) | `AUD-05` | [#24](https://github.com/snaplyze/epic-games-fedora/issues/24) | DONE |
| [AUD-22](#aud-22) | P3 | Продукт (ротация `proton.log` + форки `router`) | `AUD-01`, `AUD-03`, `AUD-10`, `AUD-11`, `AUD-12` | [#25](https://github.com/snaplyze/epic-games-fedora/issues/25) | OPEN |
| [AUD-23](#aud-23) | P3 | Упаковка и чистка (`Requires`, `--as-needed`, `epic-dw-proton`, `LICENSE`) | `AUD-01`, `AUD-19` | [#26](https://github.com/snaplyze/epic-games-fedora/issues/26) | OPEN |
| [AUD-24](#aud-24) | P3 | Продукт (`proton-gui`: `File::take`, `Toast`, `DesktopAppInfo`) | нет | [#27](https://github.com/snaplyze/epic-games-fedora/issues/27) | DONE |
| [AUD-25](#aud-25) | P3 | Проверки в рантайме (`epic-games-launch` без лишнего форка `bash`) | `AUD-01`, `AUD-02`, `AUD-11` | [#30](https://github.com/snaplyze/epic-games-fedora/issues/30) | OPEN |

---

### Ближайшие задачи — P1 (детально)

#### AUD-01
**Сериализовать и сделать атомарной подмену `proton`/`proton.epic` в `epic-games-proton-hook`, устранить O(N)-форки и бесконечный `exec`-цикл**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#4](https://github.com/snaplyze/epic-games-fedora/issues/4) | **Тип:** дефект / гонка / производительность (продукт) | **Приоритет:** `P1` (гонка на новом runtime перезаписывает `proton.epic` заглушкой → вечный `exec`-цикл + рост `proton.log`, сохраняющийся после удаления пакета; окно `ENOENT` между `mv` и `write_stub`) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `libexec/epic-games-proton-hook`, страховка рекурсии в `libexec/epic-games-proton-router`, `Requires: /usr/bin/flock` в `packaging/rpm/epic-games-launcher.spec`, тесты в `tests/proton-hook-test.sh`; не менять `epic-games-launch` (`AUD-02`/`AUD-25`), `proton-gui` (`AUD-13`) и не удалять `epic-dw-proton` (`AUD-23`).
- **Доказательство (`b3d6e54`):** `libexec/epic-games-proton-hook:17,21-22,28-39,55-60,63-93,95-115,117-129` (фиксированный `$1.epic-games-fedora-tmp`, `apply_dir` без `flock` делает `mv -f "$proton" "$original"` на `:89` до `write_stub` на `:91`, `is_ready` не проверяет `-x`, `--wait` повторяет `apply_dir` по готовым runtime каждые 5 с до 900 с); конкурентные вызовы: `epic-games-fedora-proton-hook.service:6`, `epic-games-launch:6`, `proton-gui/src/epic.rs:156`; `libexec/epic-games-proton-router:103-107` (нет защиты от рекурсии).
- **Влияние:** необратимая порча `proton.epic`, `ENOENT` при старте игры, 100% CPU и заполнение диска при рекурсии, 15-минутное удержание сервиса на брошенном каталоге, линейный рост задержки от числа runtime.
- **Производительность (продукт):**
  - *Путь и нагрузка:* `epic-games-proton-hook apply` (initial и idempotent) при `1 / 5 / 20 / 50` runtime.
  - *Инварианты:* безопасный откат на `proton.epic` при удалении пакета/сбое, формат stdout `status` (`<runtime>\tactive|inactive|incomplete`), `shellcheck -s bash`.
  - *Базовый замер (снимок `b3d6e54`, медиана из 5):* initial `13.00 / 44.04 / 158.00 / 376.20 ms`, idempotent `10.18 / 29.73 / 92.30 / 225.71 ms` (~4.4 ms/runtime).
  - *Целевой предел:* 0 внешних форков на runtime на idempotent-пути `apply` и ≥4× ускорение на `N=50` (принято с разрешения владельца от 2026-12-05).
  - *Замер до/после (`main 4021e01` vs реализация, медиана из 5 на хосте):* idempotent `15.30 / 38.86 / 128.76 / 307.70 ms` → `9.53 / 10.59 / 16.82 / 30.16 ms` (`10.2×` быстрее на `N=50`, 0 форков/runtime); компромисс на однократном initial (атомарное `mktemp+cp+mv` вместо небезопасного `mv`): `20.28 / 62.26 / 221.95 / 541.55 ms` → `21.65 / 78.69 / 280.54 / 724.73 ms`.
  - *Способ сравнения:* тот же бенчмарк в неизменяемом снимке на `1 / 5 / 20 / 50` runtime без конкурирующей нагрузки (медиана и p95 до/после).
  - *Что удаляется:* фиксированный `.epic-games-fedora-tmp`, прямая последовательность `mv "$proton" "$original"` + `write_stub`, per-runtime форки `basename`/`grep`/`cat`/`$(stub_text)` на горячем idempotent-пути, повторный обход готовых runtime в `--wait`.
- **Результат и решение (M; риски: низкие — добавить `/usr/bin/flock` в `spec`, сохранить совместимость тестов):**
  1. `flock` по `${XDG_RUNTIME_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/epic-games-fedora}/proton-hook.lock` (в `--wait` отпускать перед `sleep`).
  2. Отклонять симлинки (`-L`), копировать оригинал через `mktemp "$dir/.proton.epic.XXXXXX"` с проверкой `!has_marker` → `mv -f` в `proton.epic`, затем создавать заглушку через `mktemp` + `chmod 0755` → `mv -f` в `proton`; восстанавливать состояние `version` + `proton.epic` без `proton`; требовать `-f && -x` и `!has_marker proton.epic`.
  3. В `epic-games-proton-router` добавить охранник `EPIC_GAMES_PROTON_ROUTER_ACTIVE=1` (выход с ошибкой и записью в лог при повторном входе).
  4. Предвычислить `expected_stub`, читать `$proton` встроенным bash (`IFS= read -rd ''`), в `--wait` пропускать готовые каталоги (`done_dirs`) и использовать backoff (`0.2s → 0.5s → 1s → 2s → 5s`) с отсечкой зависших неполных каталогов.
- **Приёмка:** 10 параллельных `apply` на свежем runtime завершаются с кодом 0 без порчи `proton.epic`; оборванное состояние без `proton` восстанавливается; при заглушке в `proton.epic` `status` не показывает `active`, роутер завершается за 1 шаг; бенчмарк до/после показывает устранение O(N)-форков на idempotent-пути; `shellcheck -s bash`/`-s sh` чист.
- **Текущая запись:** статус `DONE`; решение: `flock`, атомарные `mktemp+cp+mv`/`write_stub` с уборкой tmp при сигнале, отклонение симлинков, восстановление без `proton`, `EPIC_GAMES_PROTON_ROUTER_ACTIVE=1`, 0 форков/runtime, `--wait` backoff (`0.2..5s`) с контролем размера+mtime (`120s`), `Requires`/`BuildRequires: /usr/bin/flock`; проверка: PASS (`shellcheck`, `tests/proton-hook-test.sh` 43/43, бенчмарк `10.2×` на `N=50`).

#### AUD-02
**Активировать `epic-games-fedora-proton-hook.path` в текущей пользовательской сессии после установки и останавливать `.service` при удалении**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#5](https://github.com/snaplyze/epic-games-fedora/issues/5) | **Тип:** дефект жизненного цикла (архитектура, данные, упаковка) | **Приоритет:** `P1` (ломает сценарий первой сессии после `dnf install`: user `.path` не стартует до перелогина, а при `dnf remove` активный `apply --wait` висит до 900 с) | **Уверенность:** высокая | **Зависимости:** `AUD-01`
- **Границы:** `libexec/epic-games-launch`, user-скриптлеты `%preun`/`%postun` в `packaging/rpm/epic-games-launcher.spec`, при необходимости примечание в `README.md`; системные скриптлеты и hardening `.service` — в `AUD-19`, оптимизация форка `launch` — в `AUD-25`.
- **Доказательство (`b3d6e54`):** `packaging/rpm/epic-games-launcher.spec:150-160` (`systemctl --global preset` не запускает `.path` в активной сессии), `:164,169` (`%systemd_user_preun`/`%systemd_user_postun` без `.service`); `libexec/epic-games-launch:1-12`; `data/systemd/user/epic-games-fedora-proton-hook.path:5` (нерекурсивный `PathChanged=`).
- **Влияние:** в первой сессии после установки выбор Proton не подключается после скачивания runtime; при автозапуске Epic + in-place обновлении runtime заглушка не восстанавливается; при удалении пакета фоновый `apply --wait` не останавливается.
- **Результат и решение (S; риски: низкие — уважать ручной `systemctl --user disable`, сохранить POSIX `sh` и без-systemd окружения):** в `epic-games-launch` при наличии `systemctl` и `is-enabled -q epic-games-fedora-proton-hook.path` мягко запускать `.path` (`|| true`); добавить `epic-games-fedora-proton-hook.service` в `%systemd_user_preun`/`%systemd_user_postun`; для автозапуска и in-place обновлений либо добавить лёгкий периодический запуск, либо явно задокументировать ограничение в `README.md`.
- **Приёмка:** в живой сессии после `dnf install` запуск `epic-games-launch` переводит `.path` в `active (waiting)` и не включает его после `systemctl --user disable`; при `dnf remove` активный `.service` останавливается; `shellcheck -s sh` чист.
- **Текущая запись:** статус `DONE`; решение: мягкий `systemctl --user start epic-games-fedora-proton-hook.path` при `is-enabled -q` в `epic-games-launch`, `.service` добавлен в `%systemd_user_preun`/`%postun`, уточнение про автозапуск/in-place в `README.md`; проверка: PASS (`shellcheck -s sh`, 9/9 кейсов в `tests/launch-test.sh`).

#### AUD-03
**Исправить разбор `umu-database.csv` (RFC 4180 CSV с запятыми в кавычках и CRLF) в `epic-games-proton-router`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#6](https://github.com/snaplyze/epic-games-fedora/issues/6) | **Тип:** дефект парсинга внешних данных | **Приоритет:** `P1` (100% отказ `protonfixes` для всех EGS-игр с запятой в названии: тихий фоллбэк на `umu-default`) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** блок поиска `UMU_ID` в `libexec/epic-games-proton-router:109-117` и тесты `tests/proton-hook-test.sh`; парсер `proton.conf` — в `AUD-10`, прочая гигиена роутера — в `AUD-12`, форки роутера — в `AUD-22`.
- **Доказательство (`b3d6e54`):** `libexec/epic-games-proton-router:111-117` (`awk -F, -v app="$app_name" '$2 == "egs" && $3 == app { print $4; exit }'`); воспроизведение в снимке на `"Alan Wake, Remastered",egs,app_comma,umu-999999,,,` → `UMU_ID=umu-default|STORE=egs`; `-v` интерпретирует `\`, CRLF оставляет `\r` в `$4`.
- **Влияние:** игры с запятой/кавычками в названии (или CRLF в базе) в DW-Proton, GE-Proton, Proton-CachyOS теряют игровые `protonfixes`.
- **Результат и решение (S; риски: низкие — сохранить `shellcheck -s sh` и совместимость с `gawk`):** заменить `awk -F,` на разбор первых 4 полей RFC 4180 CSV (кавычки `""`, `sub(/\r$/, "")`, передача `app_name` через `ENVIRON`, префильтр `index($0, app)` до разбора полей); при нечитаемом `umu-database.csv` писать предупреждение в `proton.log`.
- **Приёмка:** тесты в `tests/proton-hook-test.sh` покрывают запятую в кавычках, `""`, поля в кавычках `"egs"`/`"<app>"`, 4-колоночный CRLF без `\r`, фоллбэк `umu-default` и сохранение заданного `UMU_ID`; `shellcheck -s sh` чист.
- **Текущая запись:** статус `DONE`; решение: RFC 4180 CSV-парсер первых 4 полей в `epic-games-proton-router` (`ENVIRON`, `""`, CRLF, префильтр, `[ -f && -r ]`) + лог при нечитаемом файле; проверка: PASS (`shellcheck -s sh`, 7 CSV-кейсов в `tests/proton-hook-test.sh`).

#### AUD-04
**Поддержать несколько активных стабильных версий Fedora в релизах и проверять совпадение версии Fedora в `epic-games-update`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#7](https://github.com/snaplyze/epic-games-fedora/issues/7) | **Тип:** архитектурный дефект доставки / ABI | **Приоритет:** `P1` (при выходе Fedora `N+1` автообновление пытается поставить `.fc<N+1>` пользователям поддерживаемой Fedora `N`, так как `fc45 > fc44`) | **Уверенность:** высокая | **Зависимости:** `AUD-06`, `AUD-09`
- **Границы:** матрица Fedora в `.github/workflows/package.yml` и `.github/workflows/release.yml`, выбор `SHA256SUMS.fc<VERSION_ID>` в `libexec/epic-games-update` и `tests/update-test.sh`; формат `Release` и гонки черновиков — в `AUD-16`, оптимизация `Build RPM` — в `AUD-09`.
- **Доказательство (`b3d6e54`):** `.github/workflows/package.yml:62-77,100-101` (`max | tostring`, один контейнер); `.github/workflows/release.yml:67-68,122,174-180` (один RPM и однострочный `SHA256SUMS`); `libexec/epic-games-update:16,40-42,66-85,101` (`#rpm_lines != 1`, нет проверки `fc<VERSION_ID>`); проверка на хосте: `rpm.ver('0.128.0-2.git2056f81.fc45') > rpm.ver('0.128.0-2.git2056f81.fc44') == 1`; размер опубликованного RPM `v0.128.0-2.git2056f81.fc45`: `98 554 924 Б` (~94 МиБ).
- **Влияние:** при смене стабильной Fedora автообновления у пользователей Fedora `N` пытаются ставить пакет под ABI Fedora `N+1`, а без новой версии Epic релиз под новую Fedora не выходит, пока не изменится тег; публикация нескольких RPM в общий `SHA256SUMS` сломала бы старые клиенты.
- **Результат и принятое решение (L; одобрено владельцем 2026-12-05; риски: нужен переходный релиз для старых клиентов, матрица ×2 по времени CI компенсируется `AUD-09`):** остаться на **GitHub Releases** (2 GiB/ассет, без внешней инфраструктуры и без порога 100 МБ git/GitHub Pages) через двухэтапную миграцию: (1) научить `epic-games-update` определять `fc$(rpm --eval '%{fedora}')`, читать `SHA256SUMS.fc<N>` (строго проверяя `.fc<N>.x86_64.rpm` и отказываясь ставить чужую Fedora) с fallback на `SHA256SUMS`; (2) перевести `package.yml`/`release.yml` на матрицу активных стабильных релизов Fedora (`N` и `N-1` из `releases.json`), публикуя per-Fedora RPM + `SHA256SUMS.fc<N>` и сохраняя однострочный `SHA256SUMS` для совместимости на переходный период.
- **Приёмка:** CI собирает и проверяет RPM для Fedora `N` и `N-1`; `epic-games-update` на `N-1` выбирает строго `.fc<N-1>.x86_64.rpm` и отклоняет `.fc<N>`; тесты `tests/update-test.sh` покрывают обе ветки и fallback.
- **Текущая запись:** статус `OPEN`; исполнитель: нет; решение: выбран вариант GitHub Releases + `SHA256SUMS.fc<N>` (одобрено владельцем); проверка: не запускалась; след. шаг: после `AUD-06` и `AUD-09`; неудачные попытки: нет.

#### AUD-05
**Вынести шаг CI «Install on clean Fedora» в отдельный чистый контейнер без сборочных пакетов**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#8](https://github.com/snaplyze/epic-games-fedora/issues/8) | **Тип:** дефект верификации CI | **Приоритет:** `P1` (проверка установки и `ldd` идёт в грязном сборочном контейнере с 23 `BuildRequires`/`-devel` пакетами, скрывая пропущенные `Requires:`) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `.github/workflows/package.yml` (выделение job `install-test`); не менять `spec`, оптимизацию `Build RPM` (`AUD-09`) и `AGENTS.md` (`AUD-21`).
- **Доказательство (`b3d6e54`):** `.github/workflows/package.yml:95-133,165-176` (`Install Fedora build tools` и `Install on clean Fedora` в одном контейнере job `rpm`); `README.md:177` (`:146` в `b3d6e54`) и `AGENTS.md:12` декларируют установку в чистой Fedora.
- **Влияние:** пропуск runtime-зависимости (`libayatana-appindicator-gtk3`, `curl`, `gawk`, `grep`) пройдёт зелёный CI и сломает установку у пользователей.
- **Результат и решение (S; риски: +1–2 мин CI до `AUD-09`):** вынести установку в отдельный job `install-test` (`needs: [fedora-release, rpm]`, `container: ${{ needs.fedora-release.outputs.image }}`), скачивающий RPM через `actions/download-artifact` и выполняющий `dnf install -y`, `rpm -V`, `ldd` по всем 4 ELF (`EpicGamesLauncher`, `epic-games-proton`, `libEOSSDK-Linux-Shipping.so`, `libayatana-appindicator3.so.1`), `systemd-analyze verify`, `/usr/bin/epic-games-proton --list` и `dnf remove -y epic-games-launcher`.
- **Приёмка:** `install-test` запускается на чистом образе Fedora без `Install Fedora build tools`; все 4 ELF без `not found`, `rpm -V`, `systemd-analyze verify` и `dnf remove` проходят успешно.
- **Текущая запись:** статус `DONE`; решение: выделен чистый job `install-test` в `package.yml` (`actions/download-artifact`, `dnf install`, `rpm -V`, `ldd` по 4 ELF, `systemd-analyze verify` с `XDG_RUNTIME_DIR`, проверка строк `--list`, `dnf remove`); проверка: YAML + `podman` `systemd-analyze verify`, подтверждается в CI PR.

#### AUD-06
**Добавить автономный набор тестов `tests/update-test.sh` для `libexec/epic-games-update` и исправить обработку дублей `rpm -q` и CRLF в `SHA256SUMS`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#9](https://github.com/snaplyze/epic-games-fedora/issues/9) | **Тип:** пробел покрытия / дефект обработки данных (тесты, данные) | **Приоритет:** `P1` (критичный скрипт доставки обновлений имеет 0 тестов; дубль записи `rpm -q` без `\n` и CRLF в `SHA256SUMS` ломают обновление) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `tests/update-test.sh`, точечные фиксы `rpm -q --qf '...\n'` и `\r`/hex-регистра в `libexec/epic-games-update`, подключение теста в `spec:%check` и `package.yml` (`shellcheck`); мульти-Fedora — в `AUD-04`, hardening сервиса — в `AUD-19`.
- **Доказательство (`b3d6e54`):** `libexec/epic-games-update:1-102` (0 тестов в `tests/`, `spec:%check:144-148`, `package.yml`); `:44` (`rpm -q --qf '%{VERSION}-%{RELEASE}'` без `\n` склеивает дубли в rpmdb); `:66-76` (`awk` на `SHA256SUMS` с CRLF даёт 0 совпадений).
- **Влияние:** регрессия в `epic-games-update` доходит до релиза незамеченной и блокирует удалённые исправления.
- **Результат и решение (M; риски: минимальные — офлайн, без `root`):** исправить `rpm -q --qf '%{VERSION}-%{RELEASE}\n'` (требовать ровно 1 строку) и зачистку `\r` / `[0-9a-fA-F]{64}` в `SHA256SUMS`; создать `tests/update-test.sh` с заглушками `curl`/`dnf`/`rpm` (делегируя `rpm --eval` настоящему `rpm`), покрыв `--check`, неверный флаг, `@UPDATE_REPO@`, HTTP `200`/`404`/5xx, 0/2 строк, невалидный хеш и пути со `/` в `SHA256SUMS`, CRLF, дубль `rpm -q`, EVR `<`/`==`/`>`, ошибки `sha256sum`/`checksig`/`%{NAME}` и контроль отсутствия лишнего вызова `dnf`.
- **Приёмка:** `tests/update-test.sh` проходит локально и в `%check` без сети и `root`, проходит `shellcheck -s bash`, покрывает все перечисленные ветки.
- **Текущая запись:** статус `DONE`; решение: `LC_ALL=C`, проверка 1 строки `rpm -q --qf '...\n'`, строгий `evr_compare` через `os.getenv`, проверка полных метаданных RPM (`NAME`/`ARCH`/`EPOCHNUM`/`VERSION-RELEASE`), очистка `\r` и `[0-9a-fA-F]{64}` в `SHA256SUMS`; добавлен `tests/update-test.sh` (43 проверки) в `%check`; проверка: PASS (`tests/update-test.sh` 43/43, `shellcheck -s bash`).

#### AUD-07
**Исправить ложноположительный тест, гонки и 94.4% простоя `sleep` в `tests/proton-hook-test.sh`, изолировать тесты `proton-gui/src/protons.rs` от хоста и вынести общий `check()`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#10](https://github.com/snaplyze/epic-games-fedora/issues/10) | **Тип:** хрупкость и производительность тестов (тесты) | **Приоритет:** `P1` (тест отката при удалении роутера проходит ложноположительно, unit-тесты `protons.rs` падают на хосте с системным Proton, `proton-hook-test.sh` простаивает 7.17 с из 7.59 с в `sleep`) | **Уверенность:** высокая | **Зависимости:** `AUD-01`
- **Границы:** `tests/proton-hook-test.sh`, `tests/lib.sh`, перевод `check()` на `tests/lib.sh` в `tests/tray-shim-check.sh`, тестовый модуль и `discover_in` в `proton-gui/src/protons.rs`; не менять продуктовый парсер VDF (`AUD-15`), прочие проверки трея (`AUD-08`) и CI (`AUD-09`).
- **Доказательство (`b3d6e54`):** `tests/proton-hook-test.sh:113-120` (`rm -f "$conf"` до `sed -i "s|^router='.*'$|..."` маскирует отсутствие замены); `:133-135,157,168` (`sleep 2` + `wait_step_seconds=5` + 2× `sleep 1`); `:25,139-146,162` (гонка чтения `notify.log` и незачищенные процессы `setsid`); `proton-gui/src/protons.rs:94-95,129-135,157-159,184-185,200` (неизолированные `/usr/share/steam/compatibilitytools.d` и ручной `remove_dir_all`); дубль `check()` в `tests/proton-hook-test.sh:40-50` и `tests/tray-shim-check.sh:72-80`.
- **Влияние:** скрытые регрессии отката, невоспроизводимый локальный `cargo test`, флаки под нагрузкой и замедление итераций/`%check`.
- **Производительность (тесты):**
  - *Путь и нагрузка:* полный прогон `tests/proton-hook-test.sh` (все кейсы хука, роутера, `--wait` и подсказок).
  - *Инварианты:* сохранение всех граничных проверок (включая реальный `setsid` минимум в 1 позитивном кейсе и реальное ожидание `--wait`), отсутствие осиротевших процессов.
  - *Базовый замер (снимок `b3d6e54`):* `real 7.593s`, `user 0.138s`, `sys 0.286s` (94.4% простоя).
  - *Целевой предел:* ≤ `2.0s` на полный прогон `tests/proton-hook-test.sh` (≥3.5× ускорение) и 0 простоя `sleep 1`/`sleep 2` (принято с разрешения владельца от 2026-12-05).
  - *Замер до/после (`7.605s` до `AUD-07` → 5 запусков после):* медиана `1.488s` (`1.474–1.522s`, **5.1× быстрее** при расширении с 20 до 48 проверок).
  - *Способ сравнения:* `time tests/proton-hook-test.sh` (медиана из 5 запусков) до/после в одинаковом окружении.
  - *Что удаляется:* `sed -i` по телу заглушки, 2× `sleep 1`, `sleep 2` + ожидание фиксированного 5с шага, дубль `check()` в тестах, ручная очистка `temp_dir` в `protons.rs`.
- **Результат и решение (M; риски: низкие — сохранить `shellcheck -s bash tests/*.sh`):** поведенческий тест удаления роутера на копии пары `hook`+`router` с `default=$dw`; синхронный враппер `setsid` для негативных проверок + атомарная запись `notify.log` + уборка фоновых процессов в `trap` + быстрый шаг `--wait` из `AUD-01`; `discover_in` + RAII `TempDir` (`AtomicUsize` + `Drop`) в `protons.rs`; общий `tests/lib.sh`.
- **Приёмка:** тест отката падает при преднамеренной поломке `proton.epic`; в `proton-hook-test.sh` нет `sed` по заглушке и `sleep 1`/`sleep 2`, замер до/после зафиксирован; `cargo test` проходит при наличии файлов в `/usr/share/steam/compatibilitytools.d` и не оставляет мусор в `/tmp` при panic.
- **Текущая запись:** статус `DONE`; решение: поведенческий тест удаления роутера на копии `hook`+`router`, синхронный `setsid` для негативных кейсов + реальный `/usr/bin/setsid` в позитивном, атомарный `notify.log` (`flock`) + `trap` уборки pids, общий `tests/lib.sh`, `discover_in` + RAII `TempDir` (`AtomicUsize` + `Drop`) в `protons.rs`; проверка: PASS (`tests/proton-hook-test.sh` 48/48, медиана `1.488s`; `cargo test` 9/9, `clippy`, `fmt`).

#### AUD-08
**Стабилизировать `tests/tray-shim-check.sh`, расширить покрытие трея и запустить его в CI под `xvfb-run`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#11](https://github.com/snaplyze/epic-games-fedora/issues/11) | **Тип:** пробел покрытия / хрупкость теста | **Приоритет:** `P1` (`tray/epic-games-tray.c` грузится в `EpicGamesLauncher` у каждого пользователя, но не тестируется в CI, а ручной скрипт хрупок и пропускает ключевые контракты) | **Уверенность:** высокая | **Зависимости:** `AUD-07`, `AUD-11`
- **Границы:** `tests/tray-shim-check.sh`, добавление headless-запуска трея в `.github/workflows/package.yml`; правки самого `tray/epic-games-tray.c` — в `AUD-11`.
- **Доказательство (`b3d6e54`):** `tests/tray-shim-check.sh:2-4,52-63,82-94` (не в CI/`%check`; захардкожен `/usr/lib64/libayatana-appindicator3.so.1.0.0` на `:94`; `2>/dev/null` скрывает ошибки `gtk_init`/`dlopen`/`dlsym`/`g_warning`; не проверяются `app_indicator_get_menu`, новый `GtkMenu`, `NULL`, очистка детей меню, `open_chooser` и очистка `LD_LIBRARY_PATH`).
- **Влияние:** регрессии трея или обновление минорной версии `libayatana-appindicator-gtk3` обнаруживаются только вручную на десктопе.
- **Результат и решение (M; риски: проверить потребность в `dbus-run-session` в контейнере Fedora — `H-12`):** динамический `readlink -f` на `:94`, запись `stderr` в файл с печатью при ошибке/`epic-games-fedora:`, проверки `app_indicator_get_menu`, нового `GtkMenu`, `NULL`, пересборки детей, приоритета локалей и активации `open_chooser` с проверкой `LD_LIBRARY_PATH`; автоподъём `xvfb-run -a` при отсутствии дисплея и включение шага в `package.yml`.
- **Приёмка:** `tests/tray-shim-check.sh` зелёный в CI под `xvfb-run` и на живом десктопе, проверяет все перечисленные контракты и не зависит от `.so.1.0.0`.
- **Текущая запись:** статус `DONE`; решение: динамический `readlink -f`, проверка `stderr`, тесты `get_menu`/`NULL`/нового `GtkMenu`/пересборки детей/локалей/`open_chooser` и `LD_LIBRARY_PATH`, автоподъём `xvfb-run -a` и шаг `Test tray shim` в `package.yml` (`H-12` подтверждена без `dbus-run-session`); проверка: PASS (`tests/tray-shim-check.sh` 12/12 в `podman` `fedora:45`).

#### AUD-09
**Сократить стоимость CI `Package`: пропуск сборки на doc-only PR, убрать дублирующий прогон при релизе, ускорить `Build RPM` и вынести быстрые проверки в раннюю джобу**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#12](https://github.com/snaplyze/epic-games-fedora/issues/12) | **Тип:** производительность и стоимость CI (CI) | **Приоритет:** `P1` (doc-only PR тратит ~11 мин CI, bump `packaging/RELEASE` запускает 2 сборки параллельно, а в `Build RPM` 239 с из 256 с уходит на сжатие 320 МиБ RPM, fat-LTO + отбрасываемый `-Cdebuginfo=2` и повторный LTO в `cargo test --release`) | **Уверенность:** высокая | **Зависимости:** `AUD-05`, `AUD-06`, `AUD-07`
- **Границы:** `.github/workflows/package.yml`, профиль/сжатие сборки в `packaging/rpm/epic-games-launcher.spec`, `proton-gui/Cargo.toml`, `packaging/scripts/create-source-archive.sh`; не менять релизную логику версий (`AUD-16`), матрицу Fedora (`AUD-04`) и проверки `verify-package.sh` (`AUD-18`).
- **Доказательство (`b3d6e54`):** `.github/workflows/package.yml:4-21,27-45,80,95-152`, `.github/workflows/release.yml:11-15,87-93`, `proton-gui/Cargo.toml:14-17` (`codegen-units = 1`, `lto = true`, `strip = "symbols"`), `spec:14-17,93-96,147`, `create-source-archive.sh:30,41-43`.
- **Влияние:** 5–6 минут обратной связи даже на правки документов/скриптов и многократный лишний расход минут Actions.
- **Производительность (CI):**
  - *Путь и нагрузка:* workflow `Package` на (a) doc-only PR, (b) push с `packaging/RELEASE`, (c) кодовом PR (холодный и тёплый кеш).
  - *Инварианты:* офлайн-сборка Rust `--offline --locked` внутри `rpmbuild`, чистое дерево `git status`, неизменность набора обязательных проверок `%check`/`verify-package`/`install-test`, безопасная работа required checks (без зависания `Expected`), файлы, входящие в RPM (`README.md`, `LICENSE`), продолжают запускать сборку.
  - *Базовый замер (CI `47422096789` на PR `#2` + push `47423158081`; до `AUD-09` на PR `#36` `47450539212`):* `Lint scripts` 6–11 с, `Resolve current Fedora` 6–7 с, `RPM / Fedora 45` 312–327 с (`Install build tools` 27–28 с, `Build RPM` **223–256 с** = 0.65 с AppImage + 7 с source-archive + 102 с `%build` Rust + 28 с `%check` + **116 с** сжатие RPM `w19.zstdio`, размер RPM `94.03 MiB`), `Verify` 10 с, `Install` 55 с; doc-only PR+merge ≈ 11 мин.
  - *Целевой предел:* doc-only (`AGENTS.md`/`docs/**`) пропускает сборку RPM; push только `packaging/RELEASE` не дублирует сборку; ранние проверки (`shellcheck`, `desktop-file-validate`, `tests/{proton-hook,launch,update}-test.sh`) падают в первой джобе; `Build RPM` ≥2× быстрее базы при размере RPM ≤110 MiB и полном сохранении проверок (принято с разрешения владельца от 2026-12-05).
  - *Замер `H-09` и сжатия RPM (`podman` `fedora:45`, до/после):* Rust `build+test` `109.65s` (`88.87s` + `20.78s`, `620 КБ`) → `58.97s` (`53.33s` + `5.64s`, `690 КБ`, PIE + Full RELRO сохранены); сжатие RPM `w19.zstdio` `89.56s` (`94.03 MiB`) → `w12T0.zstdio` `3.62s` (`101.60 MiB`, **24.7× быстрее**, `rpmlint --strict`: 0 errors / 0 warnings); полный `build-rpm.sh` в `podman`: `86.98s` (`101.64 MiB`). Скачивание AppImage с CDN занимает `0.65s` (CI `47450539212`) и не имеет upstream-хеша, поэтому кэш AppImage не добавлялся (для `actions/cache` кэшируются только `registry/index` и `registry/cache`, проверяемые по `Cargo.lock`).
  - *Способ сравнения:* таблица wall-time CI по шагам до/после на одинаковом коммите и версии Fedora/Epic (холодный и тёплый прогон + doc-only PR + bump `packaging/RELEASE`), плюс сравнение размера итогового RPM.
  - *Что удаляется:* полная сборка RPM на изменениях только `AGENTS.md`/`docs/**`, дублирующая сборка `Package` при push только `packaging/RELEASE`, генерация отбрасываемого `-Cdebuginfo=2` в Rust, повторный fat-LTO в `%check` (по итогам замера `H-09`), лишний `docker pull` в `fedora-release`.
- **Результат и решение (M; риски: проверить `H-09` и размер RPM при изменении `lto`/`%_binary_payload`):** (1) условная классификация путей в `package.yml` (безусловно для `workflow_call`/`workflow_dispatch`) + исключение дубля при push только `packaging/RELEASE`; (2) вынос `shellcheck`, `desktop-file-validate`, `proton-hook-test.sh`, `update-test.sh` в раннюю джобу (оставив и в `%check`); (3) убрать `-Cdebuginfo=2`, оценить `lto = "thin"` и сжатие payload RPM (`%_binary_payload`), включить `XZ_OPT="-T0"` в `create-source-archive.sh`, получать digest Fedora без полного `docker pull`; (4) добавить `actions/cache` для `~/.cargo` (по `Cargo.lock`) и оценить кэш `AppImage` (отброшен по замерам `0.65s` CDN и отсутствию upstream-хеша).
- **Приёмка:** таблица замеров CI до/после подтверждает отсутствие сборки RPM на doc-only (`AGENTS.md`/`docs/**`), 1 сборку на bump `packaging/RELEASE`, раннее падение быстрых тестов и ускорение `Build RPM` при соблюдении всех инвариантов.
- **Текущая запись:** статус `DONE`; решение: классификация путей (`git diff -z --no-renames`, пропуск `AGENTS.md`/`docs/*` и push только `packaging/RELEASE`) + ранние shell/desktop-тесты в `lint`; OCI manifest API + проверка body SHA256 без `docker pull` в `fedora-release` и `/etc/os-release` в контейнерах; `actions/cache` для `cargo-home/registry/{index,cache}`; `lto = "thin"` в `Cargo.toml`, `%adjust_rustflags` (`-Cdebuginfo=0`, без `-Ccodegen-units=1`) в `%build`/`%check`, `%_binary_payload w12T0.zstdio`, `XZ_OPT="-T0"`; проверка: PASS (`podman` `build-rpm.sh` `86.98s` + `verify-package.sh` `rpmlint --strict`, `readelf` PIE+RELRO, подтверждается в CI PR).

---

### Дальние задачи — P2 и P3 (компактно, со всеми обязательными полями)

#### AUD-10
**Выровнять контракт `proton.conf` (CRLF, пустые значения, XDG, защита от инъекции строк), сделать `ProtonConfig::save` атомарным (`create_new`/`fsync`) и запретить тихую перезапись при ошибке чтения**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#13](https://github.com/snaplyze/epic-games-fedora/issues/13) | **Тип:** контракт данных / потеря данных / харденинг | **Приоритет:** `P2` (расхождение парсеров на CRLF/`key=`, риск инъекции строк и потери конфига при ошибке чтения/`fsync`) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `proton-gui/src/config.rs`, обработка чтения/сохранения в `proton-gui/src/main.rs`, `conf_get`/XDG в `libexec/epic-games-proton-router`, валидация путей в `protons.rs`; не менять `umu-database.csv` (`AUD-03`) и `installations.jsonl` (`AUD-14`).
- **Доказательство (`b3d6e54`):** `config.rs:32,39,46-57,63-95`, `main.rs:66,138,257-273,482-488`, `epic.rs:65-90`, `protons.rs:50-67`, `epic-games-proton-router:17-18,70-86`; воспроизведено в снимке: CRLF и `default=` → `FELL_BACK_TO_EPIC` в роутере при ином разборе в Rust; `awk -v` интерпретирует `\`.
- **Влияние и результат:** исключить тихий сброс `proton.conf` при ошибке чтения/не-UTF-8, расхождение GUI/роутера, внедрение директив через `\n`/`\r`/`=` и риск битого/симлинкового `.conf.tmp`.
- **Решение (M; риски: низкие):** в `conf_get` снимать `\r`, передавать ключ через `ENVIRON`, игнорировать `#` и согласовать `key=` с `config.rs`, проверять ведущий `/` у `XDG_*_HOME`; в `config.rs` запретить пустой `app_name` и `\n`/`\r`/`\0` (`=`/`/` в `app_name`), писать через `OpenOptions::create_new(true)` (`0600`) + `sync_all()` файла и каталога + очистку tmp при ошибке; в `protons.rs`/`main.rs:138` использовать `to_str()`; в `main.rs` при ошибке чтения блокировать перезапись, а в `connect_save` клонировать конфиг до `save()`.
- **Приёмка:** единые фикстуры `proton.conf` (CRLF, `key=`, `=`, `\`, `#`, относительный `XDG_CONFIG_HOME`) дают идентичный результат в Rust и роутере; unit-тесты проверяют запрет `\n`/`=`, защиту от симлинка `.tmp`, очистку при сбое и сохранность файла при ошибке чтения.
- **Текущая запись:** статус `DONE`; решение: выровнен `conf_get` (`ENVIRON`, `\r`, `#`, `key=`) и XDG ведущий `/` в роутере; `create_new` (`0600`) + `sync_all` файла/каталога + валидация ключей/значений в `config.rs`; `to_str()`, `load_error` (блокировка перезаписи) и клон до `save()` в `main.rs`; проверка: PASS (`cargo test` 19/19, `clippy`, `fmt`, `proton-hook-test.sh` 53/53).

#### AUD-11
**Устранить утечку `LD_LIBRARY_PATH` трея, исправить `ITEM_KEY`/потокобезопасность в `tray/epic-games-tray.c` и добавить тесты `libexec/epic-games-launch`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#14](https://github.com/snaplyze/epic-games-fedora/issues/14) | **Тип:** дефект / харденинг / тесты | **Приоритет:** `P2` (каталог трея утекает в Proton/игры и `epic-games-proton` из уведомления, `tray` стирает весь пользовательский `LD_LIBRARY_PATH`, висячий `ITEM_KEY`, data race `real_set_menu`, 0 тестов у `launch`) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `tray/epic-games-tray.c`, очистка `LD_LIBRARY_PATH` в `libexec/epic-games-proton-router`, `tests/launch-test.sh` (+ подключение в `spec:%check` и `package.yml`); CI-запуск `tray-shim-check` — в `AUD-08`, пропуск форка в `launch` — в `AUD-25`.
- **Доказательство (`b3d6e54`):** `tray/epic-games-tray.c:31,46,55-67,70-81`, `libexec/epic-games-proton-router:63-66,106,121`, `libexec/epic-games-launch:1-12` (0 тестов).
- **Влияние и результат:** из `LD_LIBRARY_PATH` вырезается строго `/usr/lib64/epic-games-fedora/tray` (и в `tray`, и в `router`), `epic-games-tray.c` потокобезопасен (`g_once_init`, `dlclose`, `!= NULL`) и сбрасывает `ITEM_KEY` по `"destroy"`, `epic-games-launch` покрыт 4 поведенческими кейсами.
- **Решение (S–M; риски: низкие):** точечное удаление сегмента трея из `LD_LIBRARY_PATH` в `tray` и в начале `router`; `g_once_init_enter`/`leave`, `dlclose(real)`, проверка `program_invocation_short_name != NULL` и сброс `ITEM_KEY` по `"destroy"` в `tray`; `tests/launch-test.sh` (пустой/непустой `LD_LIBRARY_PATH` без висячего `:`, `"$@"` с пробелами/URI, устойчивость к ошибке hook).
- **Приёмка:** `proton-hook-test.sh` подтверждает очистку только каталога трея в Proton и `epic-games-proton` (из уведомления); `tests/launch-test.sh` зелёный в `%check`; `tray-shim-check.sh` проверяет пересборку детей `GtkMenu`.
- **Текущая запись:** статус `DONE`; решение: точечное удаление сегмента трея из `LD_LIBRARY_PATH` в `tray/epic-games-tray.c` и `libexec/epic-games-proton-router`, `g_once_init` + `dlclose` + `!= NULL` + сброс `ITEM_KEY` по `"destroy"`, новый `tests/launch-test.sh` в `%check`; проверка: PASS (`shellcheck`, `launch-test.sh` 9/9, `proton-hook-test.sh` 48/48, `tray-shim-check.sh` 12/12).

#### AUD-12
**Защитить аргументы (`--`, `-f && -x`, `app_name`) и ограничить жизненный цикл фонового `notify-send` в `libexec/epic-games-proton-router`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#15](https://github.com/snaplyze/epic-games-fedora/issues/15) | **Тип:** дефект / харденинг жизненного цикла | **Приоритет:** `P2` (в GNOME `setsid notify-send --action` висит всю сессию, подсказка тратится на служебные глаголы и `unknown`, отсутствие `--` и `-f` ломает откат/аргументы) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** вызовы `dirname`/`basename`/`notify-send`, проверка `$choice/proton` и `hint_choice` в `libexec/epic-games-proton-router`, тесты в `tests/proton-hook-test.sh`; ротация лога и форки — в `AUD-22`.
- **Доказательство (`b3d6e54`):** `libexec/epic-games-proton-router:15,19,41,45,49,56,63-66,91,104-105,120`.
- **Влияние и результат:** исключены зависшие фоновые процессы в GNOME, дубли уведомлений (TOCTOU `hint-shown`), подстановка CLI-флагов и падение на каталоге вместо файла `proton`.
- **Решение (S; риски: низкие — сохранить `shellcheck -s sh`):** `--` во все `dirname`/`basename`/`notify-send`; `[ ! -f "$choice/proton" ] || [ ! -x "$choice/proton" ]`; в `hint_choice` фильтр глаголов (`run|waitforexitandrun`), валидация `app_name` (не пусто/`unknown`/`.`/`..`, без `/` и `\n`), атомарный маркер `(set -C; : >"$hint_dir/$app_name") 2>/dev/null || return 0`, `timeout 120` для `notify-send`.
- **Приёмка:** тесты в `proton-hook-test.sh` покрывают каталог вместо файла `proton`, `/games/-u=critical`, `STEAM_COMPAT_DATA_PATH` на `-`, глагол `getcompatpath`, параллельный старт (1 уведомление) и `timeout`.
- **Текущая запись:** статус `DONE`; решение: `--` во всех `dirname`/`basename`/`notify-send`/`mkdir`, `[ -f && -x ]`, фильтр глаголов `run|waitforexitandrun`, валидация `app_name`, атомарный маркер `set -C`, `timeout 120`; проверка: PASS (`shellcheck -s sh`, 8 кейсов в `tests/proton-hook-test.sh`).

#### AUD-13
**Исправить агрегацию `epic::parse_status()`, сделать `epic-games-proton --list` read-only и объединить двойной вызов `apply`+`status` в `apply_hook()`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#16](https://github.com/snaplyze/epic-games-fedora/issues/16) | **Тип:** дефект / оптимизация проверок в рантайме | **Приоритет:** `P2` (`parse_status` даёт ложную ошибку на `incomplete` и скрывает `inactive` рядом с `active`; `--list` мутирует ФС; `apply_hook()` дважды форкает `bash` в UI-потоке) | **Уверенность:** высокая | **Зависимости:** `AUD-01`
- **Границы:** `proton-gui/src/epic.rs`, `proton-gui/src/main.rs` (`print_list`, `status_group`), режим `apply --status` в `libexec/epic-games-proton-hook`; прочие unit-тесты `proton-gui` — в `AUD-20`.
- **Доказательство (`b3d6e54`):** `proton-gui/src/epic.rs:129-163`, `proton-gui/src/main.rs:38-44,477,558`.
- **Производительность (проверки в рантайме):**
  - *Путь и нагрузка:* `epic::apply_hook()` при открытии/Refresh `proton-gui` (`1 / 5 / 20 / 50` runtime).
  - *Инварианты:* обратная совместимость CLI `apply` и `status`, read-only семантика `--list`, точность статуса для `active`/`inactive`/`incomplete`.
  - *Базовый замер (по замеру `epic-games-proton-hook` в снимке `b3d6e54`):* 2 последовательных запуска `bash` (`apply` `10.18–225.71 ms` + `status` ~60–75% поверх); после `AUD-01` перемерить базу перед началом работ.
  - *Целевой предел:* 1 процесс `epic-games-proton-hook` вместо 2 в `apply_hook()` и ускорение относительно 2-процессного вызова на всех размерах `1/5/20/50` (принято с разрешения владельца от 2026-12-05).
  - *Замер до/после (после `AUD-01`, медиана из 10 на `N=1/5/20/50`):* 2 процесса (`apply` + `status`) `18.91 / 26.23 / 31.79 / 63.78 ms` → 1 процесс 1 проход (`apply --status`) `11.62 / 11.58 / 27.05 / 46.54 ms` (2→1 процесс, ускорение `1.2–2.3×`).
  - *Способ сравнения:* подсчёт порождённых процессов `epic-games-proton-hook` (2 → 1) и wall-time `apply_hook()` до/после на `1 / 5 / 20 / 50` runtime.
  - *Что удаляется:* второй последовательный запуск `run_hook(&["status"])` в `apply_hook()` и мутирующий вызов `apply` из `--list`.
- **Результат и решение (S; риски: низкие):** разделить `inactive` и `incomplete` в `parse_status`; добавить `apply --status` в `epic-games-proton-hook`; разделить `hook_status()` (для `--list`) и `apply_hook()` (`apply --status`, для GUI).
- **Приёмка:** unit-тесты покрывают `active+inactive`, одиночный `incomplete`, `active+incomplete`; `--list` не меняет `compat/runtime`; `apply_hook()` порождает 1 процесс вместо 2.
- **Текущая запись:** статус `DONE`; решение: `HookState::Incomplete` + разделение `inactive`/`incomplete` в `parse_status`, `apply --status` за 1 проход в `hook`, read-only `hook_status()` для `--list` и 1-процессный `apply_hook()`; проверка: PASS (`cargo test` 19/19, `proton-hook-test.sh` 53/53, бенчмарк 2→1 процесс).

#### AUD-14
**Исправить разбор `installations.jsonl` и `catalog-cache.json` в `proton-gui/src/epic.rs`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#17](https://github.com/snaplyze/epic-games-fedora/issues/17) | **Тип:** дефект парсинга внешних данных | **Приоритет:** `P2` (лексикографический `BTreeMap` без `complete` может перезаписать валидную установку незавершённой; пустые `artifactId`/`title` портят UI/`proton.conf`; битый UTF-8 байт скрывает все игры) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `catalog_titles`, `parse_installations`, `installed_games` в `proton-gui/src/epic.rs`; лимит размера `File::take` — в `AUD-24`.
- **Доказательство (`b3d6e54`):** `proton-gui/src/epic.rs:27-44,47-95,99`.
- **Влияние и результат:** сохранение хронологического порядка и флага `complete`, фильтрация невалидных `artifactId` и пустого `title`, построчное чтение байтами без потери списка игр из-за одной битой строки.
- **Решение (S; риски: низкие — см. `H-01` про дельта-записи):** хранить `(seq, Option<Value>)`, приоритет `(complete == Some(true), seq)` (или фильтр `complete == Some(false)`), отбрасывать пустой/`\n`/`\r`/`=`/`/`/`\0` `artifactId` и пустой/пробельный `title`, читать `installations.jsonl` через `BufReader::read_until(b'\n')` с пропуском битых не-UTF-8 строк и предупреждением в `stderr`.
- **Приёмка:** unit-тесты подтверждают приоритет поздней завершённой записи при любом `installationId`, фильтрацию невалидных `artifactId`/пустого `title` и пропуск не-UTF-8 строки.
- **Текущая запись:** статус `DONE`; решение: `(seq, Option<Value>)` и приоритет `(complete, seq)`, валидация `artifactId`, `trim()` непустого `title`, построчное `BufReader::read_until(b'\n')` с предупреждением в `stderr` для не-UTF-8; проверка: PASS (`cargo test` 19/19).

#### AUD-15
**Исправить парсинг VDF, `version`, проверку исполняемости и недетерминированную дедупликацию symlink-алиасов в `proton-gui/src/protons.rs`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#18](https://github.com/snaplyze/epic-games-fedora/issues/18) | **Тип:** дефект парсинга и обнаружения | **Приоритет:** `P2` (экранирование/регистр VDF и `install_path` ломают поиск сборок; `version` режет пробелы; `discover()` скрывает symlink-алиасы типа `DW-Proton Latest` и 3×–6× сканирует корни Steam; `mode & 0o111` игнорирует UID/GID) | **Уверенность:** высокая | **Зависимости:** `AUD-07`
- **Границы:** `proton-gui/src/protons.rs` и `select_index` в `proton-gui/src/main.rs`; изоляция тестов `protons.rs` — в `AUD-07`.
- **Доказательство (`b3d6e54`):** `proton-gui/src/protons.rs:27-31,39-48,59-61,79-121`, `proton-gui/src/main.rs:145`.
- **Влияние и результат:** надёжное обнаружение Steam/системных/symlink сборок Proton, полные версии, реальная проверка `X_OK` и сопоставление симлинков в GUI.
- **Решение (M; риски: низкие):** компактный лексер VDF (~80 строк без новых крейтов: `\"`/`\\`, регистронезависимость, `install_path`, legacy `libraryfolders.vdf`); разбор первой непустой строки `version` с опциональным timestamp; `access(X_OK)` + `is_file()`; дедупликация по каноническим *родительским* каталогам поиска (сохраняя алиасы подкаталогов и убирая повторы корней Steam) + `sort_by_cached_key`; канонический fallback в `select_index`.
- **Приёмка:** unit-тесты покрывают VDF (`\"`, `\\`, `"Path"`, `install_path`, legacy), `version` с пробелами/без timestamp, сосуществование `dwproton-10.0-26` + симлинка `DW-Proton Latest` при дедупликации `~/.steam/root`, и сопоставление симлинка в `select_index`.
- **Текущая запись:** статус `DONE`; решение: компактный VDF-лексер (экранирование, регистр, `install_path`, legacy `libraryfolders.vdf`), парсер `version`, `access(X_OK)` + `is_file()`, дедупликация канонических корней и каталогов поиска с сохранением symlink-алиасов, канонический fallback в `select_index`; проверка: PASS (`cargo test` 19/19).

#### AUD-16
**Обеспечить монотонность `Release` в RPM при смене `epic_gitrev` и устранить гонки/тупик повторного запуска в `.github/workflows/release.yml`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#19](https://github.com/snaplyze/epic-games-fedora/issues/19) | **Тип:** дефект версионирования и надёжности релизов | **Приоритет:** `P2` (~50% хотфиксов Epic с тем же `epic_version` проигрывают в `rpmvercmp`; `release.yml` дважды опрашивает версию, глушит 5xx API через `2>/dev/null` и застревает на draft при Re-run) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** формат `Release` в `packaging/rpm/epic-games-launcher.spec`, `.github/workflows/release.yml`, `workflow_call` inputs в `package.yml` и опциональные аргументы версии в `build-rpm.sh`/`fetch-appimage.sh`; матрица Fedora — в `AUD-04`.
- **Доказательство (`b3d6e54`):** `spec:24-25`, `rpm.ver('0.128.0-2.git1056f81.fc45') < rpm.ver('0.128.0-2.git2056f81.fc45') == -1`, `release.yml:55-93,122-128,152-180`.
- **Влияние и результат:** строгий рост `Release` при смене `gitrev`, сборка ровно запланированной версии без гонки, честная обработка 404/5xx и восстановление `publish-release` поверх draft.
- **Решение (M; риски: проверить `rpm.ver` перехода с `0.128.0-2.git2056f81`):** добавить монотонный компонент перед `.git%{epic_gitrev}` и/или проверку `rpm.ver > latest`; передавать `epic-version`+`epic-gitrev` из `plan` в `package.yml` → `fetch-appimage.sh` (сохраняя локальный запуск без флагов); различать `404` и ошибки API в `plan`; в `publish-release` обрабатывать `isDraft == true`.
- **Приёмка:** проверка `rpm.ver` подтверждает рост `abcdef1` → `1000000`; `fetch-appimage.sh` принимает заданную версию без повторного чтения `stable-target.json`; повторный запуск `publish-release` поверх draft успешен.
- **Текущая запись:** статус `DONE`; решение: `Release: %{pkgrel}%{?release_seq:.%{release_seq}}.git%{epic_gitrev}%{?dist}` (`YYYYMMDDHHMM`), передача `epic-version`/`epic-gitrev`/`release-seq` из `plan` в `package.yml` → `build-rpm.sh` → `fetch-appimage.sh`, честная обработка `release not found` vs API-ошибок и пересоздание draft в `publish-release`, guard `refs/heads/main`; проверка: PASS (`rpm.ver` переход и рост доказаны, тест `fetch-appimage.sh` без `stable-target.json`, YAML + `shellcheck`).

#### AUD-17
**Усилить детерминизм `create-source-archive.sh`, убрать `source` в `build-rpm.sh`, валидировать `unsquashfs` в `spec` и поправить hardening `package.yml`/`fetch-appimage.sh`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#20](https://github.com/snaplyze/epic-games-fedora/issues/20) | **Тип:** детерминизм и харденинг сборки | **Приоритет:** `P2` (каталог сборки вне `build/` попадает в `Source1` `.tar.xz`, `umask` меняет хеш архива, `source epic-version.env` исполняет shell-код, `unsquashfs`/`cp -a` не проверяет симлинки/права, `releases.json` без `--proto '=https'`) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `packaging/scripts/{create-source-archive,build-rpm,fetch-appimage}.sh`, `.gitignore`, `%prep`/`%install` в `spec`, `curl` и `env:` в `.github/workflows/package.yml`.
- **Доказательство (`b3d6e54`):** `create-source-archive.sh:21-43`, `build-rpm.sh:22`, `fetch-appimage.sh:42-49`, `spec:76-85,104-114`, `package.yml:59-61,163,168`.
- **Влияние и результат:** воспроизводимый чистый `Source1`, безопасный парсинг `epic-version.env`, валидация содержимого AppImage, строгий HTTPS и `env:` в CI, очистка `.part`.
- **Решение (M; риски: проверить отсутствие легитимных симлинков в реальном `usr/lib/epic-games-launcher` AppImage):** `umask 022`, исключение `$out_dir`/`$topdir`, сохранение stdout `cargo vendor` в `.cargo/config.toml`, `[[ -e $path || -L $path ]]` (+ `*.rpm`, `*.AppImage`, `.env*` в `.gitignore`); разбор `epic-version.env` как `KEY=VALUE` с регэкспами; `trap` очистки `.part`; проверка `offset > 0` и отсутствие симлинков/спецфайлов/SUID/SGID/world-writable после `unsquashfs` + копирование с нормализацией прав; `--proto '=https' --proto-redir '=https'` и `env:` в `package.yml`.
- **Приёмка:** `create-source-archive.sh` с `umask 0002` и `0022` даёт одинаковый `sha256sum`; `build-rpm.sh tmp-build` не включает `tmp-build/`; `build-rpm.sh` отклоняет shell-код в `epic-version.env`; `package.yml` без inline `${{ ... }}` в `run:` и со строгим HTTPS.
- **Текущая запись:** статус `DONE`; решение: `umask 022` + `--mode='u+rwX,go+rX,go-w'` + исключение каталога сборки + stdout `cargo vendor` в `.cargo/config.toml` + `[[ -e || -L ]]` + `.gitignore`; парсер `KEY=VALUE` без `source` в `build-rpm.sh`; `trap` `.part` в `fetch-appimage.sh`; валидация `offset`/`unsquashfs` и нормализация прав в `spec`; `--proto '=https'` и `env:` в `package.yml`; проверка: PASS (`sha256sum` идентичен под `0002`/`0022`, `tmp-build` исключён, shell-инъекция отклонена, реальный AppImage 0 симлинков/спецфайлов).

#### AUD-18
**Закрыть пробелы проверок в `verify-package.sh`, определить политику `%changelog` и добавить `rpmlint --strict`, `cargo fmt`/`clippy`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#21](https://github.com/snaplyze/epic-games-fedora/issues/21) | **Тип:** пробел проверок / дефект скрипта верификации | **Приоритет:** `P2` (`verify-package.sh` не извлекает `.timer`, сканирует 320 МиБ `payload.cpio`, не проверяет `--provides` трея, `rpmlint` без `--strict` пропускает `W: incoherent-version-in-changelog`) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `packaging/scripts/verify-package.sh`, политика `%changelog` в `build-rpm.sh`/`spec`/`rpmlintrc` (не переписывать существующую запись от `Fri Dec 04 2026`!), добавление `cargo fmt --check`/`clippy` в `package.yml`; не менять `install-test` (`AUD-05`).
- **Доказательство (`b3d6e54`):** `verify-package.sh:40-65`, `epic-games-fedora-update.timer:3`, `spec:192-194`, лог CI `47422096789` (`W: incoherent-version-in-changelog 0.128.0-2`).
- **Влияние и результат:** точная проверка всех 3 файлов с `@UPDATE_REPO@`, контроль `Provides`/`Requires` трея и `notify-send`, строгий `rpmlint` и Rust lints в CI.
- **Решение (M; риски: установка `clippy`/`rustfmt` в CI и правка возможных замечаний clippy):** извлекать `.timer`, проверять `@UPDATE_REPO@` только по 3 текстовым файлам с удалением `payload.cpio`, проверять отсутствие утечки `libepic-games-fedora-tray`/`libayatana-appindicator3` в `--provides` и наличие `libayatana-appindicator-gtk3(x86-64)`/`/usr/bin/notify-send` в `--requires`; определить политику `%changelog` для будущих сборок (динамическая запись во временной копии spec или явный фильтр `rpmlintrc`), включить `rpmlint --strict` и `cargo fmt --check`/`cargo clippy --all-targets -- -D warnings`.
- **Приёмка:** `verify-package.sh` падает при `@UPDATE_REPO@` в `.timer` и при утечке `Provides` трея; `rpmlint --strict`, `cargo fmt --check`, `cargo clippy` зелёные в CI.
- **Текущая запись:** статус `DONE`; решение: в `verify-package.sh` добавлены извлечение `.timer`, удаление `payload.cpio`, проверка `@UPDATE_REPO@` строго по 3 текстовым файлам, контроль `--provides` трея и `--requires` (`libayatana`, `notify-send`, `flock`), `rpmlint --strict`; динамическая верхняя запись `%changelog` во временной копии spec в `build-rpm.sh`; шаг `Rust fmt and clippy` в `package.yml`; проверка: PASS (`shellcheck`, тесты отказов `verify-package.sh`, подтверждается в CI PR).

#### AUD-19
**Исправить скриптлеты `%post`/`%preun`/`%postun` в `spec` и усилить systemd-hardening и ресурсные лимиты `epic-games-fedora-update.service`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#22](https://github.com/snaplyze/epic-games-fedora/issues/22) | **Тип:** дефект упаковки / харденинг сервиса | **Приоритет:** `P2` (`%post` игнорирует preset-запрет и ломает `rpm -V` при `umask 0077`; `Type=oneshot` без `TimeoutStartSec=` вечно блокирует обновления при зависшем `dnf`; нет `--max-filesize` на tmpfs и sandboxing root-сервиса) | **Уверенность:** высокая | **Зависимости:** `AUD-02`
- **Границы:** системные скриптлеты и `systemd_ordering` в `packaging/rpm/epic-games-launcher.spec`, `data/systemd/system/epic-games-fedora-update.service`, `PATH`/`trap`/`--max-filesize` в `libexec/epic-games-update`; user-скриптлеты — в `AUD-02`, чистка прочих `Requires` — в `AUD-23`.
- **Доказательство (`b3d6e54`):** `spec:59,151-160,190`, `epic-games-fedora-update.service:7-12`, `libexec/epic-games-update:1,33-36,48-54`.
- **Влияние и результат:** соблюдение административных presets и `rpm -V`, таймаут и лимит загрузки на tmpfs, фиксированный `PATH` и совместимый с `dnf5` systemd-hardening.
- **Решение (M; риски: средние — проверить совместимость директив с реальным `dnf upgrade` и `%post` на Fedora 45):** вызывать `preset` в блоке маркера только при `$1 -ge 2`, создавать маркер через `install -m 0644 /dev/null` только при успехе `preset`, `systemctl start` только при `is-enabled -q`, `%{?systemd_ordering}`; в `epic-games-update`: `#!/usr/bin/bash`, `export PATH=/usr/sbin:/usr/bin`, `trap ... EXIT INT TERM`, `--max-filesize` (`65536` / `524288000`); в `.service`: `TimeoutStartSec=35min`, `UMask=0077`, `ProtectHome=yes`, `PrivateDevices=yes`, `ProtectKernelTunables=yes`, `ProtectKernelModules=yes`, `ProtectKernelLogs=yes`, `ProtectControlGroups=yes`, `ProtectClock=yes`, `ProtectHostname=yes`, `LockPersonality=yes`, `RestrictRealtime=yes`, `RestrictNamespaces=yes`, `SystemCallArchitectures=native`, `RestrictAddressFamilies=AF_UNIX AF_INET AF_INET6 AF_NETLINK`.
- **Приёмка:** установка под `umask 0077` проходит `rpm -V` чисто; при preset `disable` таймер не стартует; `systemd-analyze verify` чист, `systemd-analyze security` улучшен, `dnf upgrade` через юнит проходит.
- **Текущая запись:** статус `OPEN`; исполнитель: нет; решение: не начато; проверка: не запускалась; след. шаг: после `AUD-02`; неудачные попытки: нет.

#### AUD-20
**Дополнить unit-тесты `proton-gui/src/{main,i18n,config,epic,protons}.rs` и проверку вывода `epic-games-proton --list` в CI**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#23](https://github.com/snaplyze/epic-games-fedora/issues/23) | **Тип:** пробел покрытия (тесты) | **Приоритет:** `P2` (чистая логика выбора/сохранения/локализации/`--list` без unit-тестов; CI проверяет только код выхода `--list`) | **Уверенность:** высокая | **Зависимости:** `AUD-05`, `AUD-07`, `AUD-13`, `AUD-14`, `AUD-15`
- **Границы:** `proton-gui/src/*.rs` (чистая логика и `#[cfg(test)]`), шаг проверки вывода `--list` в `install-test` (`.github/workflows/package.yml`); GTK-виджеты не затрагиваются.
- **Доказательство (`b3d6e54`):** `main.rs:39-93,119-157,408-414`, `i18n.rs:10-22` (`OnceLock`), `config.rs:71,79-95`, `epic.rs:27-44,97-103`, `protons.rs:19-24,50-67,74,108,120`, `package.yml:171`.
- **Влияние и результат:** все 5 модулей `proton-gui` покрыты поведенческими тестами без дисплея, а CI проверяет ключевые строки вывода `--list`.
- **Решение (M; риски: минимальные):** вынести чистые `is_russian_names`, `ProtonConfig::set_game` (убрав дубль с `main.rs:409-413`) и `format_list`; покрыть доказанные пробелы по всем 5 модулям (`i18n.rs`: `is_russian_names`; `main.rs`: `set_game`, `format_list`; `config.rs`: `load`/`save` и санитизация `\n`/`\r`; `epic.rs`: чтение с диска и битый `catalog-cache.json`; `protons.rs`: битые симлинки, Flatpak, `version == name`, сортировка); проверять вывод `--list` в `install-test`.
- **Приёмка:** `cargo test --release --offline --locked` проверяет все 5 модулей и перечисленные кейсы; CI валидирует ключевые строки вывода `/usr/bin/epic-games-proton --list`.
- **Текущая запись:** статус `DONE`; решение: вынесены чистые `is_russian_names`, `ProtonConfig::set_game`, `format_list`; добавлены unit-тесты всех 5 модулей (`i18n`, `main`, `config`, `epic`, `protons`, `fs_util`: 24 теста); добавлена валидация строк `--list` в `install-test`; проверка: PASS (`cargo test` 24/24, `clippy`, `fmt`).

#### AUD-21
**Актуализировать `AGENTS.md` по выявленным расхождениям (`AGENTS.md:9,12,16,19,25`)**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#24](https://github.com/snaplyze/epic-games-fedora/issues/24) | **Тип:** неточность инструкций агентов | **Приоритет:** `P2` (неполные зависимости сборки, устаревшее указание «плана нет» после создания `docs/plan.md`, неточность про `default=default` и триггеры `release.yml`) | **Уверенность:** высокая | **Зависимости:** `AUD-05`
- **Границы:** только `AGENTS.md` (строки `9,12,16,19,25`) и перепроверка загрузки в `agy`/`opencode`; не добавлять общие правила агентов и личные пути.
- **Доказательство (`b3d6e54` / `42fd23f`):** `AGENTS.md:9` (отсутствуют `rpm-build`, `curl`, `jq`, `git`, `tar`, `xz`, `cpio`), `:12` (синхронизировать с `AUD-05`), `:16` (добавить `schedule`/`workflow_dispatch` у `release.yml`), `:19` (`default` как значение — только для `game.<app_name>`), `:25` (указать `docs/plan.md` как существующий план).
- **Влияние и результат:** точные инструкции агентов размером заметно меньше 24 000 Б.
- **Решение (S; риски: отсутствуют):** точечно обновить 5 строк в `AGENTS.md` после `AUD-05` и подтвердить загрузку в `agy`/`opencode`.
- **Приёмка:** `AGENTS.md` согласован с `package.yml`, `release.yml`, `config.rs`, `router` и `docs/plan.md`; размер <24 000 Б; загрузка подтверждена.
- **Текущая запись:** статус `DONE`; решение: обновлены строки `4-13, 16, 19, 23, 25` в `AGENTS.md` (9 922 Б / 32 строки < 24 000 Б) и `%check` в `README.md`; проверка: PASS (сверка с `package.yml`/`release.yml`/`config.rs`/`docs/plan.md` + проверка загрузки).

#### AUD-22
**Ограничить рост `proton.log` ротацией и сократить лишние форки в `libexec/epic-games-proton-router`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#25](https://github.com/snaplyze/epic-games-fedora/issues/25) | **Тип:** жизненный цикл логов / оптимизация продукта (продукт; runtime-проверка `epic-games-launch` выделена в `AUD-25`) | **Приоритет:** `P3` (неограниченный рост `proton.log`, 7–8 форков на запуск игры — 16–35 ms, дёшево устранимо в POSIX `sh`) | **Уверенность:** высокая | **Зависимости:** `AUD-01`, `AUD-03`, `AUD-10`, `AUD-11`, `AUD-12`
- **Границы:** только `libexec/epic-games-proton-router` и тесты в `tests/proton-hook-test.sh`; `epic-games-launch` вынесен в `AUD-25`.
- **Доказательство (`b3d6e54`):** `libexec/epic-games-proton-router:15,19,21-25,70-85,104,120` (дозапись без ротации: 76 строк за бенчмарк; 2× `awk` по `proton.conf`, `dirname`, `basename`×3 включая вызов до раннего выхода `hint_choice`, `mkdir -p` каждый раз).
- **Производительность (продукт):**
  - *Путь и нагрузка:* запуск игры через `epic-games-proton-router` на `(conf=1, csv=100, first)` … `(conf=2000, csv=50000, miss)`.
  - *Инварианты:* строгий POSIX `/bin/sh` (`shellcheck -s sh`), контракт `proton.conf`, `umu-database.csv` (RFC 4180) и безопасный откат на `proton.epic`.
  - *Базовый замер (снимок `b3d6e54`, медиана из 15):* `16.02 ms` (`conf=1, csv=100`) / `16.46 ms` (`50, 2000`) / `19.49 ms` (`500, 10000`) / `34.78 ms` (`2000, 50000 miss`).
  - *Целевой предел:* цель не задана: нужно решение владельца.
  - *Способ сравнения:* повтор того же бенчмарка из 4 сценариев (медиана/p95 из 15 запусков) в снимке до/после.
  - *Что удаляется:* повторный проход `awk` по `proton.conf`, лишние форки `dirname`/`basename`/`mkdir -p`, вычисление имени Proton до раннего выхода `hint_choice`, неограниченная дозапись `proton.log`.
- **Результат и решение (S; риски: корректность parameter expansion на путях с хвостовым `/`):** ротация `proton.log` → `proton.log.1` при >256 KiB; `[ -d "$log_dir" ] || mkdir -p`; POSIX `${var%/*}`/`${var##*/}`; один проход `awk` по `proton.conf`; вычисление имени Proton внутри `hint_choice` после раннего возврата.
- **Приёмка:** тест ротации `proton.log` → `proton.log.1` в `proton-hook-test.sh`; `shellcheck -s sh` чист; таблица замеров до/после подтверждает ускорение.
- **Текущая запись:** статус `OPEN`; исполнитель: нет; решение: не начато; проверка: не запускалась; след. шаг: после `AUD-01`, `AUD-03`, `AUD-10`..`AUD-12`; неудачные попытки: нет.

#### AUD-23
**Почистить зависимости `spec`, over-linking в `tray/build.sh`, язык `g_warning`, комментарии, удалить legacy-ветку `epic-dw-proton` и уточнить `LICENSE:23-24`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#26](https://github.com/snaplyze/epic-games-fedora/issues/26) | **Тип:** лишний слой / метаданные и документация | **Приоритет:** `P3` (лишний `Requires: findutils`, невыраженные `grep`/`setsid`/`pkgconf`, лишние `DT_NEEDED`, русские `g_warning`, мёртвый legacy-код и неполная формулировка в `LICENSE`) | **Уверенность:** высокая | **Зависимости:** `AUD-01`, `AUD-19`
- **Границы:** `packaging/rpm/epic-games-launcher.spec` (`Requires`/`BuildRequires`/комментарии `:14,19`), `packaging/rpm/epic-games-launcher.rpmlintrc:10`, `tray/build.sh:20-21`, `tray/epic-games-tray.c:49,78`, удаление `legacy_marker`/`proton.ge-orig` в `libexec/epic-games-proton-hook` (+ тест `tests/proton-hook-test.sh:122-130`), `LICENSE:23-24`.
- **Доказательство (`b3d6e54`):** `spec:14,19,33-59` (`findutils` — 0 вызовов в рантайме по `git grep`; `grep` в `hook:39`/`spec:86`; `setsid` в `router:63`; `pkg-config` в `tray/build.sh:17-18`); `tray/build.sh:20-21` (`-Wl,--no-as-needed` не закрыт); `tray/epic-games-tray.c:49,78`; `hook:19-20,81-87`; `rpmlintrc:10`; `LICENSE:23-24`.
- **Результат и принятое решение (S; удаление `epic-dw-proton` и уточнение `LICENSE:23-24` одобрены владельцем 2026-12-05; риски: минимальные):** убрать `Requires: findutils`, добавить `Requires: grep`, `/usr/bin/setsid` и `BuildRequires: grep`, `pkgconf-pkg-config`; закрыть `-Wl,--no-as-needed` флагом `-Wl,--as-needed` в `tray/build.sh`; перевести `g_warning` на английский; уточнить комментарии `spec:14,19` и `rpmlintrc:10`; удалить legacy-ветку `epic-dw-proton` и её тест; дополнить `LICENSE:23-24` упоминанием библиотеки трея (`tray/epic-games-tray.c`, MIT).
- **Приёмка:** `rpm -qp --requires` без `findutils`, с `grep` и `/usr/bin/setsid`; `readelf -d` трея без лишних `DT_NEEDED`; `epic-dw-proton` отсутствует в коде и тестах; `LICENSE:23-24` явно покрывает `tray/epic-games-tray.c`; `verify-package.sh` и `install-test` зелёные.
- **Текущая запись:** статус `OPEN`; исполнитель: нет; решение: удаление `epic-dw-proton` и уточнение `LICENSE` одобрены владельцем; проверка: не запускалась; след. шаг: после `AUD-01` и `AUD-19`; неудачные попытки: нет.

#### AUD-24
**Ограничить размер чтения внешних файлов, отключить Pango-разметку в `adw::Toast` и заменить `gio::AppInfo::all()` на `gio::DesktopAppInfo::new()` в `proton-gui`**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#27](https://github.com/snaplyze/epic-games-fedora/issues/27) | **Тип:** харденинг / лишняя работа (продукт) | **Приоритет:** `P3` (возможна Pango-разметка в Toast от пути конфига, O(N) парсинг всех `.desktop` системы и неограниченный `read_to_string`) | **Уверенность:** высокая | **Зависимости:** нет
- **Границы:** `proton-gui/src/{main,epic,protons,config}.rs`; потоковый парсинг `catalog-cache.json` и асинхронный `build_page` остаются в гипотезах `H-07`/`H-08` до замера.
- **Доказательство (`b3d6e54`):** `main.rs:275` (`adw::Toast::new` без `set_use_markup(false)`), `:420-424` (`gio::AppInfo::all()`), `epic.rs:28,99`, `protons.rs:55,59,85`, `config.rs:80`.
- **Результат и решение (S; риски: проверить `DesktopAppInfo::new` для Flatpak-экспорта ProtonPlus и `Hidden=true`):** `toast.set_use_markup(false)`; `gio::DesktopAppInfo::new(PROTONPLUS_DESKTOP_ID)`; общий helper чтения файла с `File::take(...)` (64 МиБ `catalog-cache.json`, 16 МиБ `installations.jsonl`, 1 МиБ `.vdf`/`.conf`).
- **Приёмка:** unit-тест подтверждает отсечение файла сверх лимита без паники/OOM; проверка на системе подтверждает определение ProtonPlus и отображение `<`/`&` в Toast как plain text.
- **Текущая запись:** статус `DONE`; решение: модуль `fs_util` с `File::take` (`64/16/1 MiB`), `toast.set_use_markup(false)`, прямой поиск `.desktop` через `g_desktop_app_info_new` (`libgio-2.0`) + `should_show()` без новых крейтов; проверка: PASS (`cargo test` 19/19, `clippy`, `fmt`).

#### AUD-25
**Оптимизировать runtime-проверку в `libexec/epic-games-launch`: пропускать форк `epic-games-proton-hook`, когда все runtime уже подключены**
- **Отметка:** `Аудит 2026-12-05` | **Трекер:** [#30](https://github.com/snaplyze/epic-games-fedora/issues/30) | **Тип:** оптимизация проверок во время выполнения (выделено из `AUD-22` для разделения категорий оптимизаций) | **Приоритет:** `P3` (на 1–5 runtime добавляет 10–30 ms к старту лаунчера и каждого URI `com.epicgames.launcher://`; до 226 ms при 50 runtime до `AUD-01`) | **Уверенность:** высокая | **Зависимости:** `AUD-01`, `AUD-02`, `AUD-11`
- **Границы:** только `libexec/epic-games-launch` и тесты в `tests/launch-test.sh`; `epic-games-proton-router` — в `AUD-22`.
- **Доказательство (`b3d6e54`):** `libexec/epic-games-launch:6` безусловно и синхронно запускает `epic-games-proton-hook apply` на каждом старте лаунчера и каждом URI `com.epicgames.launcher://` (`epic-games-launcher.desktop:6,11`) поверх `systemd.path`.
- **Производительность (проверки во время выполнения):**
  - *Путь и нагрузка:* запуск `epic-games-launch` (до `exec EpicGamesLauncher`) на `0 / 1 / 5 / 20 / 50` уже подключённых runtime.
  - *Инварианты:* строгий POSIX `/bin/sh` (`shellcheck -s sh`), автоподключение новых/неподключённых runtime и восстановление устаревшего пути `router='...'` после обновления пакета; ошибка предпроверки не мешает запуску лаунчера.
  - *Базовый замер (снимок `b3d6e54`, idempotent `hook apply`):* `10.18 ms` (`1`) / `29.73 ms` (`5`) / `92.30 ms` (`20`) / `225.71 ms` (`50`); после `AUD-01` замерить обновлённую базу перед началом работ.
  - *Целевой предел:* цель не задана: нужно решение владельца.
  - *Способ сравнения:* замер `epic-games-launch` (с подменённым `/bin/true` вместо лаунчера) на `0 / 1 / 5 / 20 / 50` runtime до/после (медиана из 15 запусков + подсчёт форков `bash`).
  - *Что удаляется:* безусловный запуск подпроцесса `bash` (`epic-games-proton-hook apply`) в горячем случае, когда каталога `compat/runtime` нет или все готовые runtime уже содержат актуальную заглушку и `proton.epic`.
- **Результат и решение (S; риски: не пропустить обновление пути роутера — проверять маркер и строку `router=` в первых строках заглушки, иначе вызывать `epic-games-proton-hook apply`):** встроенная предпроверка на POSIX `sh` (`IFS= read -r`) без форков; если хоть один runtime требует установки/обновления заглушки — вызов `epic-games-proton-hook apply`.
- **Приёмка:** `tests/launch-test.sh` проверяет все 3 ветки (нет `runtime`, актуальные заглушки — 0 вызовов hook, устаревшая/отсутствующая заглушка — вызов hook); замер до/после зафиксирован; `shellcheck -s sh` чист.
- **Текущая запись:** статус `OPEN`; исполнитель: нет; решение: не начато; проверка: не запускалась; след. шаг: после `AUD-01`, `AUD-02`, `AUD-11` перепроверить остаточную стоимость и при целесообразности реализовать; неудачные попытки: нет.

---

### Гипотезы (`Аудит 2026-12-05`, не задачи плана до подтверждения)

| ID | Область | Суть гипотезы | Способ проверки |
| --- | --- | --- | --- |
| H-01 | Данные | `epic.rs:57` заменяет запись `installationId` целиком; частичная дельта-запись EGLv2 без `platform`/`artifactId`/`dir` скроет игру. | Изучить реальный `~/.local/share/com.epicgames.eglv2/installations.jsonl` после цикла установка → пауза → возобновление → проверка → обновление → удаление. |
| H-02 | Данные | `epic.rs:23`, `hook:16`, `.path:5` жёстко берут `~/.local/share/com.epicgames.eglv2`; при поддержке `XDG_DATA_HOME` в EGLv2 данные не найдутся. | Запустить `XDG_DATA_HOME=/tmp/egl-xdg-test /usr/bin/EpicGamesLauncher` и проверить расположение `com.epicgames.eglv2`. |
| H-03 | Данные / Арх. | Вызовы служебных глаголов (`getcompatpath`, `runinprefix`) со стороны EGLv2 могут преждевременно тратить `hint-shown`. | Проверить значения `verb=` в реальном `proton.log` при установке и первом запуске нескольких Windows-игр. |
| H-04 | Данные | При неатомарной распаковке runtime в EGLv2 `is_ready` (`version` + `proton`) может сработать до записи файла/`+x`. | Отследить скачивание нового runtime через `inotifywait -mr .../compat/runtime` или `strace -f -e trace=file`. |
| H-05 | Данные | В реальных `umu-database.csv` (GE/DW/CachyOS) возможны дубли `(STORE, CODENAME)` или иной регистр `STORE`. | Проверить актуальные `umu-database.csv` этих сборок на `NF != 7`, дубли `(STORE, CODENAME)` и регистр `STORE`. |
| H-06 | Производ. | `protons.rs:69-119` читает `libraryfolders.vdf` 3× и обходит `steamapps/common` до 6× без записи non-Proton в `seen`. | В снимке `git archive` в контейнере Fedora замерить `discover` + `strace -c` на синтетическом `$HOME` (симлинки Steam, 200 игр, 15 Proton) до/после `AUD-15`. |
| H-07 | Производ. | `epic::catalog_titles` строит полный `serde_json::Value` DOM на весь `catalog-cache.json` даже при 0 установленных игр. | В снимке сгенерировать `catalog-cache.json` 1 / 5 / 20 МБ и замерить wall-time + Max RSS (`/usr/bin/time -v`) на 0 / 5 / 30 играх; при значимости перейти на потоковый `Visitor`. |
| H-08 | Производ. | Синхронный `build_page()` блокирует UI-поток GTK, а `games_group` пересоздаёт модели `O(G×P)`. | Замерить time-to-first-present и Refresh под `xvfb-run` на профиле с 20–50 играми и 15 Proton (после `AUD-01`, `AUD-13`, `AUD-15`, `AUD-24`). |
| H-09 | Производ. / Тесты | Отключение LTO для тестов может пересобирать граф зависимостей (`embed-bitcode`); `rpm2cpio > payload.cpio` (~1 с из 10 с `verify-package.sh`) пишет 320 МиБ на диск. | В контейнере Fedora сравнить `real` для `cargo test --release` vs `lto = "thin"` + `-Cdebuginfo=0`, и `rpm2cpio > payload.cpio` vs потоковый `bsdtar`. |
| H-10 | Доставка | Имя артефакта `epic-games-fedora-rpm-${{ github.run_id }}` без `run_attempt`/`overwrite: true` может дать `409 Conflict` на Re-run; поведение `gh release view` при >1 draft на один тег. | (а) «Re-run all jobs» на `package.yml` в тестовом прогоне/форке; (б) 2 draft-релиза с одним `tag_name` в тестовом репо и команды `release.yml:71-75,152`. |
| H-11 | Доставка / Безоп. | `stable-target.json` проверен (хеша нет), но не проверены ELF-секции `.sha256_sig`/`.sig_key` AppImage, CVE в `Cargo.lock`, `RELRO`/`BIND_NOW` `epic-games-proton` и OpenSSL `EpicGamesLauncher`. | Выполнить `readelf -S EpicGamesLauncher-x86_64.AppImage`, `cargo audit` по `proton-gui/Cargo.lock`, `readelf -lW -d` на собранном `epic-games-proton`. |
| H-12 | Тесты | Достаточно ли `xvfb-run -a` для `tests/tray-shim-check.sh` в чистом контейнере Fedora без сессионного D-Bus. | Запустить `xvfb-run -a tests/tray-shim-check.sh` в чистом контейнере Fedora и проверить необходимость `dbus-run-session`. |
| H-13 | Арх. / Док. | Переиспользует ли Tauri `GtkMenu` с очисткой детей; наследуют ли внешние процессы (браузер) `LD_LIBRARY_PATH` трея; нужно ли примечание для стокового GNOME без AppIndicator. | На живом `EpicGamesLauncher` залогировать адреса `GtkMenu`, проверить `/proc/<pid>/environ` и `/proc/<pid>/maps` браузера (`xdg-open`) и поведение иконки в стоковом GNOME. |
