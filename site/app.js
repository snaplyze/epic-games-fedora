(function () {
  'use strict';

  var STORAGE_THEME = 'egf-theme';
  var STORAGE_LANG = 'egf-lang';

  var STRINGS = {
    en: {
      pageTitle: 'Epic Games Launcher for Fedora — Signed DNF Repository',
      pageDesc: 'Unofficial OpenPGP-signed RPM package and DNF repository for Epic Games Launcher on Fedora Linux (x86_64) with per-game Proton selection and automatic updates.',
      skip: 'Skip to main content',
      langGroup: 'Language',
      themePrefix: 'Theme: ',
      themeSystem: 'Auto',
      themeLight: 'Light',
      themeDark: 'Dark',
      themeAnnounce: 'Theme set to ',
      langAnnounce: 'Language switched to English',
      heroKicker: 'OpenPGP-signed DNF repository for Fedora Linux',
      heroTitle: 'Epic Games Launcher for Fedora',
      heroLead: "Unofficial RPM package built from Epic's official AppImage: native system WebKitGTK 4.1 & Wayland runtime, per-game Proton chooser in GTK 4, and verified automatic updates.",
      factFedoraLabel: 'Supported Fedora',
      factEpicLabel: 'Upstream Launcher',
      factTrustLabel: 'Verification',
      factTrustValue: 'Ed25519 OpenPGP + SLSA',
      ctaProton: 'Explore Proton chooser',
      ctaVerify: 'Verify signatures',
      installTabsAria: 'Installation method',
      tabDnf: 'DNF Repository',
      tabDnfFull: 'Install via DNF Repository (Recommended)',
      tabRpm: 'Manual RPM',
      tabRpmFull: 'Alternative: Install RPM manually',
      recommended: 'Recommended',
      verifyLabel: 'bash · verification',
      copy: 'Copy',
      copyKey: 'Copy fingerprint',
      copied: 'Copied',
      copyFailed: 'Copy failed — select text manually',
      copiedAnnounce: 'Copied to clipboard',
      dnfKeyNote: 'On first install, dnf prompts to import the Ed25519 repository signing key (gpgcheck=1, repo_gpgcheck=1):',
      rpmNote: 'Packages installed manually still receive automatic verified updates via the hourly systemd timer.',
      screenshotAlt: 'Epic Games: Proton selection GTK 4 / libadwaita window showing active status, default Proton selector, per-game override, and ProtonPlus integration',
      screenshotCaption: 'epic-games-proton — native GTK 4 / libadwaita utility bundled with the package (localized in English and Russian).',
      protonTitle: 'Per-game Proton selection, built for GNOME & KDE',
      protonDesc: "Set one default Proton for your library or override specific games without touching Epic's files. Open the chooser in three ways:",
      entry1Title: 'Application menu action',
      entry1Desc: 'Right-click Epic Games Launcher in your desktop menu and pick "Choose Proton" — zero duplicate icons.',
      entry2Title: 'First-launch notification',
      entry2Desc: 'Get a one-time desktop notification when launching a new Windows game, with a direct shortcut to pick Proton.',
      entry3Title: 'Terminal command',
      entry3Desc: 'Run "epic-games-proton" from any terminal, or "epic-games-proton --list" to print detected builds and games.',
      protonSources: '<strong>Detected builds:</strong> Epic\'s GE-Proton, DW-Proton, Proton-CachyOS, native &amp; Flatpak Steam Proton, and <code>compatibilitytools.d</code> (install newer builds easily via <a href="https://flathub.org/apps/com.vysp3r.ProtonPlus">ProtonPlus</a>). Passes <code>UMU_ID</code> + <code>STORE=egs</code> for automatic protonfixes, and safely falls back to <code>proton.epic</code> if a custom Proton is removed.',
      featuresTitle: 'Engineered for Fedora Linux',
      featuresDesc: "System-wide RPM integration with clean boundaries between Epic's unmodified binaries and MIT-licensed packaging glue.",
      feat1Title: 'Native Fedora runtime',
      feat1Desc: 'Runs against system WebKitGTK 4.1, GTK 3, and libsoup 3 with native Wayland support, app menu integration, and com.epicgames.launcher:// URI handling.',
      feat2Title: 'Automatic & DNF updates',
      feat2Desc: "Updates via standard dnf upgrade (and GNOME Software / Discover), plus a sandboxed hourly systemd timer tracking Epic's releases automatically.",
      feat3Title: 'Unmodified Epic binaries',
      feat3Desc: "EpicGamesLauncher and libEOSSDK-Linux-Shipping.so are extracted verbatim from Epic's official AppImage — never patched, stripped, or exported system-wide.",
      feat4Title: 'Protonfixes & safe fallback',
      feat4Desc: 'Parses umu-database.csv (RFC 4180) to pass UMU_ID and STORE=egs; if a chosen Proton or this package is removed, games fall back to proton.epic seamlessly.',
      securityTitle: 'Cryptographic trust & repository files',
      securityDesc: 'Every RPM, DNF metadata index, and checksum manifest is built in GitHub Actions, signed with an isolated Ed25519 subkey, and backed by GitHub SLSA provenance attestations.',
      trustChainTitle: 'Verification chain',
      trustItem1: '<strong>Ed25519 OpenPGP:</strong> offline certify-only master key with a dedicated sign-only subkey isolated in a <code>main</code>-only GitHub Environment. Both <code>gpgcheck=1</code> and <code>repo_gpgcheck=1</code> are enforced.',
      trustItem2: '<strong>SLSA Build Provenance:</strong> every release RPM, <code>SHA256SUMS*</code>, and public key carries a GitHub Artifact Attestation tied to <code>release.yml@refs/heads/main</code>.',
      trustItem3: '<strong>Hardened updater:</strong> checks host Fedora version match, <code>gpgv</code> signature, SHA-256 digest, isolated <code>rpmkeys --checksig</code>, and RPM header metadata before upgrading.',
      artifactsTitle: 'Direct repository endpoints',
      artRepo: 'DNF repo configuration',
      artKey: 'Public OpenPGP signing key',
      artRelease: 'Latest GitHub Release',
      artDocs: 'Full documentation & architecture',
      verifySummary: 'Verify downloaded RPM & SLSA attestation independently',
      opsTitle: 'Updates & clean removal',
      opsDesc: 'Standard Fedora package lifecycle with optional manual controls.',
      opsUpdateTitle: 'Check or pause automatic updates',
      opsUpdateDesc: 'Updates run via regular dnf upgrade and an hourly timer. You can check manually or disable the background timer at any time.',
      opsRemoveTitle: 'Uninstall cleanly',
      opsRemoveDesc: "Your installed games, Epic data, and Proton settings remain untouched; games fall back to Epic's built-in Proton.",
      disclaimer: 'Unofficial community package maintained by snaplyze; not affiliated with or endorsed by Epic Games, Inc. Packaging scripts, static portal (site/, excluding the embedded Epic Games logo), and epic-games-proton are MIT-licensed; EpicGamesLauncher, EOS SDK, and the official Epic Games logo remain proprietary software and trademarks of Epic Games, Inc.',
      footerRepo: 'Repository',
      footerReleases: 'Releases',
      footerIssues: 'Issues',
      footerLicense: 'License'
    },
    ru: {
      pageTitle: 'Epic Games Launcher для Fedora — подписанный DNF-репозиторий',
      pageDesc: 'Неофициальный RPM-пакет и OpenPGP-подписанный DNF-репозиторий Epic Games Launcher для Fedora Linux (x86_64) с выбором Proton для каждой игры и автообновлением.',
      skip: 'Перейти к основному содержимому',
      langGroup: 'Язык',
      themePrefix: 'Тема: ',
      themeSystem: 'Авто',
      themeLight: 'Светлая',
      themeDark: 'Тёмная',
      themeAnnounce: 'Тема переключена: ',
      langAnnounce: 'Язык переключён на русский',
      heroKicker: 'Подписанный OpenPGP DNF-репозиторий для Fedora Linux',
      heroTitle: 'Epic Games Launcher для Fedora',
      heroLead: 'Неофициальный RPM-пакет на базе официального AppImage Epic: системные WebKitGTK 4.1 и Wayland, окно выбора Proton на GTK 4 и криптографически проверяемое автообновление.',
      factFedoraLabel: 'Поддержка Fedora',
      factEpicLabel: 'Версия лаунчера',
      factTrustLabel: 'Подпись и проверка',
      factTrustValue: 'Ed25519 OpenPGP + SLSA',
      ctaProton: 'Выбор Proton',
      ctaVerify: 'Проверка подписей',
      installTabsAria: 'Способ установки',
      tabDnf: 'DNF-репозиторий',
      tabDnfFull: 'Установка через DNF-репозиторий (рекомендуется)',
      tabRpm: 'RPM вручную',
      tabRpmFull: 'Альтернатива: ручная установка RPM',
      recommended: 'Рекомендуется',
      verifyLabel: 'bash · проверка',
      copy: 'Копировать',
      copyKey: 'Копировать отпечаток',
      copied: 'Скопировано',
      copyFailed: 'Не удалось скопировать — выделите текст вручную',
      copiedAnnounce: 'Скопировано в буфер обмена',
      dnfKeyNote: 'При первой установке dnf предложит импортировать ключ подписи репозитория Ed25519 (gpgcheck=1, repo_gpgcheck=1):',
      rpmNote: 'Пакеты, установленные вручную, также получают проверяемые автообновления через почасовой systemd-таймер.',
      screenshotAlt: 'Окно «Epic Games: выбор Proton» на GTK 4 / libadwaita со статусом активности, выбором Proton по умолчанию, переопределением для игры и кнопкой ProtonPlus',
      screenshotCaption: 'epic-games-proton — нативная утилита на GTK 4 / libadwaita в составе пакета (локализация на английском и русском).',
      protonTitle: 'Выбор Proton для каждой игры — нативно для GNOME и KDE',
      protonDesc: 'Назначьте один Proton по умолчанию или переопределите его для конкретной игры, не изменяя файлы Epic. Окно открывается тремя способами:',
      entry1Title: 'Действие в меню приложений',
      entry1Desc: 'Нажмите правой кнопкой на ярлык Epic Games Launcher и выберите «Выбрать Proton» — без дублей в меню.',
      entry2Title: 'Уведомление при первом запуске',
      entry2Desc: 'При первом запуске новой Windows-игры появится однократное уведомление с кнопкой быстрого выбора Proton.',
      entry3Title: 'Команда в терминале',
      entry3Desc: 'Выполните epic-games-proton, а чтобы вывести найденные сборки и игры, — epic-games-proton --list.',
      protonSources: '<strong>Поддерживаемые сборки:</strong> GE-Proton от Epic, DW-Proton, Proton-CachyOS, нативный и Flatpak Steam Proton, а также <code>compatibilitytools.d</code> (новые сборки удобно ставить через <a href="https://flathub.org/apps/com.vysp3r.ProtonPlus">ProtonPlus</a>). Автоматически передаёт <code>UMU_ID</code> и <code>STORE=egs</code> для protonfixes и безопасно откатывается на <code>proton.epic</code>, если сторонний Proton удалён.',
      featuresTitle: 'Сделано под стандарты Fedora Linux',
      featuresDesc: 'Системная интеграция RPM с чёткой границей между нетронутыми бинарниками Epic и MIT-инфраструктурой упаковки.',
      feat1Title: 'Системный рантайм Fedora',
      feat1Desc: 'Работает поверх системных WebKitGTK 4.1, GTK 3 и libsoup 3 с нативным Wayland, ярлыками и обработкой URI com.epicgames.launcher://.',
      feat2Title: 'Автообновление и dnf upgrade',
      feat2Desc: 'Обновляется через обычный dnf upgrade (и GNOME Software / KDE Discover), а также автоматически раз в час через изолированный systemd-таймер.',
      feat3Title: 'Нетронутые бинарники Epic',
      feat3Desc: 'EpicGamesLauncher и libEOSSDK-Linux-Shipping.so извлекаются из официального AppImage без патчей, стрипа и экспорта в системные библиотеки.',
      feat4Title: 'Protonfixes и безопасный откат',
      feat4Desc: 'Корректно разбирает umu-database.csv (RFC 4180) для UMU_ID / STORE=egs; при удалении Proton или пакета запуск игр безопасно откатывается на proton.epic.',
      securityTitle: 'Криптографическая проверка и файлы репозитория',
      securityDesc: 'Каждый RPM, индекс метаданных DNF и файл контрольных сумм собираются в GitHub Actions, подписываются изолированным подключом Ed25519 и сопровождаются SLSA-аттестациями.',
      trustChainTitle: 'Цепочка доверия',
      trustItem1: '<strong>Ed25519 OpenPGP:</strong> офлайн-мастер ключ только для сертификации и отдельный подписной подключ в защищённом окружении GitHub (только <code>main</code>). Включены <code>gpgcheck=1</code> и <code>repo_gpgcheck=1</code>.',
      trustItem2: '<strong>SLSA Build Provenance:</strong> для каждого RPM, <code>SHA256SUMS*</code> и публичного ключа публикуется GitHub Artifact Attestation с привязкой к <code>release.yml@refs/heads/main</code>.',
      trustItem3: '<strong>Защищённый апдейтер:</strong> перед обновлением проверяет совпадение версии Fedora, подпись <code>gpgv</code>, SHA-256, изолированный <code>rpmkeys --checksig</code> и метаданные заголовка RPM.',
      artifactsTitle: 'Прямые ссылки репозитория',
      artRepo: 'Конфигурация DNF-репозитория',
      artKey: 'Публичный ключ подписи OpenPGP',
      artRelease: 'Последний релиз на GitHub',
      artDocs: 'Полная документация и архитектура',
      verifySummary: 'Независимая проверка скачанного RPM и SLSA-аттестации',
      opsTitle: 'Обновление и чистое удаление',
      opsDesc: 'Стандартный жизненный цикл пакета Fedora с возможностью ручного управления.',
      opsUpdateTitle: 'Проверка или отключение автообновлений',
      opsUpdateDesc: 'Обновления приходят через обычный dnf upgrade и почасовой таймер. Таймер можно проверить вручную или отключить в любой момент.',
      opsRemoveTitle: 'Чистое удаление пакета',
      opsRemoveDesc: 'Установленные игры, данные Epic и настройки Proton сохраняются; после удаления игры запускаются на встроенном Proton от Epic.',
      disclaimer: 'Неофициальный пакет сообщества, поддерживаемый snaplyze; не связан с Epic Games, Inc. Скрипты упаковки, статическая страница (site/, кроме встроенного логотипа Epic Games) и epic-games-proton распространяются под лицензией MIT; EpicGamesLauncher, EOS SDK и официальный логотип Epic Games остаются проприетарным ПО и товарными знаками Epic Games, Inc.',
      footerRepo: 'Репозиторий',
      footerReleases: 'Релизы',
      footerIssues: 'Задачи',
      footerLicense: 'Лицензия'
    }
  };

  var liveStatus = document.getElementById('live-status');
  var currentLang = 'en';
  var currentTheme = 'system';

  function announce(msg) {
    if (!liveStatus) return;
    liveStatus.textContent = '';
    window.setTimeout(function () {
      liveStatus.textContent = msg;
    }, 20);
  }

  function safeStorageGet(key) {
    try {
      return localStorage.getItem(key);
    } catch (_) {
      return null;
    }
  }

  function safeStorageSet(key, val) {
    try {
      if (val === null) localStorage.removeItem(key);
      else localStorage.setItem(key, val);
    } catch (_) {}
  }

  /* --- Language (EN / RU) --- */
  function detectInitialLang() {
    var saved = safeStorageGet(STORAGE_LANG);
    if (saved === 'en' || saved === 'ru') return saved;
    var langs = (navigator.languages && navigator.languages.length)
      ? navigator.languages
      : [navigator.language || 'en'];
    for (var i = 0; i < langs.length; i++) {
      if (typeof langs[i] !== 'string') continue;
      var code = langs[i].toLowerCase();
      if (code === 'ru' || code.indexOf('ru-') === 0 || code.indexOf('ru_') === 0) {
        return 'ru';
      }
      if (code === 'en' || code.indexOf('en-') === 0 || code.indexOf('en_') === 0) {
        return 'en';
      }
    }
    return 'en';
  }

  function applyLang(lang, shouldAnnounce) {
    if (lang !== 'en' && lang !== 'ru') lang = 'en';
    currentLang = lang;
    var dict = STRINGS[lang];
    document.documentElement.lang = lang;
    document.title = dict.pageTitle;
    var descMeta = document.querySelector('meta[name="description"]');
    if (descMeta) descMeta.setAttribute('content', dict.pageDesc);

    var textNodes = document.querySelectorAll('[data-i18n]');
    for (var i = 0; i < textNodes.length; i++) {
      var key = textNodes[i].getAttribute('data-i18n');
      if (Object.prototype.hasOwnProperty.call(dict, key)) {
        textNodes[i].textContent = dict[key];
      }
    }

    var htmlNodes = document.querySelectorAll('[data-i18n-html]');
    for (var j = 0; j < htmlNodes.length; j++) {
      var hkey = htmlNodes[j].getAttribute('data-i18n-html');
      if (Object.prototype.hasOwnProperty.call(dict, hkey)) {
        htmlNodes[j].innerHTML = dict[hkey];
      }
    }

    var ariaNodes = document.querySelectorAll('[data-i18n-aria]');
    for (var k = 0; k < ariaNodes.length; k++) {
      var akey = ariaNodes[k].getAttribute('data-i18n-aria');
      if (Object.prototype.hasOwnProperty.call(dict, akey)) {
        ariaNodes[k].setAttribute('aria-label', dict[akey]);
      }
    }

    var altNodes = document.querySelectorAll('[data-i18n-alt]');
    for (var m = 0; m < altNodes.length; m++) {
      var altKey = altNodes[m].getAttribute('data-i18n-alt');
      if (Object.prototype.hasOwnProperty.call(dict, altKey)) {
        altNodes[m].setAttribute('alt', dict[altKey]);
      }
    }

    var langBtns = document.querySelectorAll('[data-lang]');
    for (var n = 0; n < langBtns.length; n++) {
      langBtns[n].setAttribute('aria-pressed', String(langBtns[n].getAttribute('data-lang') === lang));
    }

    var copiedBtns = document.querySelectorAll('[data-copied="true"]');
    for (var c = 0; c < copiedBtns.length; c++) {
      copiedBtns[c].removeAttribute('data-copied');
    }

    var docsLink = document.getElementById('docs-link');
    var repo = document.body.getAttribute('data-repo');
    if (docsLink && repo) {
      docsLink.href = lang === 'ru'
        ? 'https://github.com/' + repo + '/blob/main/README.ru.md'
        : 'https://github.com/' + repo + '#security-and-verification';
    }

    updateThemeLabel();
    if (shouldAnnounce) announce(dict.langAnnounce);
  }

  /* --- Theme (system / light / dark) --- */
  function updateThemeLabel() {
    var label = document.getElementById('theme-label');
    if (!label) return;
    var dict = STRINGS[currentLang];
    if (currentTheme === 'light') label.textContent = dict.themeLight;
    else if (currentTheme === 'dark') label.textContent = dict.themeDark;
    else label.textContent = dict.themeSystem;
  }

  function applyTheme(theme, shouldAnnounce) {
    if (theme !== 'light' && theme !== 'dark') theme = 'system';
    currentTheme = theme;
    if (theme === 'system') {
      document.documentElement.removeAttribute('data-theme');
      safeStorageSet(STORAGE_THEME, null);
    } else {
      document.documentElement.setAttribute('data-theme', theme);
      safeStorageSet(STORAGE_THEME, theme);
    }
    updateThemeLabel();
    if (shouldAnnounce) {
      var dict = STRINGS[currentLang];
      var name = theme === 'light' ? dict.themeLight : theme === 'dark' ? dict.themeDark : dict.themeSystem;
      announce(dict.themeAnnounce + name);
    }
  }

  /* --- WAI-ARIA Tabs (DNF Repository / Manual RPM) --- */
  function initTabs() {
    var tabs = Array.prototype.slice.call(document.querySelectorAll('[role="tab"]'));
    if (!tabs.length) return;

    function activateTab(tab, moveFocus) {
      for (var i = 0; i < tabs.length; i++) {
        var t = tabs[i];
        var active = t === tab;
        t.setAttribute('aria-selected', String(active));
        t.setAttribute('tabindex', active ? '0' : '-1');
        var panel = document.getElementById(t.getAttribute('aria-controls'));
        if (panel) {
          panel.hidden = !active;
          panel.classList.toggle('is-active', active);
        }
      }
      if (moveFocus) tab.focus();
    }

    for (var i = 0; i < tabs.length; i++) {
      (function (tab, index) {
        tab.addEventListener('click', function () {
          activateTab(tab, false);
        });
        tab.addEventListener('keydown', function (ev) {
          var next = null;
          if (ev.key === 'ArrowRight') next = tabs[(index + 1) % tabs.length];
          else if (ev.key === 'ArrowLeft') next = tabs[(index - 1 + tabs.length) % tabs.length];
          else if (ev.key === 'Home') next = tabs[0];
          else if (ev.key === 'End') next = tabs[tabs.length - 1];
          if (next) {
            ev.preventDefault();
            activateTab(next, true);
          }
        });
      })(tabs[i], i);
    }

    activateTab(tabs[0], false);
  }

  /* --- Copy buttons with fallback --- */
  function copyText(text) {
    if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
      return navigator.clipboard.writeText(text);
    }
    return new Promise(function (resolve, reject) {
      var prev = document.activeElement;
      var area = document.createElement('textarea');
      area.value = text;
      area.setAttribute('readonly', '');
      area.style.position = 'fixed';
      area.style.opacity = '0';
      document.body.appendChild(area);
      area.select();
      try {
        var ok = document.execCommand('copy');
        document.body.removeChild(area);
        if (prev && typeof prev.focus === 'function') prev.focus();
        if (ok) resolve();
        else reject(new Error('execCommand copy failed'));
      } catch (err) {
        document.body.removeChild(area);
        if (prev && typeof prev.focus === 'function') prev.focus();
        reject(err);
      }
    });
  }

  function initCopyButtons() {
    var btns = document.querySelectorAll('[data-copy-target]');
    for (var i = 0; i < btns.length; i++) {
      (function (btn) {
        var resetTimer = null;
        btn.addEventListener('click', function () {
          var targetId = btn.getAttribute('data-copy-target');
          var el = document.getElementById(targetId);
          if (!el) return;
          var text = (el.textContent || '').trim();
          var labelSpan = btn.querySelector('span');
          var origKey = labelSpan ? labelSpan.getAttribute('data-i18n') : null;
          copyText(text).then(function () {
            var dict = STRINGS[currentLang];
            btn.setAttribute('data-copied', 'true');
            if (labelSpan) labelSpan.textContent = dict.copied;
            announce(dict.copiedAnnounce);
            if (resetTimer) window.clearTimeout(resetTimer);
            resetTimer = window.setTimeout(function () {
              btn.removeAttribute('data-copied');
              if (labelSpan && origKey && STRINGS[currentLang][origKey]) {
                labelSpan.textContent = STRINGS[currentLang][origKey];
              }
            }, 2200);
          }).catch(function () {
            announce(STRINGS[currentLang].copyFailed);
          });
        });
      })(btns[i]);
    }
  }

  /* --- Wire controls --- */
  var savedTheme = safeStorageGet(STORAGE_THEME);
  applyTheme(savedTheme === 'light' || savedTheme === 'dark' ? savedTheme : 'system', false);
  applyLang(detectInitialLang(), false);
  initTabs();
  initCopyButtons();

  var langButtons = document.querySelectorAll('[data-lang]');
  for (var i = 0; i < langButtons.length; i++) {
    langButtons[i].addEventListener('click', function () {
      var nextLang = this.getAttribute('data-lang');
      safeStorageSet(STORAGE_LANG, nextLang);
      applyLang(nextLang, true);
    });
  }

  var themeToggle = document.getElementById('theme-toggle');
  if (themeToggle) {
    themeToggle.addEventListener('click', function () {
      var order = ['system', 'dark', 'light'];
      var next = order[(order.indexOf(currentTheme) + 1) % order.length];
      applyTheme(next, true);
    });
  }
})();
