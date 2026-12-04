# План проекта `epic-games-fedora`

Трекер: https://github.com/snaplyze/epic-games-fedora/issues
Сверка с трекером: 2026-12-05T00:33:16+03:00 (веха «Аудит 2026-12-05», https://github.com/snaplyze/epic-games-fedora/milestone/1)

---

## Аудит 2026-12-05

- **Дата аудита:** `2026-12-05`
- **Исходный коммит:** `b3d6e54bb086da58d2e493c66116d4a943fb6ce8` (`main`)
- **Видимость репозитория и трекера:** публичные (`snaplyze/epic-games-fedora`, GitHub Issues). В соответствии с правилом 14 подробности неустранённых уязвимостей безопасности не публикуются в этом плане, трекере и PR — они переданы владельцу в итоге аудита. В план ниже включены только дефекты корректности, надёжности, производительности, тестов, доставки, документации и нераскрывающие эксплуатацию задачи харденинга.
- **Веха трекера:** `Аудит 2026-12-05`
- **Охват:** все 7 областей (архитектура, безопасность, данные, производительность, тесты, сборка и доставка, документация).
  - **Назначение и пользователи:** неофициальный RPM-пакет `epic-games-launcher` (`x86_64`) для Fedora Linux на базе официального AppImage Epic Games Launcher с почасовым автообновлением из GitHub Releases, окном выбора Proton (`epic-games-proton`, Rust / GTK 4 / libadwaita) и подменной библиотекой трея (`tray/epic-games-tray.c`, C / GTK 3).
  - **Ключевые сценарии:** установка/обновление/удаление RPM (`%post`/`%preun`/`%postun`), запуск лаунчера и URI `com.epicgames.launcher://` через `epic-games-launch`, перехват Proton runtime (`epic-games-proton-hook` + user systemd `.path`), маршрутизация запуска игр и `protonfixes` (`epic-games-proton-router` + `proton.conf` + `umu-database.csv`), выбор Proton в GUI и диагностика (`epic-games-proton --list`), подмена меню трея (`tray/epic-games-tray.c`), сборка/проверка/публикация релизов в CI (`package.yml`, `release.yml`), почасовое автообновление (`epic-games-update`).
  - **Проверенные команды (в неизменяемом снимке `git archive b3d6e54` и по логу CI `47422096789`):** `shellcheck` (`bash` + `sh`), `desktop-file-validate`, `tests/proton-hook-test.sh` (`real 7.593s`, `user 0.138s`, `sys 0.286s`), `systemd-analyze verify`, замеры `epic-games-proton-router` и `epic-games-proton-hook`, `rpm --eval`, CI `Package` (`Lint scripts` 11 с, `Resolve current Fedora` 7 с, `RPM / Fedora 45` 5 м 27 с: `Install Fedora build tools` 28 с, `Build RPM` 256 с = 1 с AppImage + 7 с source-archive + 102 с `%build` Rust + 28 с `%check` [20.56 с `cargo test --release` при 0.00 с самих 8 тестов + ~7 с shell-тест] + 116 с упаковка/сжатие RPM, `Verify package` 10 с [8.9 с `rpmlint`], `Install on clean Fedora` 8 с, `Upload RPM` 5 с).

### Статус областей аудита

| Область | Статус | Комментарий / непройденное и причина |
| --- | --- | --- |
| Архитектура | **проверено** | Шаги 3 и 5 пройдены по всем компонентам (`libexec/`, `tray/`, `proton-gui/`, `data/`, `spec`). Поведение проприетарного `EpicGamesLauncher` в живой среде (служебные глаголы, переиспользование `GtkMenu`) вынесено в гипотезы `H-03`, `H-13`. |
| Безопасность | **проверено** | Шаги 3, 5 и 7 пройдены по всем компонентам, workflows и настройкам репозитория через GitHub API. Неустранённые уязвимости, не подлежащие публичному раскрытию по правилу 14, переданы владельцу в итоге; проверки `cargo audit` и ELF-секций AppImage — в гипотезе `H-11`. |
| Данные | **проверено** | Шаги 3 и 5 пройдены по всем потокам данных (`proton.conf`, `installations.jsonl`, `catalog-cache.json`, VDF, `version`, `umu-database.csv`, `proton.log`, `hint-shown`, `SHA256SUMS`); ключевые дефекты воспроизведены в снимке. Поведение EGLv2 — в гипотезах `H-01`..`H-05`. |
| Производительность | **частично** | Шаги 3 и 4 пройдены с замерами в снимке для `epic-games-proton-router`, `epic-games-proton-hook`, `tests/proton-hook-test.sh` и по логам CI `47422096789` для `Package`/`Build RPM`. **Не пройдено:** замеры Rust GUI (`protons::discover`, `epic::catalog_titles`, `build_page`, `games_group`) и `bsdtar` vs `rpm2cpio` в `verify-package.sh` — на хосте отсутствуют `cargo`/`rustc`/`gtk4-devel`/`libadwaita-devel`/`rpmbuild`; оформлено гипотезами `H-06`..`H-09` со способом замера. |
| Тесты | **проверено** | Шаг 6 пройден по всем shell-/Rust-тестам, `verify-package.sh` и `package.yml`; `tests/proton-hook-test.sh` замерен в снимке. Headless-прогон `tests/tray-shim-check.sh` под `xvfb-run` и влияние `embed-bitcode` в Fedora-контейнере — в гипотезах `H-09`, `H-12`. |
| Сборка и доставка | **проверено** | Шаг 7 пройден по `package.yml`, `release.yml`, `spec`, `rpmlintrc`, `packaging/scripts/*`, `tray/build.sh`, GitHub API (0 self-hosted раннеров, все 5 джобов на hosted `ubuntu-24.04`, все 6 actions запинены по 40-hex SHA, `persist-credentials: false`, `pull_request` без `pull_request_target`) и логу CI `47422096789`. Проверка `409 Conflict` на `Re-run all jobs` — в гипотезе `H-10`. |
| Документация | **проверено** | Шаг 8 пройден по `README.md`, `AGENTS.md`, `LICENSE`, `spec`, `rpmlintrc`, desktop/systemd-файлам и комментариям кода. Подтверждённые неточности `README.md` исправлены сразу (см. ниже); расхождения в `AGENTS.md` и спорные пункты оформлены задачами `AUD-18`, `AUD-21`, `AUD-23`. |

### Разграничение результатов аудита

- **Продукт проверен (неизменяемый снимок `b3d6e54` + CI `47422096789`):** `shellcheck` (`bash`/`sh`), `desktop-file-validate`, `tests/proton-hook-test.sh`, `systemd-analyze verify`, воспроизведение дефектов CSV/CRLF/`proton.conf`/`rpm.ver`, замеры `router`/`hook`/тестов, анализ логов и таймингов CI `Package`.
- **Описание исправлено сразу в `README.md` (поведение кода подтверждено как задуманное):** дополнены сборочные зависимости (`x86_64`, `systemd-rpm-macros`, `rust`, `binutils`, `gawk`, `git`, `tar`, `xz`, `rpmlint`, `cpio`, `shellcheck`), состав `%check` и команды локальных проверок; убран лишний `sudo` у `epic-games-update --check` и добавлена команда ручного обновления; указаны XDG-пути (`XDG_CONFIG_HOME`, `XDG_STATE_HOME`); уточнены фильтр Windows-игр и поиск Proton в Steam/`compatibilitytools.d`; дополнены разделы Diagnostics, Uninstall и триггеры Releases.
- **Учтено в плане:** 24 задачи (`AUD-01`..`AUD-24`, порядок выполнения по приоритетам `P1` → `P2` → `P3`) и 13 гипотез (`H-01`..`H-13`).

---

### Очередь задач плана (`Аудит 2026-12-05`)

#### Приоритет P1 (высокий ущерб)

##### AUD-01 — Сериализовать и сделать атомарной подмену `proton`/`proton.epic` в `epic-games-proton-hook`, устранить O(N)-форки и бесконечный `exec`-цикл
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#4](https://github.com/snaplyze/epic-games-fedora/issues/4)
- **Тип:** дефект / гонка / производительность (Архитектура, Безопасность, Данные, Производительность)
- **Приоритет:** `P1` — три независимых вызывающих узла запускают `apply` без блокировки; при гонке на новом runtime `proton.epic` может быть перезаписан заглушкой (вечный `exec`-цикл + рост `proton.log`, сохраняется даже после удаления пакета), а между `mv` и `write_stub` возникает окно `ENOENT`.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `libexec/epic-games-proton-hook:17,21-22,28-39,55-60,63-93,95-115,117-129` (`write_stub` с фиксированным `$1.epic-games-fedora-tmp`, `apply_dir` без `flock` делает `mv -f "$proton" "$original"` на `:89` до `write_stub` на `:91`, `is_ready` не проверяет `-x`, `cmd_apply --wait` повторяет `apply_dir` по готовым runtime каждые 5 с до 900 с); конкурентные вызовы: `data/systemd/user/epic-games-fedora-proton-hook.service:6`, `libexec/epic-games-launch:6`, `proton-gui/src/epic.rs:156`; `libexec/epic-games-proton-router:103-107` (нет защиты от рекурсии); замеры в снимке (`1/5/20/50` runtimes): initial `13.00 / 44.04 / 158.00 / 376.20 ms`, idempotent `10.18 / 29.73 / 92.30 / 225.71 ms` (~4.4 ms/runtime из-за 4 форков на runtime).
- **Влияние:** необратимая порча оригинального `proton.epic` при конкурентном запуске, временные `ENOENT` при старте игры, 100% CPU и заполнение диска при рекурсии, 15-минутное удержание сервиса на брошенном каталоге и линейный рост задержки от числа runtime.
- **Результат:** `epic-games-proton-hook` сериализован через `flock`, никогда не удаляет `$dir/proton` до атомарной замены, устойчив к оборванным миграциям и симлинкам, роутер защищён от самовызова, а idempotent `apply` не порождает лишние подпроцессы на каждый runtime.
- **Решение:**
  1. Сериализовать `apply`/`status` через `flock` по lock-файлу в `${XDG_RUNTIME_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/epic-games-fedora}/proton-hook.lock` (в `--wait` отпускать lock на время `sleep`).
  2. Убрать окно `ENOENT` и фиксированный `.epic-games-fedora-tmp`: отклонять симлинки (`-L`), копировать оригинал во временный файл `mktemp "$dir/.proton.epic.XXXXXX"` с проверкой `!has_marker`, атомарно переименовывать в `proton.epic`, затем создавать заглушку через `mktemp` + `chmod 0755` и атомарно заменять `proton` через `mv -f`; восстанавливать оборванное состояние (`version` + `proton.epic` без `proton`); в `is_ready` и `status` требовать `-f && -x` и `!has_marker proton.epic`.
  3. В `epic-games-proton-router` добавить переменную-охранник `EPIC_GAMES_PROTON_ROUTER_ACTIVE=1` (при повторном входе логировать ошибку и завершаться с ненулевым кодом).
  4. В `epic-games-proton-hook` убрать O(N)-форки (`basename`, `grep`, `cat`, `$(stub_text)`) через предвычисленный `expected_stub` и встроенный bash-цикл, в `--wait` запоминать уже готовые каталоги и использовать backoff (`0.2s → 0.5s → 1s → 2s → 5s`) с отсечкой зависших неполных каталогов.
  - **Трудоёмкость:** M. **Риски:** добавить `/usr/bin/flock` (или `util-linux-core`) в `Requires` `spec`; сохранить совместимость с `shellcheck -s bash` и тестами `tests/proton-hook-test.sh`.
- **Приёмка:** 10 параллельных `epic-games-proton-hook apply` на свежем runtime завершаются с кодом 0 без порчи `proton.epic`; оборванное состояние (`version` + `proton.epic` без `proton`) восстанавливается; при заглушке в `proton.epic` `status` не показывает `active`, а роутер завершается за 1 шаг без рекурсии; медиана idempotent `apply` на 50 runtimes <15 ms (было 225.7 ms).
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — взять в работу первым в P1; неудачные попытки — нет.

##### AUD-02 — Активировать `epic-games-fedora-proton-hook.path` в текущей пользовательской сессии после установки и останавливать `.service` при удалении
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#5](https://github.com/snaplyze/epic-games-fedora/issues/5)
- **Тип:** дефект жизненного цикла (Архитектура, Данные, Сборка и доставка)
- **Приоритет:** `P1` — ломает базовый пользовательский сценарий первой сессии после `dnf install`: пользовательский `.path`-юнит включается через `--global preset`, но не стартует в уже активной сессии до перелогина, а при удалении пакета активный `apply --wait` (до 900 с) не останавливается.
- **Уверенность:** высокая
- **Зависимости:** `AUD-01` (желательно)
- **Доказательство:** коммит `b3d6e54`; `packaging/rpm/epic-games-launcher.spec:150-160` (`systemctl --global preset` создаёт symlink, но не запускает `.path` в текущей сессии), `:164,169` (`%systemd_user_preun`/`%systemd_user_postun` указывают только `.path` без `.service`); `libexec/epic-games-launch:1-12` (не запускает `.path`-юнит); `data/systemd/user/epic-games-fedora-proton-hook.path:5` (нерекурсивный `PathChanged=` не ловит in-place перезапись внутри существующего `runtime/<ver>/`).
- **Влияние:** в первой сессии после установки RPM выбор Proton не подключается после скачивания runtime до перезапуска лаунчера/перелогина; при автозапуске Epic + in-place обновлении runtime заглушка не восстанавливается; при `dnf remove` фоновый `apply --wait` может висеть до 15 минут.
- **Результат:** запуск лаунчера из `epic-games-launch` активирует `epic-games-fedora-proton-hook.path` в текущей сессии (уважая ручной `disable`), при `dnf remove` останавливается также `.service`, а ограничение in-place/автозапуска закрыто или явно задокументировано.
- **Решение:** в `libexec/epic-games-launch` (POSIX `sh`) мягко проверять `systemctl --user is-enabled -q epic-games-fedora-proton-hook.path` и запускать его, если не активен (не мешая старту лаунчера при ошибке); добавить `epic-games-fedora-proton-hook.service` в `%systemd_user_preun` и `%systemd_user_postun`; для автозапуска и in-place обновлений runtime либо добавить лёгкую периодическую проверку, либо явно отразить поведение автозапуска в `README.md`.
  - **Трудоёмкость:** S. **Риски:** низкие (уважать ручной `systemctl --user disable`, сохранить совместимость с `shellcheck -s sh` и без-systemd окружениями).
- **Приёмка:** в пользовательской сессии сразу после установки RPM запуск `epic-games-launch` переводит `epic-games-fedora-proton-hook.path` в `active (waiting)`, не включая его после явного `systemctl --user disable`; при удалении пакета активный `epic-games-fedora-proton-hook.service` останавливается.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать после `AUD-01`; неудачные попытки — нет.

##### AUD-03 — Исправить разбор `umu-database.csv` (RFC 4180 CSV с запятыми в кавычках и CRLF) в `epic-games-proton-router`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#6](https://github.com/snaplyze/epic-games-fedora/issues/6)
- **Тип:** дефект парсинга внешних данных (Данные, Архитектура, Производительность)
- **Приоритет:** `P1` — 100% воспроизводимый отказ `protonfixes` для любой EGS-игры с запятой в названии (например, `"Warhammer 40,000: ..."`, `"Alan Wake, Remastered"`): `UMU_ID` молча откатывается на `umu-default`.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `libexec/epic-games-proton-router:111-117` (`awk -F, -v app="$app_name" '$2 == "egs" && $3 == app { print $4; exit }'`); воспроизведение в снимке на `"Alan Wake, Remastered",egs,app_comma,umu-999999,,,` дало `UMU_ID=umu-default|STORE=egs`; дополнительно `-v` интерпретирует backslash-escape, а CRLF в 4-колоночной строке оставляет `\r` в `UMU_ID`.
- **Влияние:** для игр с запятой в названии (или с кавычками/CRLF в базе) в DW-Proton, GE-Proton и Proton-CachyOS не применяются игровые `protonfixes`.
- **Результат:** `epic-games-proton-router` корректно парсит RFC 4180 CSV (включая кавычки `""`, запятые в полях и CRLF), передаёт `app_name` без `-v`-экранирования и быстро отбрасывает несовпадающие строки.
- **Решение:** заменить `awk -F,` на разбор первых 4 полей RFC 4180 CSV в `awk` (через `FPAT` или state-machine с поддержкой `""`, `sub(/\r$/, "")`, передачей `app_name` через `ENVIRON["app_name"]` и короткозамкнутым префильтром `index($0, app)` до разбора полей); при нечитаемом `umu-database.csv` писать предупреждение в `proton.log`.
  - **Трудоёмкость:** S. **Риски:** низкие (проверить `shellcheck -s sh` и переносимость с `gawk` из `Requires`).
- **Приёмка:** в `tests/proton-hook-test.sh` проходят кейсы: запятая в кавычках в `TITLE`, экранированные кавычки `""`, поля `"egs"`/`"<app>"` в кавычках, 4-колоночная строка с CRLF без `\r` в `UMU_ID`, фоллбэк `umu-default` при отсутствии записи и сохранение заранее заданного `UMU_ID`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — взять в работу в рамках P1; неудачные попытки — нет.

##### AUD-04 — Поддержать несколько активных стабильных версий Fedora в релизах и проверять совпадение версии Fedora в `epic-games-update`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#7](https://github.com/snaplyze/epic-games-fedora/issues/7)
- **Тип:** архитектурный дефект доставки / совместимость ABI (Сборка и доставка, Архитектура)
- **Приоритет:** `P1` — при выходе Fedora `N+1` релизный пайплайн переходит на единственную сборку `.fc<N+1>`, а `epic-games-update` считает `.fc<N+1> > .fc<N>` и пытается ставить пакет от Fedora `N+1` пользователям поддерживаемой Fedora `N`.
- **Уверенность:** высокая
- **Зависимости:** `AUD-06` (тесты `epic-games-update`)
- **Доказательство:** коммит `b3d6e54`; `.github/workflows/package.yml:62-77,100-101` (`max | tostring`, один контейнер); `.github/workflows/release.yml:67-68,122,174-180` (один RPM в `--latest` и однострочный `SHA256SUMS`); `libexec/epic-games-update:16,40-42,66-85,101` (`if ((${#rpm_lines[@]} != 1))`, отсутствие проверки `fc<VERSION_ID>`); проверка на хосте: `rpm.ver('0.128.0-2.git2056f81.fc45') > rpm.ver('0.128.0-2.git2056f81.fc44')` возвращает `1`.
- **Влияние:** каждые ~6 месяцев при выходе новой Fedora автообновления у пользователей предыдущей поддерживаемой Fedora (окно поддержки ~6–7 мес.) пытаются поставить чужой `.fc<N+1>` RPM (риск несовместимости ABI/SONAME GTK4/libadwaita/glibc), а при смене Fedora без новой версии Epic релиз под свежую Fedora не выходит, пока не изменится тег.
- **Результат:** релизы собираются и доставляются раздельно для активных стабильных релизов Fedora (`N` и `N-1`), а `epic-games-update` устанавливает только пакет своей версии Fedora.
- **Решение:** перейти либо на DNF-репозиторий со структурой `fedora/$releasever/$basearch/`, либо на двухэтапную миграцию в GitHub Releases: (1) научить `epic-games-update` читать `SHA256SUMS.fc<VERSION_ID>` (с проверкой `.fc<VERSION_ID>.x86_64.rpm` и отказом ставить чужую Fedora) с fallback на `SHA256SUMS`; (2) перевести `package.yml`/`release.yml` на матрицу активных стабильных версий Fedora из `releases.json`.
  - **Трудоёмкость:** L. **Риски:** требуется обратная совместимость для уже установленных клиентов, ожидающих ровно одну строку в `SHA256SUMS`; матрица увеличит время CI (компенсируется `AUD-09`).
- **Приёмка:** CI собирает и проверяет RPM для активных стабильных версий Fedora (`N`, `N-1`); `epic-games-update` на Fedora `N-1` выбирает строго `.fc<N-1>.x86_64.rpm` и отклоняет пакет для `.fc<N>`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — после `AUD-06` и `AUD-09` согласовать выбор (DNF-репозиторий vs per-Fedora `SHA256SUMS`) и реализовать; неудачные попытки — нет.

##### AUD-05 — Вынести шаг CI «Install on clean Fedora» в отдельный чистый контейнер без сборочных пакетов
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#8](https://github.com/snaplyze/epic-games-fedora/issues/8)
- **Тип:** дефект верификации CI (Сборка и доставка)
- **Приоритет:** `P1` — проверка установки и `ldd` выполняется в том же сборочном контейнере, где уже установлены 23 `BuildRequires`/`-devel`-пакета, поэтому пропущенные runtime-зависимости `Requires:` не обнаруживаются в CI.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `.github/workflows/package.yml:95-133,165-176` (`Install Fedora build tools` и `Install on clean Fedora` — шаги одного и того же job `rpm` в одном контейнере); при этом `README.md:177` (`:146` в `b3d6e54`) и `AGENTS.md:12` описывают установку в «чистой Fedora».
- **Влияние:** удаление или пропуск критичной runtime-зависимости (например, `libayatana-appindicator-gtk3`, `curl`, `gawk`, `grep`) пройдёт зелёный CI и сломает пакет у пользователей.
- **Результат:** проверка установки RPM выполняется в изолированном job на чистом образе Fedora без установленных сборочных пакетов.
- **Решение:** вынести шаг `Install on clean Fedora` в отдельный job `install-test` (`needs: [fedora-release, rpm]`, `container: ${{ needs.fedora-release.outputs.image }}`), скачивающий RPM через `actions/download-artifact` и выполняющий `dnf install -y`, `rpm -V`, `ldd` по всем 4 ELF-файлам (`EpicGamesLauncher`, `epic-games-proton`, `libEOSSDK-Linux-Shipping.so`, `libayatana-appindicator3.so.1`), `systemd-analyze verify`, проверку вывода `/usr/bin/epic-games-proton --list` и `dnf remove -y epic-games-launcher`.
  - **Трудоёмкость:** S. **Риски:** +1–2 мин к полному прогону CI (перекрывается оптимизациями `AUD-09`).
- **Приёмка:** `install-test` работает в чистом контейнере Fedora без шага `Install Fedora build tools`; все 4 ELF без `not found` в `ldd`, `rpm -V` и `dnf remove` проходят успешно.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать в `package.yml`; неудачные попытки — нет.

##### AUD-06 — Добавить автономный набор тестов `tests/update-test.sh` для `libexec/epic-games-update` и исправить обработку дублей `rpm -q` и CRLF в `SHA256SUMS`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#9](https://github.com/snaplyze/epic-games-fedora/issues/9)
- **Тип:** пробел покрытия / дефект обработки данных (Тесты, Данные, Сборка и доставка)
- **Приоритет:** `P1` — `libexec/epic-games-update` отвечает за автоматическую доставку всех обновлений (регрессия в нём лишает пользователей удалённых исправлений), но сейчас не имеет ни одного теста; дополнительно подтверждены дефекты парсинга CRLF в `SHA256SUMS` и склейки нескольких записей `rpm -q` без `\n`.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `libexec/epic-games-update:1-102` (0 упоминаний в `tests/`, `spec:%check:144-148`, `package.yml`); `:44` (`rpm -q --qf '%{VERSION}-%{RELEASE}'` без `\n` склеивает дубли в rpmdb в одну строку, проходящую `evr_pattern`); `:66-76` (`awk` на `SHA256SUMS` с CRLF даёт 0 совпадений и ломает автообновление).
- **Влияние:** любая регрессия в `epic-games-update` попадёт в релиз незамеченной; дубль пакета в rpmdb или CRLF в `SHA256SUMS` ломает автообновление.
- **Результат:** `epic-games-update` корректно обрабатывает многострочный вывод `rpm -q` и CRLF в `SHA256SUMS`, а все его ветки покрыты быстрым офлайн-тестом `tests/update-test.sh`, включённым в `%check` и `shellcheck`.
- **Решение:**
  1. В `libexec/epic-games-update`: читать `rpm -q --qf '%{VERSION}-%{RELEASE}\n'` в массив (требуя 1 запись) и снимать `\r` в `awk` на `SHA256SUMS` (с поддержкой регистра hex `[0-9a-fA-F]{64}`).
  2. Добавить `tests/update-test.sh` с поддельными `curl`/`dnf`/`rpm` (делегируя `rpm --eval` настоящему `rpm`), покрыв `--check`, неверный флаг, неподставленный `@UPDATE_REPO@`, HTTP `200`/`404`/5xx, 0 и 2 строки в `SHA256SUMS`, пути со `/`, CRLF, невалидный хеш, сравнения EVR `<`/`==`/`>`, ошибку `sha256sum`, `checksig`, несовпадение `%{NAME}` и проверку, что `dnf` вызывается ровно в валидном случае обновления. Подключить в `spec:%check` и `package.yml` (`shellcheck`).
  - **Трудоёмкость:** M. **Риски:** минимальные (без сети и `root`).
- **Приёмка:** `tests/update-test.sh` проходит локально и в `%check` за <1 с, проходит `shellcheck -s bash`, а все перечисленные позитивные/негативные ветки и CRLF/дубли `rpm -q` подтверждены тестами.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать `tests/update-test.sh` и правки `epic-games-update`; неудачные попытки — нет.

##### AUD-07 — Исправить ложноположительный тест, гонки и 94.4% простоя `sleep` в `tests/proton-hook-test.sh`, изолировать тесты `proton-gui/src/protons.rs` от хоста и консолидировать `check()`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#10](https://github.com/snaplyze/epic-games-fedora/issues/10)
- **Тип:** хрупкость тестов / ложноположительный тест / производительность тестов (Тесты, Производительность)
- **Приоритет:** `P1` — тест критичного инварианта безопасного отката («без роутера запускается `proton.epic`») сейчас проходит ложноположительно, unit-тесты `protons.rs` падают на любой машине с системным Proton, а `proton-hook-test.sh` тратит 7.17 с из 7.59 с в `sleep`.
- **Уверенность:** высокая
- **Зависимости:** `AUD-01` (для backoff/шага `--wait`)
- **Доказательство:** коммит `b3d6e54`; `tests/proton-hook-test.sh:113-120` (`rm -f "$conf"` до `sed -i "s|^router='.*'$|..."` — если `sed` ничего не заменит при смене формата заглушки, тест `:118` всё равно пройдёт); `:133-135,157,168` (`sleep 2` + `wait_step_seconds=5` + 2× `sleep 1` → замер в снимке: `real 7.593s`, `user 0.138s`, `sys 0.286s`, 94.4% простоя); `:25,139-146,162` (гонка `wait_for_file` при дозаписи `notify.log` и осиротевшие фоновые процессы `setsid`); `proton-gui/src/protons.rs:94-95,129-135,157-159,184-185,200` (`search_dirs` безусловно читает `/usr/share/steam/compatibilitytools.d` хоста, а `temp_dir` без RAII оставляет мусор в `/tmp` при panic); дубль `check()` в `tests/proton-hook-test.sh:40-50` и `tests/tray-shim-check.sh:72-80`.
- **Влияние:** регрессия отката при удалении пакета может остаться незамеченной; `cargo test` ломается на машинах разработчиков с системным Proton; тесты флакают под нагрузкой и замедляют каждую локальную итерацию и `%check`.
- **Результат:** `tests/proton-hook-test.sh` изолирован по сценариям, проверяет поведение отката без `sed` по внутренностям заглушки, проходит за <0.5 с без `sleep 1`/`sleep 2` и без осиротевших процессов; тесты `protons.rs` полностью изолированы от хоста и чистят `/tmp` через RAII; общая функция `check()` вынесена в `tests/lib.sh`.
- **Решение:**
  1. Тест удаления роутера: копировать `hook`+`router` во временный каталог, задать `default=$dw` в `$conf`, удалить копию роутера и проверить откат на `epic-ge-new`, затем восстановить через настоящий `$hook apply` и проверить возврат на `dw` — без `sed`/`grep` по тексту заглушки.
  2. Убрать `sleep 1` x2 с помощью синхронного враппера `setsid` в `$fake_bin` для негативных проверок подсказки, писать `notify.log` атомарно (tmp + `mv`), дожидаться завершения фонового процесса и убивать дочерние процессы в `trap`; использовать быстрый шаг ожидания `--wait` из `AUD-01`.
  3. В `protons.rs`: выделить `discover_in` / `search_dirs_with_system(home, system_dirs)` для изоляции от `/usr/share/steam/compatibilitytools.d` и заменить `temp_dir` на RAII-структуру `TempDir` с `AtomicUsize` + `Drop`.
  4. Вынести общую обвязку `check()` в `tests/lib.sh` (учесть `# shellcheck source=...`).
  - **Трудоёмкость:** M. **Риски:** низкие (проверить `shellcheck -s bash tests/*.sh`).
- **Приёмка:** `time tests/proton-hook-test.sh` ускоряется с `7.59s` до `<0.5s` и падает при преднамеренной поломке отката `proton.epic`; `cargo test` в `proton-gui` проходит при наличии файлов в `/usr/share/steam/compatibilitytools.d` и не оставляет каталогов в `/tmp` при panic.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать после `AUD-01`; неудачные попытки — нет.

##### AUD-08 — Стабилизировать `tests/tray-shim-check.sh`, расширить покрытие трея и запустить его в CI под `xvfb-run`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#11](https://github.com/snaplyze/epic-games-fedora/issues/11)
- **Тип:** пробел покрытия / хрупкость теста (Тесты)
- **Приоритет:** `P1` — C-библиотека `tray/epic-games-tray.c` загружается в `EpicGamesLauncher` через `LD_LIBRARY_PATH` у каждого пользователя, но её рантайм-поведение вообще не проверяется в CI, а ручной скрипт хрупок и пропускает ключевые инварианты.
- **Уверенность:** высокая
- **Зависимости:** `AUD-11` (желательно для новых кейсов `ITEM_KEY` и очистки `LD_LIBRARY_PATH`)
- **Доказательство:** коммит `b3d6e54`; `tests/tray-shim-check.sh:2-4,52-63,82-94` (не запускается в CI/`%check`; на `:94` захардкожен `/usr/lib64/libayatana-appindicator3.so.1.0.0`; `2>/dev/null` скрывает ошибки `gtk_init`/`dlopen`/`dlsym`/`g_warning`; не проверяются `app_indicator_get_menu`, передача нового `GtkMenu`, `NULL`, пересборка детей того же `GtkMenu`, активация `open_chooser` и очистка `LD_LIBRARY_PATH`).
- **Влияние:** регрессии в `real_set_menu`, очистке `LD_LIBRARY_PATH` или при минорном обновлении `libayatana-appindicator-gtk3` обнаруживаются только вручную на рабочем столе.
- **Результат:** `tests/tray-shim-check.sh` стабильно работает и на живом столе, и в headless-контейнере CI (`xvfb-run`), проверяет все контракты `tray/epic-games-tray.c` и не зависит от минорной версии `.so`.
- **Решение:** заменить жёсткий `.so.1.0.0` на `$(readlink -f /usr/lib64/libayatana-appindicator3.so.1)`; сохранять `stderr` в файл и выводить при ошибке/наличии `epic-games-fedora:`; расширить `probe.c` проверками `app_indicator_get_menu`, нового `GtkMenu`, `NULL`, очистки детей меню, приоритета локалей и активации `open_chooser` с проверкой `LD_LIBRARY_PATH`; добавить автоподъём `xvfb-run -a` (при необходимости `dbus-run-session`, см. `H-12`) при отсутствии `DISPLAY`/`WAYLAND_DISPLAY` и включить шаг в `.github/workflows/package.yml`.
  - **Трудоёмкость:** M. **Риски:** проверить поведение `libayatana-appindicator3` без сессионного D-Bus в контейнере Fedora (`H-12`).
- **Приёмка:** `tests/tray-shim-check.sh` зелёный в CI под `xvfb-run` и на живом десктопе, покрывает все перечисленные кейсы и не содержит захардкоженного `.so.1.0.0`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — проверить `H-12` и реализовать вместе с/после `AUD-11`; неудачные попытки — нет.

##### AUD-09 — Сократить стоимость CI `Package`: пропуск сборки на doc-only PR, убрать дублирующий прогон при релизе, ускорить `Build RPM` и вынести быстрые проверки в раннюю джобу
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#12](https://github.com/snaplyze/epic-games-fedora/issues/12)
- **Тип:** производительность и стоимость CI/сборки (Производительность, Сборка и доставка, Тесты)
- **Приоритет:** `P1` — каждый doc-only PR тратит ~11 мин CI (~5м45с на PR + ~5м30с на push в `main`), коммит с `packaging/RELEASE` запускает полную сборку дважды параллельно, а в самом `Build RPM` (256 с) 93% времени уходит на сжатие RPM (116 с), однопоточный fat-LTO `%build` с отбрасываемым `-Cdebuginfo=2` (102 с) и повторный LTO в `cargo test --release` (20.56 с ради 0.00 с тестов).
- **Уверенность:** высокая
- **Зависимости:** `AUD-06`, `AUD-07` (для включения быстрых тестов в раннюю джобу)
- **Доказательство:** коммит `b3d6e54`; `.github/workflows/package.yml:4-21,27-45,80,95-152`, `.github/workflows/release.yml:11-15,87-93`, `proton-gui/Cargo.toml:14-17` (`codegen-units = 1`, `lto = true`, `strip = "symbols"`), `packaging/rpm/epic-games-launcher.spec:14-17,93-96,147`, `packaging/scripts/create-source-archive.sh:30,41-43`; фактические замеры CI `Package` run `47422096789` (doc-only PR `#2`): `Lint scripts` 11 с, `Resolve current Fedora` 7 с, `RPM / Fedora 45` 5 м 27 с (`Install Fedora build tools` 28 с, `Build RPM` 256 с = 1 с AppImage + 7 с `create-source-archive` + 102 с `%build` + 28 с `%check` [20.56 с сборка `cargo test --release`, 0.00 с прогон] + 116 с `rpmbuild` payload compression).
- **Влияние:** задержка обратной связи на PR 5–6 минут даже при ошибке в скриптах/документации и многократный лишний расход минут GitHub Actions.
- **Результат:** doc-only PR проходят за <20 с без сборки RPM; push с `packaging/RELEASE` собирает RPM 1 раз; быстрые shell/desktop-проверки падают за <15 с; время `Build RPM` существенно сокращено без потери инварианта `--offline --locked` и чистого дерева.
- **Решение (сначала убрать лишнюю работу, затем кеш/параллелизм):**
  1. Добавить в `package.yml` классификацию изменённых путей (пропуск `fedora-release`/`rpm` на изменениях только `AGENTS.md`, `docs/**`, сохраняя безусловный запуск для `workflow_call`/`workflow_dispatch` и не ломая required checks), и исключить дубль `Package` + `Release` при push в `main`, затрагивающем только `packaging/RELEASE`.
  2. Вынести быстрые проверки (`shellcheck`, `desktop-file-validate`, `tests/proton-hook-test.sh`, `tests/update-test.sh`) в раннюю джобу `lint`/`fast-checks` (оставив их и в `%check`).
  3. Убрать лишнюю работу в `Build RPM`: отключить `-Cdebuginfo=2` для `epic-games-proton` (раз `debug_package %{nil}` и `install -s`), оценить переход `lto = true` → `lto = "thin"` и исключение повторного LTO в `%check` (с замером `H-09`), включить `XZ_OPT="-T0"` в `create-source-archive.sh` и оценить оптимальный уровень/многопоточность zstd-сжатия RPM payload (`%_binary_payload`) для 320 MiB уже сжатых бинарников Epic (116 с!).
  4. Добавить `actions/cache` для `~/.cargo` (по `Cargo.lock`) и `SOURCES/EpicGamesLauncher-x86_64.AppImage` (по версии из `stable-target.json`), а digest Fedora в `fedora-release` получать без полного `docker pull` (например, через OCI registry API / `skopeo`).
  - **Трудоёмкость:** M. **Риски:** проверить, что `README.md`/`LICENSE` (входят в `%files`) не удалены; проверить размер итогового RPM при настройке `%_binary_payload`; соблюсти `--offline --locked` внутри `rpmbuild`.
- **Приёмка:** сравнение таймингов CI до/после на одинаковом коммите и версии Fedora/Epic: doc-only PR <20 с; bump `packaging/RELEASE` запускает 1 сборку RPM; быстрые тесты падают за <15 с; `Build RPM` заметно быстрее 256 с с публикацией таблицы до/после.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — замерить варианты `H-09` и реализовать в `package.yml`/`spec`/`Cargo.toml`; неудачные попытки — нет.

---

#### Приоритет P2 (обычный)

##### AUD-10 — Выровнять контракт `proton.conf` (CRLF, пустые значения, XDG, защита от инъекции строк), сделать `ProtonConfig::save` атомарным с `create_new`/`fsync` и запретить тихую перезапись при ошибке чтения
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#13](https://github.com/snaplyze/epic-games-fedora/issues/13)
- **Тип:** нарушение контракта / потеря данных / харденинг (Данные, Архитектура, Безопасность, Тесты)
- **Приоритет:** `P2` — при CRLF или `key=` GUI и роутер читают `proton.conf` по-разному; невалидированные `artifactId`/пути допускают инъекцию строк в конфиг; ошибка чтения в GUI приводит к тихому сбросу и перезаписи всех настроек игр на первом клике; `conf.tmp` не защищён от симлинков и потери питания (`fsync`).
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `proton-gui/src/config.rs:32,39,46-57,63-95`, `proton-gui/src/main.rs:66,138,257-273,482-488`, `proton-gui/src/epic.rs:65-90`, `proton-gui/src/protons.rs:50-67`, `libexec/epic-games-proton-router:17-18,70-86`; воспроизведения в снимке: `default=/path\r\n` → `FELL_BACK_TO_EPIC` в роутере при валидном чтении в Rust; `default=/path\ndefault=\n` → `FELL_BACK_TO_EPIC` в роутере vs сохранение `/path` в `config.rs:46`; `awk -v key="$1"` интерпретирует `\`.
- **Влияние:** потеря всех индивидуальных настроек игр при ошибке чтения/не-UTF-8 в `proton.conf`, тихий откат на Proton от Epic при CRLF/`key=`, риск внедрения лишних директив `default=`/`game.*=` через `\n`/`\r`/`=`, риск обнуления файла без `fsync` или записи через симлинк `.conf.tmp`.
- **Результат:** `ProtonConfig` и `epic-games-proton-router` строго согласованы по формату `proton.conf` и XDG-путям, отклоняют невалидные ключи/значения, сохранение атомарно (`create_new` + `sync_all` файла и каталога), а ошибка чтения в GUI не допускает перезаписи файла.
- **Решение:**
  1. В `conf_get` (`router:70-76`): удалять `\r`, передавать ключ через `ENVIRON`, игнорировать `#`-комментарии и согласовать обработку `key=` с `config.rs`; проверять ведущий `/` у `XDG_CONFIG_HOME` и `XDG_STATE_HOME`.
  2. В `config.rs`: отклонять пустой `app_name` и `\n`/`\r`/`\0` (плюс `=`/`/` в `app_name`), в `save` создавать уникальный tmp через `OpenOptions::create_new(true)` (`0600`), вызывать `sync_all()` файла и родительского каталога и удалять tmp при ошибке; в `protons.rs`/`main.rs:138` не записывать lossy U+FFFD (`to_str()`).
  3. В `main.rs:257-273,482-488`: при ошибке чтения существующего `proton.conf` показывать предупреждение в UI и не перезаписывать файл (либо устойчиво читать комментарии через lossy UTF-8, но для I/O-ошибок блокировать сохранение); в `connect_save` клонировать конфиг до `save()`, чтобы при сбое память не расходилась с диском.
  - **Трудоёмкость:** M. **Риски:** низкие.
- **Приёмка:** общие фикстуры `proton.conf` (CRLF, `key=`, `=`, `\`, `#`, относительный `XDG_CONFIG_HOME`) дают идентичный результат в Rust и `epic-games-proton-router`; unit-тесты проверяют отказ от инъекции `\n`/`=`, отказ перезаписывать симлинк `.tmp`, отсутствие мусора при сбое `save()` и сохранность исходного файла при ошибке чтения.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать согласованно в `config.rs`, `main.rs` и `epic-games-proton-router`; неудачные попытки — нет.

##### AUD-11 — Устранить утечку `LD_LIBRARY_PATH` трея, исправить `ITEM_KEY`/потокобезопасность в `tray/epic-games-tray.c` и добавить тесты `libexec/epic-games-launch`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#14](https://github.com/snaplyze/epic-games-fedora/issues/14)
- **Тип:** дефект / харденинг / пробел покрытия (Архитектура, Безопасность, Тесты)
- **Приоритет:** `P2` — нарушает инвариант очистки `LD_LIBRARY_PATH` (каталог трея утекает во все игры/Proton и в `epic-games-proton` при запуске из уведомления, а `tray` стирает пользовательский `LD_LIBRARY_PATH` целиком), есть риск висячего `ITEM_KEY` и data race в C-библиотеке, а `epic-games-launch` вообще без тестов.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `tray/epic-games-tray.c:31` (`strcmp` без проверки `program_invocation_short_name != NULL`), `:46` (`g_environ_unsetenv` стирает весь `LD_LIBRARY_PATH`), `:55-67` (`g_object_set_data(menu, ITEM_KEY, item)` без сброса при уничтожении `item`), `:70-81` (`static real_set_menu` без `g_once_init_enter` и `dlopen(..., RTLD_NOLOAD)` без `dlclose`); `libexec/epic-games-proton-router:63-66,106,121` (не очищает `LD_LIBRARY_PATH`); `libexec/epic-games-launch:1-12` (0 тестов).
- **Влияние:** каталог подменной системной библиотеки попадает в Proton/игры/`epic-games-proton` из уведомления; пользовательский `LD_LIBRARY_PATH` затирается при открытии окна из трея; при очистке детей `GtkMenu` пункт меню пропадает; возможен C data race при многопоточном `app_indicator_set_menu`.
- **Результат:** из `LD_LIBRARY_PATH` удаляется строго сегмент `/usr/lib64/epic-games-fedora/tray` (и в `tray`, и в `router`), `epic-games-tray.c` потокобезопасен и устойчив к пересборке `GtkMenu`, а `epic-games-launch` покрыт тестами.
- **Решение:**
  1. В `tray/epic-games-tray.c`: в `open_chooser` удалять из `LD_LIBRARY_PATH` только `/usr/lib64/epic-games-fedora/tray`; в `add_proton_item` сбрасывать `ITEM_KEY` по сигналу `"destroy"` у `item`; инициализировать `real_set_menu` через `g_once_init_enter`/`leave`, вызывать `dlclose(real)` после `dlsym`, проверять `program_invocation_short_name != NULL`.
  2. В `libexec/epic-games-proton-router`: в начале скрипта вырезать `/usr/lib64/epic-games-fedora/tray` из `LD_LIBRARY_PATH` (снимая переменную, если опустела).
  3. Добавить `tests/launch-test.sh` (пустой/непустой `LD_LIBRARY_PATH` без висячего `:`, сохранение `"$@"` с пробелами/URI, запуск при ошибке `epic-games-proton-hook`) и подключить в `%check` и `shellcheck`.
  - **Трудоёмкость:** S–M. **Риски:** низкие.
- **Приёмка:** `tests/proton-hook-test.sh` подтверждает очистку только `/usr/lib64/epic-games-fedora/tray` в Proton и `epic-games-proton` (из уведомления); `tests/launch-test.sh` проходит все 4 кейса; `tests/tray-shim-check.sh` подтверждает повторное добавление пункта после очистки детей `GtkMenu`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать правки `tray`, `router` и `tests/launch-test.sh`; неудачные попытки — нет.

##### AUD-12 — Защитить аргументы (`--`, `-f && -x`, `app_name`) и ограничить жизненный цикл фонового `notify-send` в `libexec/epic-games-proton-router`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#15](https://github.com/snaplyze/epic-games-fedora/issues/15)
- **Тип:** дефект / харденинг жизненного цикла (Архитектура, Безопасность, Данные)
- **Приоритет:** `P2` — в GNOME (дефолтная среда Fedora) фоновые пары `sh`+`notify-send --action` зависают на всю сессию; подсказка срабатывает на любые глаголы Proton и при `app_name=unknown`; отсутствие `--` и проверки `-f` допускает поломку на именах с `-` и на каталоге вместо файла `proton`.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `libexec/epic-games-proton-router:15,19,41,45,49,56,63-66,91,104-105,120` (`dirname`/`basename`/`notify-send` без `--`; проверка `[ ! -x "$choice/proton" ]` без `-f`; неатомарная пара `[ -e "$hint_dir/$app_name" ]` + `: >`; `setsid -f sh -c 'action=$(notify-send ... --action=...)'` без `timeout`; `hint_choice` вызывается при любом `$1` и при `app_name=unknown`).
- **Влияние:** накопление фоновых процессов `sh`+`notify-send` в сессии GNOME, дубли уведомлений при параллельном старте, преждевременное расходование одноразового маркера подсказки, подстановка CLI-флагов при каталоге игры на `-` и падение вместо отката, если `$choice/proton` является каталогом.
- **Результат:** все вызовы утилит защищены `--`, проверяется `-f && -x`, маркер `hint-shown` создаётся атомарно только для валидных `app_name` и игровых глаголов, а фоновое ожидание `notify-send` ограничено таймаутом.
- **Решение:** добавить `--` в `dirname`, `basename` и `notify-send`; заменить `:91` на `[ ! -f "$choice/proton" ] || [ ! -x "$choice/proton" ]`; в `hint_choice` проверять `case ${1:-} in run | waitforexitandrun)` и валидность `app_name` (не пусто, не `unknown`/`.`/`..`, без `/` и переносов строк), создавать маркер атомарно через `(set -C; : >"$hint_dir/$app_name") 2>/dev/null || return 0`, запускать `notify-send` под `timeout 120` (или `--expire-time` + `timeout`).
  - **Трудоёмкость:** S. **Риски:** проверить `shellcheck -s sh` и обновление `tests/proton-hook-test.sh`.
- **Приёмка:** в `tests/proton-hook-test.sh`: каталог вместо файла `proton` откатывается на Epic; путь игры `/games/-u=critical` и `STEAM_COMPAT_DATA_PATH` с ведущим `-` не ломают роутер; глагол `getcompatpath` не вызывает `notify-send`; два параллельных запуска дают ровно 1 уведомление; `notify-send` ограничен `timeout`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать в `epic-games-proton-router` с тестами; неудачные попытки — нет.

##### AUD-13 — Исправить агрегацию `epic::parse_status()`, сделать `epic-games-proton --list` read-only и объединить двойной вызов `apply`+`status` в `apply_hook()`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#16](https://github.com/snaplyze/epic-games-fedora/issues/16)
- **Тип:** дефект / дублированный запуск подпроцесса (Архитектура, Данные, Производительность)
- **Приоритет:** `P2` — `parse_status` даёт ложную ошибку при распаковке первого runtime (`incomplete`) и скрывает отказ нового runtime (`inactive`) рядом со старым `active`; диагностическая команда `--list` неожиданно мутирует ФС; `apply_hook()` запускает `epic-games-proton-hook` дважды подряд синхронно в UI-потоке.
- **Уверенность:** высокая
- **Зависимости:** `AUD-01`
- **Доказательство:** коммит `b3d6e54`; `proton-gui/src/epic.rs:129-163` (`parse_status` сливает `inactive` и `incomplete` в один `other`, на `:139` скрывает `other` при непустом `active`; `apply_hook` вызывает `run_hook(&["apply"])`, затем `run_hook(&["status"])`); `proton-gui/src/main.rs:38-44,477,558` (`print_list` и `build_page` вызывают `apply_hook()`).
- **Влияние:** ложное предупреждение при первой распаковке Proton, ложный зелёный статус при неперехваченном новом runtime, побочный эффект записи в диагностическом `--list` и ~1.6–1.7× лишнего времени хука при каждом старте/Refresh GUI.
- **Результат:** `parse_status` различает `inactive` и `incomplete`, `--list` работает строго read-only, а GUI выполняет `apply` + получение статуса за один запуск хука.
- **Решение:** разделить `inactive` и `incomplete` в `parse_status` (любой `inactive` никогда не скрывается за `Active`; одиночный `incomplete` — неаварийный статус распаковки); в `epic-games-proton-hook` добавить `apply --status` (однопроходный вывод `<runtime>\t<state>` на stdout); в `epic.rs` разделить `hook_status()` (только `status`, для `--list`) и `apply_hook()` (`apply --status`, для GUI).
  - **Трудоёмкость:** S. **Риски:** низкие (сохранить обратную совместимость подкоманд `apply` и `status`).
- **Приёмка:** unit-тесты `parse_status` покрывают `active+inactive`, одиночный `incomplete`, `active+incomplete`; `epic-games-proton --list` не изменяет файлы в `compat/runtime`; `apply_hook()` порождает ровно 1 процесс `epic-games-proton-hook`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать после `AUD-01`; неудачные попытки — нет.

##### AUD-14 — Исправить разбор `installations.jsonl` и `catalog-cache.json` в `proton-gui/src/epic.rs`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#17](https://github.com/snaplyze/epic-games-fedora/issues/17)
- **Тип:** дефект парсинга внешних данных (Данные, Безопасность)
- **Приоритет:** `P2` — при нескольких `installationId` для одного `artifactId` незавершённая запись (`complete: false`) может случайно перезаписать валидную из-за лексикографического порядка `BTreeMap`; пустой `artifactId`/`title` портит UI/`proton.conf`; один не-UTF-8 байт в `installations.jsonl` обнуляет весь список игр.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `proton-gui/src/epic.rs:27-44` (`catalog_titles` принимает пустую строку `title: ""`), `:47-95` (`parse_installations`: `BTreeMap<String, Option<Value>>` теряет порядок строк JSONL, не проверяет `complete`, не фильтрует пустой/невалидный `artifactId`), `:99` (`fs::read_to_string` возвращает `Vec::new()` на весь файл при одном битом UTF-8 байте).
- **Влияние:** неверные каталоги/пустые названия игр в GUI, отображение недокачанных установок, невалидные ключи `game.=` и потеря всего списка игр при одной битой строке JSONL.
- **Результат:** `parse_installations` учитывает хронологический порядок строк и флаг `complete`, валидирует `artifactId` и `title`, и устойчив к отдельным битым не-UTF-8 строкам.
- **Решение:** хранить в `latest` порядковый номер строки `(seq, Option<Value>)`, фильтровать `complete == Some(false)` (или отдавать приоритет `(complete == Some(true), seq)`), отклонять пустой `artifactId` и `artifactId` с `\n`/`\r`/`=`/`/`/`\0`, игнорировать пустой/пробельный `title` в `catalog_titles`, читать `installations.jsonl` построчно как байты (`BufReader::read_until`), пропуская битые строки с предупреждением в `stderr`.
  - **Трудоёмкость:** S. **Риски:** низкие (уточнить в `H-01`, бывают ли дельта-записи без `artifactId`).
- **Приёмка:** unit-тесты в `epic.rs` подтверждают: приоритет поздней/завершённой записи независимо от алфавитного порядка `installationId`; фильтрацию пустого/невалидного `artifactId` и пустого `title`; устойчивость к не-UTF-8 строке.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать в `proton-gui/src/epic.rs` с тестами; неудачные попытки — нет.

##### AUD-15 — Исправить парсинг VDF, `version`, проверку исполняемости и недетерминированную дедупликацию symlink-алиасов в `proton-gui/src/protons.rs`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#18](https://github.com/snaplyze/epic-games-fedora/issues/18)
- **Тип:** дефект парсинга и обнаружения Proton (Данные, Архитектура)
- **Приоритет:** `P2` — экранированные символы/регистр ключей в VDF и `install_path` ломают поиск сборок Steam/системного Proton; `version` с пробелами обрезается; `discover()` недетерминированно скрывает symlink-алиасы вроде `DW-Proton Latest -> dwproton-10.0-26`, и при этом 3×–6× повторно сканирует симлинкованные корни Steam; `mode & 0o111` не проверяет права текущего пользователя.
- **Уверенность:** высокая
- **Зависимости:** `AUD-07` (изоляция тестов `protons.rs`)
- **Доказательство:** коммит `b3d6e54`; `proton-gui/src/protons.rs:27-31` (`mode() & 0o111 != 0` вместо эффективного `X_OK`), `:39-48` (`vdf_values` регистрозависим, не поддерживает `\"`/`\\`/`install_path`/legacy `libraryfolders.vdf`), `:59-61` (`split_whitespace().nth(1)` обрезает пробелы и теряет одноколоночный `version`), `:79-121` (`search_dirs` не дедуплицирует симлинки корней Steam, а `discover` дедуплицирует по `canonicalize` самих подкаталогов Proton, скрывая алиасы в порядке `read_dir`); `proton-gui/src/main.rs:145` (буквальное сравнение строк в `select_index`).
- **Влияние:** часть сборок Proton не обнаруживается или пропадает из-за порядка `read_dir`, выбранный симлинк отображается как «не найден», версии обрезаются, а неисполняемый текущим пользователем файл попадает в список GUI.
- **Результат:** корректный разбор VDF и `version`, проверка реального права исполнения (`access(X_OK)`), дедупликация по каноническим родительским каталогам поиска (сохраняет алиасы и убирает повторное сканирование корней Steam) и каноническое сопоставление в `select_index`.
- **Решение:** реализовать компактный лексер Valve VDF (~80 строк без внешних крейтов) с `install_path` и legacy `libraryfolders.vdf`; разбирать первую непустую строку `version` с опциональным ведущим timestamp; проверять `access(X_OK)` + `is_file()`; дедуплицировать канонические корни Steam и каталоги `search_dirs` вместо отбрасывания symlink-алиасов подкаталогов (и использовать `sort_by_cached_key`); в `select_index` делать fallback-сравнение по `fs::canonicalize`.
  - **Трудоёмкость:** M. **Риски:** низкие.
- **Приёмка:** unit-тесты в `protons.rs` покрывают VDF с `\"`/`\\`/`"Path"`/`install_path`/legacy-форматом, `version` с пробелами и без timestamp, сосуществование `dwproton-10.0-26` + симлинка `DW-Proton Latest` при дедупликации `~/.steam/root`, и сопоставление симлинка в `select_index`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать после `AUD-07`; неудачные попытки — нет.

##### AUD-16 — Обеспечить монотонность `Release` в RPM при смене `epic_gitrev` и устранить гонки/тупик повторного запуска в `.github/workflows/release.yml`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#19](https://github.com/snaplyze/epic-games-fedora/issues/19)
- **Тип:** дефект версионирования и надёжности релизов (Сборка и доставка)
- **Приоритет:** `P2` — при хотфиксе Epic со сменой только `epic_gitrev` ~50% новых сборок считаются более старыми в `rpmvercmp` и не устанавливаются автообновлением; `release.yml` опрашивает версию Epic дважды (падая после сборки при гонке), глушит ошибки API через `2>/dev/null` и застревает при «Re-run failed jobs» на оставшемся черновике.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `packaging/rpm/epic-games-launcher.spec:24-25` (`Release: %{pkgrel}.git%{epic_gitrev}%{?dist}`); проверка `rpm.ver`: `0.128.0-2.git1056f81.fc45 < 0.128.0-2.git2056f81.fc45` (`-1`); `.github/workflows/release.yml:55-93,122-128` (версия не передаётся из `plan` в `build-package` → `fetch-appimage.sh` запрашивает снова); `:71-79` (`2>/dev/null` приравнивает 5xx API к отсутствию релиза); `:152-155,174-180` (`publish-release` падает на собственном draft при перезапуске).
- **Влияние:** пользователи могут не получить хотфикс Epic до следующей версии; напрасные прогоны CI при transient 5xx или обновлении Epic в окне сборки; ручное удаление черновика для разблокировки релиза.
- **Результат:** `Release` гарантированно растёт при смене `gitrev` (или релиз проверяет строгий рост `rpm.ver`), `build-package` собирает ровно запланированную версию, а `plan`/`publish-release` корректно обрабатывают ошибки API и черновики.
- **Решение:** ввести монотонный компонент перед `.git%{epic_gitrev}` (например, дата/таймстемп или проверка `rpm.ver > latest` в `plan`/`publish-release`); передавать `epic-version` и `epic-gitrev` через `workflow_call` inputs из `plan` в `package.yml` → `build-rpm.sh` → `fetch-appimage.sh` (сохраняя локальный запуск без аргументов); в `plan` различать `404` и ошибки API; в `publish-release` при `isDraft == true` безопасно пересоздавать/допубликовывать черновик.
  - **Трудоёмкость:** M. **Риски:** первый релиз в новом формате `Release` должен быть строго старше `0.128.0-2.git2056f81` по `rpm.ver` (проверить заранее).
- **Приёмка:** проверка `rpm.ver` подтверждает монотонность при смене `gitrev` (`abcdef1` → `1000000`); `fetch-appimage.sh` принимает заданную версию без повторного чтения `stable-target.json`; повторный запуск `publish-release` поверх draft завершается успешно.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — спроектировать формат `Release` и обновить `release.yml`/`package.yml`/`fetch-appimage.sh`; неудачные попытки — нет.

##### AUD-17 — Усилить детерминизм `create-source-archive.sh`, убрать `source` в `build-rpm.sh`, валидировать `unsquashfs` в `spec` и поправить hardening `package.yml`/`fetch-appimage.sh`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#20](https://github.com/snaplyze/epic-games-fedora/issues/20)
- **Тип:** детерминизм и харденинг сборки (Сборка и доставка, Безопасность)
- **Приоритет:** `P2` — локальная сборка в каталог, отличный от `build/`, рекурсивно упаковывает 150+ МБ AppImage внутрь `Source1` `.tar.xz`; `build-rpm.sh` выполняет shell-код из `epic-version.env` через `source`; `spec` распаковывает AppImage и делает `cp -a` без проверки симлинков/прав; `package.yml` не ограничивает редиректы `releases.json` только HTTPS.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `packaging/scripts/create-source-archive.sh:21-43` (упаковка неотслеживаемых каталогов вне `/build/`, зависимость от `umask`, отбрасывание вывода `cargo vendor`, `[[ -e $path ]]` без `-L`); `packaging/scripts/build-rpm.sh:22` (`source "$sources/epic-version.env"`); `packaging/scripts/fetch-appimage.sh:42-49` (нет `trap` очистки `.part`); `packaging/rpm/epic-games-launcher.spec:76-85,104-114` (нет проверки `offset > 0` и проверки `appdir` на симлинки/спецфайлы/SUID/world-writable перед `install`/`cp -a`); `.github/workflows/package.yml:59-61` (`curl --location` без `--proto '=https' --proto-redir '=https'`), `:163,168` (inline `${{ steps.package.outputs.file }}` в `run:`).
- **Влияние:** загрязнение `Source1` и невоспроизводимый `sha256sum` при разных `umask`; выполнение кода из кэша `epic-version.env`; риск упаковки симлинков/некорректных прав из внешнего AppImage; возможность HTTP-редиректа при запросе `releases.json`; мусорные `.part`-файлы.
- **Результат:** сборка детерминирована, изолирована от каталога вывода, безопасно парсит `epic-version.env`, валидирует распакованный AppImage и использует строгий HTTPS и `env:` в CI.
- **Решение:** в `create-source-archive.sh` выставить `umask 022`, исключать `$out_dir`/`$topdir`, сохранять stdout `cargo vendor` в `.cargo/config.toml` и проверять `[[ -e $path || -L $path ]]` (в `.gitignore` добавить `*.rpm`, `*.AppImage`, `.env*`); в `build-rpm.sh` разбирать `epic-version.env` как `KEY=VALUE` без `source` с валидацией регэкспами; в `fetch-appimage.sh` добавить `trap` очистки `.part`; в `spec` проверять `offset > 0` и отсутствие симлинков/спецфайлов/SUID/SGID/world-writable в `appdir` + копировать без сохранения симлинков с нормализацией прав; в `package.yml` добавить `--proto '=https' --proto-redir '=https'` и передать `steps.package.outputs.file` через `env:`.
  - **Трудоёмкость:** M. **Риски:** низкие (убедиться, что внутри `usr/lib/epic-games-launcher` реального AppImage нет легитимных симлинков — если есть, валидировать, что они строго относительные внутри `appdir`).
- **Приёмка:** два запуска `create-source-archive.sh` с `umask 0002` и `0022` дают одинаковый `sha256sum`; `build-rpm.sh tmp-build` не включает `tmp-build/` в архив; `build-rpm.sh` отклоняет `epic-version.env` с shell-командами; `package.yml` не содержит inline `${{ ... }}` в `run:` и ограничивает протокол `curl`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать в `packaging/` и `package.yml`; неудачные попытки — нет.

##### AUD-18 — Закрыть пробелы проверок в `verify-package.sh`, определить политику `%changelog` и добавить `rpmlint --strict`, `cargo fmt`/`clippy`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#21](https://github.com/snaplyze/epic-games-fedora/issues/21)
- **Тип:** пробел проверок / дефект скрипта верификации (Сборка и доставка, Тесты, Документация)
- **Приоритет:** `P2` — `verify-package.sh` забыл извлечь `epic-games-fedora-update.timer` (случайно сканируя 320 МиБ бинарный `payload.cpio` ради `@UPDATE_REPO@`), не проверяет отсутствие утечки tray-библиотеки в `--provides`, а `rpmlint` запускается без `--strict` (сейчас молча проходит `W: incoherent-version-in-changelog`).
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `packaging/scripts/verify-package.sh:40-65` (нет `./usr/lib/systemd/system/epic-games-fedora-update.timer` в `cpio`, `grep -rq '@UPDATE_REPO@' "$work"` сканирует `payload.cpio`, нет проверки `--provides` трея и `Requires` `libayatana-appindicator-gtk3`/`/usr/bin/notify-send`, `rpmlint` без `--strict`); `packaging/rpm/epic-games-launcher.spec:192-194` (статический `%changelog` `0.128.0-2` при динамическом EVR); лог CI `47422096789`: `epic-games-launcher.x86_64: W: incoherent-version-in-changelog 0.128.0-2`.
- **Влияние:** неподставленный `@UPDATE_REPO@` в `.timer`, утечка `Provides` подменной библиотеки трея или новые предупреждения `rpmlint` могут пройти незамеченными; `rpm -q --changelog` расходится с версиями автообновлений.
- **Результат:** `verify-package.sh` явно проверяет все 3 файла с `@UPDATE_REPO@` (не сканируя `payload.cpio`), контролирует `Provides`/`Requires` трея и `notify-send` и гоняет `rpmlint --strict`; определена политика `%changelog` (без переписывания прошлых записей); CI проверяет `cargo fmt --check` и `cargo clippy`.
- **Решение:** в `verify-package.sh` добавить `.timer` в `cpio`, проверять `@UPDATE_REPO@` только по 3 извлечённым текстовым файлам с проверкой их существования (удаляя `payload.cpio` после извлечения), добавить проверки `--provides` (нет `libepic-games-fedora-tray`/`libayatana-appindicator3`) и `--requires` (`libayatana-appindicator-gtk3(x86-64)`, `/usr/bin/notify-send`); определить политику `%changelog` для будущих сборок (динамическое добавление записи во временную копию spec в `build-rpm.sh` без правки прошлых записей и git-дерева, либо осознанный фильтр в `rpmlintrc`), после чего включить `rpmlint --strict`; добавить `cargo fmt --check` и `cargo clippy --all-targets -- -D warnings` в `package.yml`.
  - **Трудоёмкость:** M. **Риски:** потребует установки `clippy`/`rustfmt` в CI и устранения существующих замечаний clippy (если есть).
- **Приёмка:** `verify-package.sh` падает при оставленном `@UPDATE_REPO@` в `.timer` и при утечке `Provides` трея; `rpmlint --strict`, `cargo fmt --check` и `cargo clippy` зелёные в CI.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — обновить `verify-package.sh`, определить политику `%changelog` и включить проверки в CI; неудачные попытки — нет.

##### AUD-19 — Исправить скриптлеты `%post`/`%preun`/`%postun` в `spec` и усилить systemd-hardening и ресурсные лимиты `epic-games-fedora-update.service`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#22](https://github.com/snaplyze/epic-games-fedora/issues/22)
- **Тип:** дефект упаковки / харденинг сервиса (Сборка и доставка, Безопасность, Данные)
- **Приоритет:** `P2` — `%post` запускает таймер даже при административном запрете через systemd preset и может сломать `rpm -V` при строгом `umask`; `epic-games-fedora-update.service` (`Type=oneshot`) не имеет `TimeoutStartSec=` (зависший `dnf` блокирует обновления до ребута), `curl` не имеет `--max-filesize` на tmpfs `/tmp`, а root-юнит работает почти без sandboxing.
- **Уверенность:** высокая
- **Зависимости:** `AUD-02` (единые правки скриптлетов `spec`)
- **Доказательство:** коммит `b3d6e54`; `packaging/rpm/epic-games-launcher.spec:59` (устаревший `%{?systemd_requires}`), `:151-160` (двойной `preset` на `$1 == 1`, безусловный `systemctl start` на `:158`, `touch presets-applied` без `0644` вопреки `%attr(0644,...)` на `:190`, запись маркера даже при ошибке `systemctl preset`); `data/systemd/system/epic-games-fedora-update.service:7-12` (нет `TimeoutStartSec=`, `UMask=0077`, `ProtectHome=yes`, `PrivateDevices=yes`, `ProtectKernel*=yes` и др.); `libexec/epic-games-update:1,33-36,48-54` (`#!/usr/bin/env bash` без фиксированного `PATH`, нет `--max-filesize`, `trap EXIT` без `INT TERM`).
- **Влияние:** нарушение политики presets администратора, расхождение `rpm -V` при `umask 0077`, вечное зависание автообновления при подвисшем `dnf`, отсутствие лимита размера загрузки в RAM `tmpfs` и избыточные привилегии root-юнита.
- **Результат:** скриптлеты уважают presets и `umask`, не дублируют `preset`, а `epic-games-fedora-update.service`/`epic-games-update` имеют таймаут, лимит размера, фиксированный `PATH` и совместимый с `dnf5` systemd-hardening.
- **Решение:** в `%post` запускать `systemctl preset` в блоке маркера только при `$1 -ge 2`, создавать маркер `install -m 0644 /dev/null` только при успехе `preset`, вызывать `systemctl start` только при `systemctl is-enabled -q`, перейти на `%{?systemd_ordering}`; в `epic-games-update` задать `#!/usr/bin/bash`, `export PATH=/usr/sbin:/usr/bin`, `trap ... EXIT INT TERM` и `--max-filesize` (`65536` для `SHA256SUMS`, `524288000` для `.rpm`); в `.service` добавить `TimeoutStartSec=35min`, `UMask=0077`, `ProtectHome=yes`, `PrivateDevices=yes`, `ProtectKernelTunables=yes`, `ProtectKernelModules=yes`, `ProtectKernelLogs=yes`, `ProtectControlGroups=yes`, `ProtectClock=yes`, `ProtectHostname=yes`, `LockPersonality=yes`, `RestrictRealtime=yes`, `RestrictNamespaces=yes`, `SystemCallArchitectures=native`, `RestrictAddressFamilies=AF_UNIX AF_INET AF_INET6 AF_NETLINK`.
  - **Трудоёмкость:** M. **Риски:** средние — обязательно проверить реальный `dnf upgrade` внутри hardened-юнита на Fedora 45 (чтобы директивы не ломали скриптлеты `%post`/`systemctl`).
- **Приёмка:** установка под `umask 0077` проходит `rpm -V` чисто; при пользовательском/системном preset `disable` таймер не стартует; `systemd-analyze verify` чист, `systemd-analyze security` улучшен, а тестовый `dnf upgrade` через сервис проходит успешно.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать после/совместно с `AUD-02` и проверить в контейнере Fedora; неудачные попытки — нет.

##### AUD-20 — Дополнить unit-тесты `proton-gui/src/{main,i18n,config,epic,protons}.rs` и проверку вывода `epic-games-proton --list` в CI
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#23](https://github.com/snaplyze/epic-games-fedora/issues/23)
- **Тип:** пробел покрытия (Тесты)
- **Приоритет:** `P2` — чистая логика выбора Proton, локализации, чтения/сохранения с диска и форматирования `--list` не покрыта unit-тестами, а в CI проверяется только код возврата `--list`.
- **Уверенность:** высокая
- **Зависимости:** `AUD-07`, `AUD-13`, `AUD-14`, `AUD-15`
- **Доказательство:** коммит `b3d6e54`; `proton-gui/src/main.rs:39-93,119-157,408-414` (0 тестов); `proton-gui/src/i18n.rs:10-22` (0 тестов, `OnceLock` мешает тестировать EN и RU в одном процессе); `proton-gui/src/config.rs:71,79-95` (0 тестов на `load`/`save` и санитизацию `\n`/`\r`); `proton-gui/src/epic.rs:27-44,97-103` (0 тестов на чтение с диска и битый `catalog-cache.json`); `proton-gui/src/protons.rs:19-24,50-67,74,108,120` (0 тестов на битые симлинки, Flatpak, `version == name`, сортировку); `.github/workflows/package.yml:171` (вывод `--list` не проверяется).
- **Влияние:** регрессии в логике выбора/сохранения Proton, локализации и диагностике не выявляются до ручного запуска GUI.
- **Результат:** все 5 модулей `proton-gui/src/*.rs` покрыты поведенческими unit-тестами без запуска GTK-дисплея, а CI проверяет ключевые строки вывода `epic-games-proton --list`.
- **Решение:** вынести чистые `is_russian_names` в `i18n.rs`, `ProtonConfig::set_game` в `config.rs` (убрав дубль с `main.rs:409-413`) и `format_list` в `main.rs`; дописать unit-тесты на все перечисленные граничные случаи; в `package.yml` (`install-test` из `AUD-05`) проверять вывод `--list` (наличие строк состояния и секций).
  - **Трудоёмкость:** M. **Риски:** минимальные.
- **Приёмка:** `cargo test --release --offline --locked` проверяет все 5 модулей `proton-gui`; CI проверяет содержимое вывода `/usr/bin/epic-games-proton --list`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать после рефакторинга модулей `AUD-13`..`AUD-15`; неудачные попытки — нет.

##### AUD-21 — Актуализировать `AGENTS.md` по выявленным расхождениям (`AGENTS.md:9,12,16,19,25`)
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#24](https://github.com/snaplyze/epic-games-fedora/issues/24)
- **Тип:** неточность инструкций агентов (Документация, Сборка и доставка)
- **Приоритет:** `P2` — агент, следующий `AGENTS.md:9,19,25`, может упустить зависимости скриптов сборки (`rpm-build`, `curl`, `jq`, `git`, `tar`, `xz`, `cpio`), посчитать `default=default` допустимым или не увидеть созданный `docs/plan.md`.
- **Уверенность:** высокая
- **Зависимости:** `AUD-05` (для точного отражения статуса «в чистой Fedora» на строке 12)
- **Доказательство:** коммит `b3d6e54`; `AGENTS.md:9` (не упомянуты утилиты скриптов вне `BuildRequires`: `rpm-build`, `curl`, `jq`, `git`, `tar`, `xz`, `cpio`, см. `package.yml:109-132`); `AGENTS.md:12` («в чистой Fedora» — до выполнения `AUD-05` шаг идёт в сборочном контейнере); `AGENTS.md:16` (упомянут только триггер `push` с `packaging/RELEASE`, без `schedule` и `workflow_dispatch`); `AGENTS.md:19` (не оговорено, что значение `default` допустимо только для `game.<app_name>`, см. `config.rs:4` и `epic-games-proton-router:7-8,96-99`); `AGENTS.md:25` (после добавления `docs/plan.md` в этом аудите утверждение «единого файла плана в репозитории нет» устаревает).
- **Влияние:** неточные ориентиры для агентов при локальной сборке, поиске плана и правках `proton.conf`/релизов.
- **Результат:** все 5 строк в `AGENTS.md` точно соответствуют фактическому коду, плану и CI (с сохранением размера <24 000 Б и без дублей).
- **Решение:** уточнить формулировки `AGENTS.md:9,12,16,19,25` (указать `docs/plan.md` как единый файл плана) после/синхронно с `AUD-05` и перепроверить загрузку в клиентах.
  - **Трудоёмкость:** S. **Риски:** отсутствуют.
- **Приёмка:** `AGENTS.md` синхронизирован с `package.yml`, `release.yml`, `config.rs` и `epic-games-proton-router`; размер файла заметно меньше 24 000 Б.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — выполнить после `AUD-05`; неудачные попытки — нет.

---

#### Приоритет P3 (низкий риск)

##### AUD-22 — Ограничить рост `proton.log` ротацией и сократить лишние форки в `epic-games-proton-router` и `epic-games-launch`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#25](https://github.com/snaplyze/epic-games-fedora/issues/25)
- **Тип:** жизненный цикл логов / микрооптимизация (Данные, Производительность)
- **Приоритет:** `P3` — в штатном режиме `proton.log` растёт медленно (~100–200 Б/запуск), а латентность роутера (16–35 ms) и `epic-games-launch` (10–30 ms при 1–5 runtime) мала на фоне запуска игр, но обе проблемы дёшево устраняются в рамках POSIX `sh`.
- **Уверенность:** высокая
- **Зависимости:** `AUD-01`, `AUD-03`, `AUD-10`
- **Доказательство:** коммит `b3d6e54`; `libexec/epic-games-proton-router:15,19,21-25,70-85,104,120` (бесконечная дозапись `>>"$log_dir/proton.log"`, 7–8 форков на запуск: 2× `awk` по `proton.conf`, `dirname`, `basename`×3 включая вызов до раннего выхода `hint_choice`, `mkdir -p` каждый раз); `libexec/epic-games-launch:6` (безусловный синхронный форк `bash` на каждом старте/URI); замеры в снимке: `proton.log` 76 строк без ограничения, `router` `16.02 ms` (`conf=1, csv=100`) → `34.78 ms` (`conf=2000, csv=50000`).
- **Влияние:** бесконечный рост `proton.log` за время жизни системы и лишние форки при каждом запуске игр и лаунчера.
- **Результат:** размер `proton.log` ограничен (~512 KiB с ротацией `.1`), число форков роутера снижено (один проход `awk` по `proton.conf`, POSIX parameter expansion), при подключённых runtime `epic-games-launch` избегает лишнего запуска `bash`.
- **Решение:** в `log()` ротировать `proton.log` → `proton.log.1` при >256 KiB (`wc -c`/`stat -c %s`) и проверять `[ -d "$log_dir" ] || mkdir -p`; заменить `dirname`/`basename` на POSIX `${var%/*}`/`${var##*/}`, объединить два `conf_get` в один проход `awk`, перенести вычисление имени Proton внутрь `hint_choice` после `[ -e "$hint_dir/$app_name" ]`; опционально добавить быструю предпроверку заглушек без форков в `epic-games-launch`.
  - **Трудоёмкость:** S. **Риски:** строго сохранить POSIX `/bin/sh` (`shellcheck -s sh`) и корректность на путях с хвостовым `/`.
- **Приёмка:** тест в `tests/proton-hook-test.sh` проверяет ротацию `proton.log` → `proton.log.1`; замер `router` до/после снижает базовую медиану с `16.02 ms` до `~5–8 ms` и `50k CSV miss` с `34.78 ms` до `~10–15 ms`.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — выполнить после `AUD-01`/`AUD-03`/`AUD-10`; неудачные попытки — нет.

##### AUD-23 — Почистить зависимости `spec`, over-linking в `tray/build.sh`, язык `g_warning`, комментарии и согласовать удаление legacy-ветки `epic-dw-proton` / уточнение `LICENSE`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#26](https://github.com/snaplyze/epic-games-fedora/issues/26)
- **Тип:** лишний слой / неточность метаданных и документации (Архитектура, Сборка и доставка, Документация)
- **Приоритет:** `P3` — на стандартной Fedora Workstation маскируется базовыми пакетами, но создаёт технический долг и мелкие расхождения.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `packaging/rpm/epic-games-launcher.spec:55` (`Requires: findutils` — 0 вызовов `find`/`xargs` в рантайме, подтверждено `git grep`), отсутствуют `Requires: grep` (`epic-games-proton-hook:39`), `Requires: /usr/bin/setsid` (`epic-games-proton-router:63`), `BuildRequires: grep` (`spec:86`) и `pkgconf-pkg-config` (`tray/build.sh:17-18`); `tray/build.sh:20-21` (`-Wl,--no-as-needed "$real"` не закрыто `-Wl,--as-needed` перед `"${gtk_libs[@]}"`); `tray/epic-games-tray.c:49,78` (`g_warning` на русском вопреки английскому в остальных компонентах); `libexec/epic-games-proton-hook:19-20,81-87` (legacy-ветка `epic-dw-proton` без производителей в репозитории); мелкие неточности комментариев в `spec:14,19`, `rpmlintrc:10` и `LICENSE:23-24` (не упомянута библиотека трея, хотя в `tray/epic-games-tray.c:1` указан MIT).
- **Влияние:** лишняя зависимость `findutils`, невыраженные зависимости на минимальных установках, лишние `DT_NEEDED` у shim-библиотеки, русские предупреждения в англоязычных логах и лишняя ветка миграции в критичном `apply_dir`.
- **Результат:** `Requires`/`BuildRequires` точны, `DT_NEEDED` трея минимален, диагностические логи едины на английском, комментарии точны; удаление `epic-dw-proton` и правка `LICENSE` выполняются только при явном согласии владельца.
- **Решение:** заменить `Requires: findutils` на `grep` и `/usr/bin/setsid`, добавить `BuildRequires: grep`, `pkgconf-pkg-config`; добавить `-Wl,--as-needed` после `"$real"` в `tray/build.sh`; перевести `g_warning` на английский; уточнить комментарии в `spec:14,19` и `rpmlintrc:10`; отдельно согласовать с владельцем удаление `legacy_marker`/`proton.ge-orig` и уточнение `LICENSE:23-24`.
  - **Трудоёмкость:** S. **Риски:** низкие (не удалять `epic-dw-proton` и не менять `LICENSE` без подтверждения владельца).
- **Приёмка:** `rpm -qp --requires` не содержит `findutils`, содержит `grep` и `/usr/bin/setsid`; `readelf -d` трея без лишних GTK-зависимостей; `verify-package.sh` и `install-test` зелёные.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — выполнить техническую часть, запросив у владельца решение по `epic-dw-proton` и `LICENSE`; неудачные попытки — нет.

##### AUD-24 — Ограничить размер чтения внешних файлов, отключить Pango-разметку в `adw::Toast` и заменить `gio::AppInfo::all()` на `gio::DesktopAppInfo::new()` в `proton-gui`
- **Отметка аудита:** `Аудит 2026-12-05`
- **Трекер:** [#27](https://github.com/snaplyze/epic-games-fedora/issues/27)
- **Тип:** харденинг / лишняя работа (Безопасность, Данные, Производительность)
- **Приоритет:** `P3` — низкая практическая вероятность отказа, но дешёвые и чистые правки в `proton-gui`.
- **Уверенность:** высокая
- **Зависимости:** нет
- **Доказательство:** коммит `b3d6e54`; `proton-gui/src/main.rs:275` (`adw::Toast::new(&message)` с `use_markup=true` по умолчанию, хотя в `message` попадает путь `config_path` и текст OS-ошибки, в отличие от `:235,321`), `:420-424` (`gio::AppInfo::all().into_iter().find(...)` парсит все `.desktop` системы вместо O(1) поиска одного `PROTONPLUS_DESKTOP_ID`); `proton-gui/src/epic.rs:28,99`, `protons.rs:55,59,85`, `config.rs:80` (`fs::read_to_string` без верхнего предела размера).
- **Влияние:** искажение/Pango-разметка в Toast при `<`/`&` в пути конфига, лишнее O(N) чтение всех `.desktop`-файлов при открытии/Refresh окна и риск OOM при аномально большом JSON/VDF.
- **Результат:** `Toast` отключает разметку, проверка ProtonPlus использует O(1) `DesktopAppInfo::new`, чтение всех внешних файлов ограничено `File::take(...)`.
- **Решение:** выставить `toast.set_use_markup(false)`; заменить `gio::AppInfo::all()` на `gio::DesktopAppInfo::new(PROTONPLUS_DESKTOP_ID)`; ввести общий helper чтения файла с лимитом `File::take(...)` (например, 64 МиБ для `catalog-cache.json`, 1 МиБ для `.vdf`/`.conf`, 16 МиБ для `installations.jsonl`).
  - **Трудоёмкость:** S. **Риски:** минимальные (проверить `DesktopAppInfo::new` на `Hidden=true` и Flatpak-экспорте `com.vysp3r.ProtonPlus.desktop`).
- **Приёмка:** `cargo test` подтверждает отсечение файла сверх лимита без паники/OOM; ручная/CI-проверка подтверждает корректное определение установленного/неустановленного ProtonPlus и отображение `<`/`&` в тексте Toast без разметки.
- **Текущая запись:** статус `OPEN`; решение — не начато; проверка — не запускалась; следующий шаг — реализовать в `proton-gui/src/`; неудачные попытки — нет.

---

### Гипотезы (`Аудит 2026-12-05`, не являются задачами плана до подтверждения)

- **H-01 (Данные — дельта-записи в `installations.jsonl`):** `epic.rs:57` заменяет запись `installationId` целиком. Если EGLv2 при обновлении/паузе пишет частичный JSON без `platform`/`artifactId`/`dir`, игра пропадёт из списка. *Проверка:* проанализировать реальный `~/.local/share/com.epicgames.eglv2/installations.jsonl` после цикла установка → пауза → возобновление → проверка файлов → обновление → удаление.
- **H-02 (Данные — `XDG_DATA_HOME` в `EpicGamesLauncher`):** `epic.rs:23`, `epic-games-proton-hook:16` и `.path:5` жёстко используют `~/.local/share/com.epicgames.eglv2`. Если EGLv2 уважает `XDG_DATA_HOME`, при нестандартном `XDG_DATA_HOME` игры и runtime не найдутся. *Проверка:* запустить `XDG_DATA_HOME=/tmp/egl-xdg-test /usr/bin/EpicGamesLauncher` и проверить, где создаётся `com.epicgames.eglv2`.
- **H-03 (Данные / Архитектура — служебные глаголы `proton` от EGLv2):** вызывает ли EGLv2 `getcompatpath`/`getnativepath`/`runinprefix` до реального запуска игры (что преждевременно тратит одноразовый `hint-shown`). *Проверка:* изучить значения `verb=` в реальном `proton.log` при установке и первом запуске нескольких Windows-игр.
- **H-04 (Данные — неатомарная распаковка runtime в EGLv2):** может ли `is_ready` (`version` + `proton`) сработать до окончания записи `proton` или выставления `+x`. *Проверка:* отследить скачивание нового runtime через `inotifywait -mr ~/.local/share/com.epicgames.eglv2/compat/runtime` или `strace -f -e trace=file`.
- **H-05 (Данные — вариативность `umu-database.csv`):** возможны дубликаты пары `(STORE, CODENAME)` или другой регистр `STORE` в актуальных GE-Proton, DW-Proton, Proton-CachyOS. *Проверка:* проверить реальные `umu-database.csv` из этих сборок на строки с `NF != 7`, дубликаты `(STORE, CODENAME)` и регистр `STORE`.
- **H-06 (Производительность — повторное сканирование Steam в `protons::discover`):** `protons.rs:69-119` читает `libraryfolders.vdf` 3× и обходит `steamapps/common` до 6×, не добавляя non-Proton каталоги в `seen` (~600 `canonicalize`+`stat` на 100 игр Steam). *Проверка:* в снимке `git archive` собрать `proton-gui` в контейнере Fedora и замерить `discover` + `strace -c` на синтетическом `$HOME` (симлинки `.steam/root`, `.steam/steam`, 200 игр Steam, 15 Proton) до/после фикса `AUD-15`.
- **H-07 (Производительность — полный DOM `serde_json::Value` для `catalog-cache.json`):** `epic.rs:27-44,97-103` парсит весь `catalog-cache.json` в `Value` даже при 0 установленных Windows-игр. *Проверка:* в снимке `git archive` сгенерировать `catalog-cache.json` 1 / 5 / 20 МБ и замерить wall-time + Max RSS (`/usr/bin/time -v`) на 0 / 5 / 30 установленных играх; при значимых затратах перевести на потоковый `serde::de::Visitor` с фильтрацией по `itemId` установленных игр.
- **H-08 (Производительность — синхронный `build_page()` в UI-потоке GTK и O(G×P) фабрики в `games_group`):** `main.rs:389-416,475-521,550-561` блокирует главный поток GTK до показа окна и при каждом Refresh, а для каждой игры пересоздаёт `StringList` и `SignalListItemFactory`. *Проверка:* замерить time-to-first-present и длительность Refresh под `xvfb-run` на профиле с 20–50 играми Epic и 15 Proton (после `AUD-01`, `AUD-13`, `AUD-15`, `AUD-24`).
- **H-09 (Производительность / Тесты — профиль `cargo test --release` и `bsdtar` в `verify-package.sh`):** отключение LTO для тестов может пересобирать граф зависимостей из-за `embed-bitcode`, а `rpm2cpio > payload.cpio` (~1 с из 10 с `verify-package.sh`, т.к. `rpmlint` занял 8.9 с) пишет весь payload на диск. *Проверка:* в контейнере Fedora сравнить `real`-время `cargo test --release` vs `lto = "thin"` + `-Cdebuginfo=0` и замерить `rpm2cpio > payload.cpio` против потокового `bsdtar`.
- **H-10 (Сборка и доставка — коллизия имени артефакта `409 Conflict` и дубли черновиков в `release.yml`):** `package.yml:181` и `release.yml:112` используют `epic-games-fedora-rpm-${{ github.run_id }}` без `run_attempt` и `overwrite: true`; также не проверено поведение `gh release view` при >1 черновике на один тег. *Проверка:* (а) в тестовом прогоне/форке выполнить «Re-run all jobs» на `package.yml` и проверить шаг `Upload RPM`; (б) в тестовом репозитории создать два draft-релиза с одним `tag_name` и проверить команды из `release.yml:71-75,152`.
- **H-11 (Сборка и доставка / Безопасность — встроенная подпись AppImage, `cargo audit`, `RELRO`/`BIND_NOW`):** `stable-target.json` проверен (содержит только `version`, `mode`, `emergencyOverride` без хеша), но не проверены ELF-секции `.sha256_sig`/`.sig_key` внутри AppImage, CVE транзитивных крейтов `proton-gui/Cargo.lock`, а также `GNU_RELRO`/`BIND_NOW` у `epic-games-proton` и OpenSSL-зависимости `EpicGamesLauncher` (`rpmlintrc:6`). *Проверка:* выполнить `readelf -S EpicGamesLauncher-x86_64.AppImage`, `cargo audit` по `proton-gui/Cargo.lock`, `readelf -lW -d` на собранном `epic-games-proton` в контейнере Fedora.
- **H-12 (Тесты — `tests/tray-shim-check.sh` под `xvfb-run` без D-Bus):** неизвестно, достаточно ли `xvfb-run -a` для `libayatana-appindicator3` без сессионного D-Bus. *Проверка:* запустить `xvfb-run -a tests/tray-shim-check.sh` в чистом контейнере Fedora и проверить, требуется ли дополнительно `dbus-run-session`.
- **H-13 (Архитектура / Документация — живое поведение Tauri `tray-icon`, `LD_LIBRARY_PATH` в браузере и иконка трея в GNOME):** неизвестно, переиспользует ли Tauri экземпляр `GtkMenu` с очисткой детей и наследуют ли внешние дочерние процессы `LD_LIBRARY_PATH` трея. *Проверка:* на живом `EpicGamesLauncher` залогировать адреса `GtkMenu` при смене состояния, проверить `/proc/<pid>/environ` и `/proc/<pid>/maps` браузера (`xdg-open`) и оценить необходимость примечания в `README.md` о расширении AppIndicator в стоковом GNOME.
