<div align="center">

[English](README.md) · **Русский**

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hero-ru-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/hero-ru-light.png">
  <img src="docs/assets/hero-ru-light.png" alt="Epic Games Launcher для Fedora — неофициальный RPM-пакет и подписанный DNF-репозиторий" width="100%">
</picture>

<h1 align="center">Epic Games Launcher для Fedora</h1>

<p align="center"><sub>Неофициальный RPM-пакет с OpenPGP-подписью и DNF-репозиторий для Fedora Linux (<code>x86_64</code>)</sub></p>

[![Последний релиз](https://img.shields.io/github/v/release/snaplyze/epic-games-fedora?style=for-the-badge&label=Release&color=3c6eb4)](https://github.com/snaplyze/epic-games-fedora/releases/latest)
[![Package CI](https://img.shields.io/github/actions/workflow/status/snaplyze/epic-games-fedora/package.yml?branch=main&style=for-the-badge&label=Package%20CI)](https://github.com/snaplyze/epic-games-fedora/actions/workflows/package.yml)
[![Release pipeline](https://img.shields.io/github/actions/workflow/status/snaplyze/epic-games-fedora/release.yml?branch=main&style=for-the-badge&label=Release%20Pipeline)](https://github.com/snaplyze/epic-games-fedora/actions/workflows/release.yml)
[![Fedora N & N-1 x86_64](https://img.shields.io/badge/Fedora-N%20%26%20N--1%20%28x86__64%29-3c6eb4?style=for-the-badge&logo=fedora&logoColor=white)](https://snaplyze.github.io/epic-games-fedora/)
[![Подписано OpenPGP и SLSA](https://img.shields.io/badge/Signed-OpenPGP%20%2B%20SLSA-2ea043?style=for-the-badge)](#безопасность-и-проверка)
[![Лицензия MIT (упаковка)](https://img.shields.io/badge/License-MIT%20%28packaging%29-6e7681?style=for-the-badge)](LICENSE)

<br>

**[Быстрый старт](#быстрый-старт)** · **[Возможности](#возможности)** · **[Выбор Proton](#выбор-proton)** · **[Безопасность](#безопасность-и-проверка)** · **[Обновления и диагностика](#обновления-и-диагностика)** · **[Сборка](#сборка-и-релизы)** · **[Портал](https://snaplyze.github.io/epic-games-fedora/)**

</div>

---

## Быстрый старт

| Шаг | Действие |
| :---: | --- |
| **1** | Подключите подписанный DNF-репозиторий (`Fedora N` и `N-1`, `x86_64`; `$releasever` подставляется автоматически). |
| **2** | Установите `epic-games-launcher` через `dnf` и подтвердите импорт ключа подписи OpenPGP при первой установке. |
| **3** | Откройте **Epic Games Launcher** из меню приложений и войдите в аккаунт. |

```sh
sudo dnf config-manager addrepo --from-repofile=https://snaplyze.github.io/epic-games-fedora/epic-games-fedora.repo
sudo dnf install epic-games-launcher
```

> [!NOTE]
> При первой установке `dnf` загрузит OpenPGP-ключ подписи репозитория (`gpgcheck=1`, `repo_gpgcheck=1`) и попросит подтвердить его импорт:
> ```text
> D3FE B3F2 2E98 F554 0B24  99BE 8209 0A28 7225 3FA2
> Epic Games Launcher for Fedora (Release Signing Key) <github@snaplyze.me>
> ```

<details>
<summary>Альтернатива: ручная установка RPM из GitHub Releases</summary>

1. Скачайте файл `epic-games-launcher-*.fc<version>.x86_64.rpm` под вашу версию Fedora из последнего [GitHub Release](https://github.com/snaplyze/epic-games-fedora/releases/latest).
2. Импортируйте ключ подписи и установите пакет:

   ```sh
   sudo rpmkeys --import https://github.com/snaplyze/epic-games-fedora/releases/latest/download/RPM-GPG-KEY-epic-games-fedora
   sudo dnf install ./epic-games-launcher-*.x86_64.rpm
   ```

</details>

---

## Возможности

| Область | Что даёт пакет |
| --- | --- |
| **Системный рантайм Fedora** | Устанавливает официальный x86_64 AppImage общесистемно поверх системных WebKitGTK 4.1, GTK 3 и libsoup 3, с нативной поддержкой Wayland, ярлыком в меню приложений и обработкой URI `com.epicgames.launcher://`. |
| **Подписанный DNF-репозиторий** | Размещён на [GitHub Pages](https://snaplyze.github.io/epic-games-fedora/) с OpenPGP-подписью метаданных `repodata` (`repo_gpgcheck=1` + `gpgcheck=1`), автоматическим выбором `$releasever` и загрузкой RPM напрямую из GitHub Releases. |
| **Автоматические обновления** | Обновления приходят через обычный `dnf upgrade` (а также GNOME Software / KDE Discover) и через изолированный почасовой `systemd`-таймер, который проверяет подписи перед установкой. |
| **Выбор Proton для каждой игры** | Нативное окно на GTK 4 / libadwaita (`epic-games-proton`) для выбора Proton по умолчанию или переопределения под конкретную игру: GE-Proton от Epic, DW-Proton, Proton-CachyOS, Steam Proton (нативный и Flatpak) и `compatibilitytools.d`. |
| **Protonfixes (`UMU_ID`)** | Автоматически передаёт `UMU_ID` и `STORE=egs` (из `umu-database.csv` выбранного Proton по RFC 4180), чтобы применялись игровые исправления `protonfixes`. |
| **Безопасный откат и локализация** | Удаление стороннего Proton или самого пакета безболезненно откатывает запуск на оригинальный Proton от Epic (`proton.epic`). Интерфейс, пункт трея и уведомления автоматически следуют системной локали (русский / английский). |

---

## Выбор Proton

<div align="center">
  <img src="docs/screenshots/proton-selection.png" alt="Окно «Epic Games: выбор Proton» (GTK 4 / libadwaita)" width="680">
  <br>
  <sub><code>epic-games-proton</code> — нативная утилита на GTK 4 / libadwaita в составе пакета (русский и английский интерфейс).</sub>
</div>

<br>

Окно **«Epic Games: выбор Proton»** открывается тремя способами:

| Способ | Как открыть |
| --- | --- |
| **Меню в трее** | Нажмите **«Выбрать Proton для игр»** (первый пункт в контекстном меню иконки Epic Games Launcher). |
| **Меню приложений** | Нажмите правой кнопкой на ярлык **Epic Games Launcher** и выберите **«Выбрать Proton»** (без дубля ярлыка — `NoDisplay=true`). |
| **Уведомление при первом запуске** | Нажмите **«Выбрать Proton»** в системном уведомлении при первом старте новой Windows-игры (после выбора Proton для игры больше не показывается). |

Внутри окна:

- **По умолчанию** — сборка Proton для всех Windows-игр.
- **Игры** — отдельный Proton для любой установленной Windows-игры.
- **Установка свежих сборок:** проще всего ставить DW-Proton, Proton-CachyOS или последний GE-Proton через [ProtonPlus](https://flathub.org/apps/com.vysp3r.ProtonPlus) (выбрав Steam как лаунчер). Затем нажмите **«Обновить»** в окне выбора Proton — оно сканирует нативные библиотеки Steam, Flatpak Steam и `compatibilitytools.d`.

Выбор Proton активируется автоматически, как только Epic скачает свой Proton runtime (достаточно один раз запустить любую Windows-игру).

> [!TIP]
> Пункт меню в трее добавляется при запуске Epic из меню приложений или по URI `com.epicgames.launcher://`. Если включить встроенный автозапуск внутри самого Epic, лаунчер стартует напрямую без обёртки трея; в этом случае окно выбора Proton можно открыть через правый клик по ярлыку в меню приложений → **«Выбрать Proton»** (это также переподключит хук после in-place обновления runtime со стороны Epic).

<details>
<summary>Архитектура: как устроены маршрутизация Proton и интеграция в трей</summary>

```mermaid
flowchart LR
  Menu["Меню / URI"] --> Launch["epic-games-launch"]
  Launch -->|"LD_LIBRARY_PATH += трей"| EGL["EpicGamesLauncher (оригинал)"]
  EGL -->|"меню трея"| Shim["libayatana-appindicator3.so.1 shim"]
  Shim -->|"прокси через абсолютный DT_NEEDED"| SysTray["/usr/lib64/libayatana-appindicator3.so.1"]
  Shim -->|"Выбрать Proton"| GUI["epic-games-proton (GTK 4 / libadwaita)"]
  GUI <-->|"атомарная запись"| Conf["proton.conf"]
  EGL -->|"запуск игры"| Stub["compat/runtime/.../proton (заглушка)"]
  Stub --> Router["epic-games-proton-router"]
  Router -->|"читает"| Conf
  Router -->|"убирает каталог трея из LD_LIBRARY_PATH"| Selected["Выбранный Proton (+ UMU_ID / STORE=egs)"]
  Stub -.->|"откат при ошибке / удалении"| Orig["proton.epic (оригинал Epic)"]
```

- **Хук Proton (`epic-games-proton-hook`):** отслеживает `~/.local/share/com.epicgames.eglv2/compat/runtime/` через `epic-games-fedora-proton-hook.path`, атомарно сохраняет оригинальный скрипт запуска Epic как `proton.epic` и устанавливает лёгкую заглушку, вызывающую `epic-games-proton-router`. При удалении пакета или исчезновении выбранного Proton заглушка откатывается напрямую на `proton.epic`.
- **Конфигурация и журнал:**
  - Конфиг: `${XDG_CONFIG_HOME:-~/.config}/epic-games-fedora/proton.conf`
  - Лог запусков: `${XDG_STATE_HOME:-~/.local/state}/epic-games-fedora/proton.log` (ротация в `proton.log.1` при размере ≥256 КиБ)
- **Подменная библиотека трея (`/usr/lib64/epic-games-fedora/tray/libayatana-appindicator3.so.1`):** собрана с собственным `SONAME` (`libepic-games-fedora-tray.so`) и абсолютным `DT_NEEDED` на `/usr/lib64/libayatana-appindicator3.so.1` во избежание рекурсии `dlopen`. Пункт меню добавляется только процессу `EpicGamesLauncher`, а каталог трея вырезается из `LD_LIBRARY_PATH` перед запуском игр и `epic-games-proton`.

</details>

---

## Безопасность и проверка

Каждый релиз проходит автоматический криптографически проверяемый конвейер:

- **OpenPGP-подпись (Ed25519):** офлайн-мастер ключ только для сертификации (`D3FE B3F2 2E98 F554 0B24  99BE 8209 0A28 7225 3FA2`) и отдельный подписной подключ, изолированный в окружении GitHub `release` (доступно только из ветки `main`). Подписываются каждый RPM (`gpgcheck=1`), метаданные `repodata/repomd.xml` (`repo_gpgcheck=1`) и манифесты `SHA256SUMS*` (`*.asc`); публичный ключ устанавливается в `/etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora`.
- **SLSA Build Provenance аттестации:** каждый релизный RPM, файл контрольных сумм и публичный ключ сопровождаются GitHub Artifact Attestation с привязкой к `.github/workflows/release.yml@refs/heads/main`.
- **Защищённый апдейтер:** `epic-games-fedora-update.service` работает в systemd-песочнице. Перед обновлением `epic-games-update` проверяет совпадение версии Fedora, подпись `gpgv` на `SHA256SUMS.fc<N>.asc`, контрольную сумму SHA-256, изолированный `rpmkeys --checksig` и метаданные заголовка RPM (`NAME`, `ARCH`, `EPOCHNUM`, `EVR`).
- **Нетронутые проприетарные бинарники:** `EpicGamesLauncher` и `libEOSSDK-Linux-Shipping.so` извлекаются из официального AppImage Epic без изменений (со сверкой по `stable-target.json` и редиректу загрузки) и никогда не патчатся, не стрипаются и не экспортируются как системные библиотеки.

<details>
<summary>Независимая проверка артефактов релиза</summary>

```sh
# 1. Проверить GitHub SLSA Build Provenance аттестацию скачанного RPM
gh attestation verify ./epic-games-launcher-*.x86_64.rpm --repo snaplyze/epic-games-fedora

# 2. Проверить OpenPGP-подпись SHA256SUMS и контрольную сумму по ключу из пакета
fc=$(rpm --eval '%{?fedora}')
gpg --dearmor --output /tmp/epic-key.gpg /etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora
gpgv --keyring /tmp/epic-key.gpg "SHA256SUMS.fc${fc}.asc" "SHA256SUMS.fc${fc}"
sha256sum --check "SHA256SUMS.fc${fc}"

# 3. Проверить OpenPGP-подпись RPM в изолированной базе rpmdb
rpmkeys --dbpath /tmp/epic-rpmdb --import /etc/pki/rpm-gpg/RPM-GPG-KEY-epic-games-fedora
rpmkeys --dbpath /tmp/epic-rpmdb --checksig ./epic-games-launcher-*.x86_64.rpm
```

</details>

---

## Обновления и диагностика

Пакеты из DNF-репозитория обновляются через обычный `sudo dnf upgrade` (и центры приложений), а также автоматически раз в час через `epic-games-fedora-update.timer`.

> [!NOTE]
> Встроенный самообновлятор Epic поддерживает только `.deb` и AppImage и не работает при установке из RPM. Все обновления лаунчера доставляются через этот репозиторий.

### Полезные команды

| Задача | Команда / путь |
| --- | --- |
| Проверить обновления вручную | `/usr/libexec/epic-games-fedora/epic-games-update --check` |
| Установить обновление сразу | `sudo /usr/libexec/epic-games-fedora/epic-games-update` |
| Отключить почасовые автообновления | `sudo systemctl disable --now epic-games-fedora-update.timer` |
| Показать найденные сборки Proton и игры | `epic-games-proton --list` |
| Проверить статус хука Proton (только чтение) | `/usr/libexec/epic-games-fedora/epic-games-proton-hook status` |
| Проверить systemd-юниты | `systemctl status epic-games-fedora-update.timer` · `systemctl --user status epic-games-fedora-proton-hook.path` |
| Конфиг и лог Proton | `${XDG_CONFIG_HOME:-~/.config}/epic-games-fedora/proton.conf` · `${XDG_STATE_HOME:-~/.local/state}/epic-games-fedora/proton.log` |

---

## Удаление

```sh
sudo dnf remove epic-games-launcher
```

Чтобы также удалить файл DNF-репозитория:

```sh
sudo rm -f /etc/yum.repos.d/epic-games-fedora.repo
```

Установленные игры и данные Epic в `~/.local/share/com.epicgames.eglv2`, а также настройки и логи Proton в `~/.config/epic-games-fedora/` и `~/.local/state/epic-games-fedora/` сохраняются. После удаления пакета игры запускаются на встроенном Proton от Epic.

---

## Сборка и релизы

### Локальная сборка

Требуется Fedora (`x86_64`) с установленными `rpm-build`, `rpm` (`/usr/bin/rpmkeys`), `util-linux` (`/usr/bin/flock`), `systemd-rpm-macros`, `squashfs-tools`, `binutils`, `cargo`, `rust`, `gcc`, `gawk`, `grep`, `findutils`, `gnupg2`, `gtk3-devel`, `gtk4-devel`, `libadwaita-devel`, `libayatana-appindicator-gtk3`, `patchelf`, `pkgconf-pkg-config`, `desktop-file-utils`, `git`, `tar`, `xz`, `jq` и `curl` (плюс `rpmlint`, `bsdtar`, `createrepo_c`, `zstd`, `shellcheck` и `xorg-x11-server-Xvfb` для полного набора проверок; `rustfmt` и `clippy` используются в CI).

```sh
packaging/scripts/build-rpm.sh build
```

Сборка скачивает актуальный стабильный AppImage Epic, вендорит крейты Rust (`--locked`), собирает RPM в `build/RPMS/x86_64/` и прогоняет `%check` (`tests/proton-hook-test.sh`, `tests/launch-test.sh`, `tests/update-test.sh`, `tests/dnf-repo-test.sh`, `cargo test --release --offline --locked` и `desktop-file-validate`).

Остальные проверки и линтеры локально:

```sh
packaging/scripts/verify-package.sh build/RPMS/x86_64/epic-games-launcher-*.rpm
tests/dnf-repo-test.sh build/RPMS/x86_64/epic-games-launcher-*.rpm
tests/tray-shim-check.sh
shellcheck -s bash libexec/epic-games-proton-hook libexec/epic-games-update packaging/scripts/*.sh tests/*.sh tray/build.sh
shellcheck -s sh libexec/epic-games-proton-router libexec/epic-games-launch
```

### Автоматический релизный конвейер

`.github/workflows/release.yml` запускается каждые 4 часа (а также вручную через `workflow_dispatch` и при push в `main` с изменением `packaging/RELEASE`):

1. Определяет актуальную стабильную версию Epic и сверяет редирект загрузки.
2. Собирает, проверяет и тестирует чистую установку на активных стабильных выпусках Fedora (`N` и `N-1`) через `.github/workflows/package.yml`.
3. Подписывает все RPM, `SHA256SUMS*` и `repodata/repomd.xml` в защищённом окружении `release`, формирует GitHub SLSA аттестации, публикует GitHub Release и разворачивает + проверяет подписанный DNF-репозиторий и веб-страницу на [GitHub Pages](https://snaplyze.github.io/epic-games-fedora/).

Ревизия упаковки хранится в [`packaging/RELEASE`](packaging/RELEASE): её увеличение запускает новый релиз упаковки или портала (`site/`) без ожидания новой версии Epic.

---

## Участие и трекер

Задачи, гипотезы и планирование релизов ведутся только в [GitHub Issues](https://github.com/snaplyze/epic-games-fedora/issues); порядок работы с issue/PR описан в [CONTRIBUTING.md](CONTRIBUTING.md), структура, инварианты и проверки — в [AGENTS.md](AGENTS.md). Вечная документация по архитектуре и сборке живёт в этом README, [README.md](README.md) и `AGENTS.md`; локальные планы и аудиты не используются.

---

## Лицензия

Проект является неофициальным пакетом сообщества, поддерживаемым [snaplyze](https://github.com/snaplyze), и **не связан** с Epic Games, Inc.

- Скрипты упаковки, systemd-юниты, подменная библиотека трея (`tray/epic-games-tray.c`), статическая страница (`site/`, за исключением встроенного логотипа Epic Games) и `epic-games-proton` распространяются под лицензией **MIT** — см. [LICENSE](LICENSE).
- `EpicGamesLauncher`, `libEOSSDK-Linux-Shipping.so` и официальный логотип Epic Games (в `site/assets/favicon.svg` и `docs/assets/hero-*.png`) остаются проприетарным ПО и товарными знаками Epic Games, Inc.
