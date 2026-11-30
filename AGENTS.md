# AGENTS.md

Инструкции для AI-агентов и разработчиков, работающих с этим репозиторием.

## Что это

**PrysyaChickenAlert** — аддон для **World of Warcraft: Forever** (клиент 1.60.1, `Interface: 16001`,
сборка на базе retail 12.x / Midnight).

Показывает врагов-игроков рядом, панель целей с кликом, предупреждение «вас взяли в цель»,
счёт убийств/смертей по игрокам. UI — одно окно в стиле ElvUI.

Репозиторий: https://github.com/Prysya/chicken-alert

## Структура

```
PrysyaChickenAlert.toc   — манифест аддона (Interface 16001, SavedVariables)
PrysyaChickenAlert.lua   — весь аддон, один файл, без внешних библиотек
Textures/RoosterIcon.tga — иконка петуха (128×128, TGA с альфой)
README.md                — описание для пользователей (ru)
CHANGELOG.md             — release notes: раздел [Unreleased] + история версий
LICENSE                  — MIT
AGENTS.md                — этот файл: правила для агентов и разработчиков
CONTRIBUTING.md          — флоу PR и релиза для людей
sync.ps1                 — копирует аддон из репозитория в папку игры
release.ps1              — поднимает версию, коммит, тег, пуш (запускает релиз)
specs/                   — спеки задач (TEMPLATE.md + NNNN-*.md)
docs/decisions/          — ADR: почему приняты ключевые решения
.opencode/commands/      — команды агента (review-pr: ревью PR субагентами)
.github/workflows/ci.yml      — проверка Lua на PR
.github/workflows/release.yml — сборка zip и GitHub Release по тегу v*
.github/ISSUE_TEMPLATE/       — шаблон бага
.github/pull_request_template.md
```

## Жёсткие ограничения клиента (важно)

Это не обычный retail и не классика. В WoW Forever действуют ограничения Midnight (12.x):

1. **Боевой лог аддонам недоступен.**
   Регистрация `COMBAT_LOG_EVENT_UNFILTERED` вызывает `ADDON_ACTION_FORBIDDEN`,
   а события лога не приходят. Не добавлять её обратно.
   Также нельзя регистрировать `PARTY_KILL` как событие.

2. **Определение игроков — только через неймплейты/юниты:**
   `C_NamePlate.GetNamePlates()`, `nameplate1..40`, `NAME_PLATE_UNIT_ADDED/REMOVED`,
   `target`/`focus`/`mouseover`, `UnitIsPlayer`, `UnitIsEnemy`, `UnitName`, `UnitClass`.
   GUID у неймплейтов может быть «секретным» — учёт ведётся по **имени**.

3. **`TargetUnit` защищён.** Взять в цель можно только secure-кнопкой
   (`SecureActionButtonTemplate` + `macrotext` = `/targetexact ...`).
   Атрибуты secure-кнопок (`macrotext`) меняются **только вне боя**.

4. **Secure-рамки нельзя показывать/скрывать/двигать/менять размер в бою.**
   Панель целей — отдельная secure-рамка. Не анкорить её к окну (иначе окно станет
   protected). Позиция задаётся через `SyncBarToFrame()` вне боя.

5. **`GameTooltip:HookScript("OnTooltipSetUnit", ...)` на этом клиенте падает**
   (`bad argument #2`). Использовать `TooltipDataProcessor.AddTooltipPostCall(
   Enum.TooltipDataType.Unit, ...)`; `HookScript` — только в `pcall` как фолбэк.

6. **Секретные значения.** Всё, что приходит из API, может быть secret.
   Проверять `issecretvalue` перед сравнением/арифметикой и не использовать
   секреты как ключи таблиц.

7. **Смерти** — `PLAYER_DEAD` + `C_DeathRecap.GetRecapEvents()`.
   **Килы** — приблизительно: смерть неймплейта, пока он был целью игрока и игрок в бою.
   **Ассисты** («бил вас») — приблизительно: здоровье изменилось (`UNIT_HEALTH`),
   а враг в этот момент держал игрока в цели; HP в бою секретное, точного источника
   урона на клиенте нет.

## Код

- Lua 5.1 (WoW). Без `goto`, без `//`, без `bit32`-only (есть фолбэк на `bit`).
- Один файл `PrysyaChickenAlert.lua`, без Ace3 и других библиотек.
- Отступы — **табы**.
- Файлы — **UTF-8 без BOM** (BOM ломает загрузку Lua в WoW).
  В PowerShell писать через `[System.IO.File]::WriteAllText(..., New-Object System.Text.UTF8Encoding($false))`.
- **`.ps1`-скрипты — только ASCII** (английские сообщения): PowerShell 5.1 путается
  в UTF-8 без BOM и ломает парсинг на кириллице.
- Строки UI: русский в `S` для `ruRU`, английский — фолбэк для остальных локалей.
- Комментарии — по-русски, коротко, по делу.
- Любые защищённые/необязательные API оборачивать в `pcall` и проверять наличие функции.
- `TOC` содержит `## Interface: 16001`, `## SavedVariables: PrysyaChickenAlertDB`,
  `## X-License: MIT`, `## X-Website`.

## UI (текущее состояние)

Одно окно (`PrysyaChickenAlertFrame`), привязано **верхним левым углом**, растёт вниз:

- шапка, кликабельный список врагов (до 8 полосок);
- строки списка — secure-кнопки `PrysyaChickenAlertTarget1..8`, стоят отдельной рамкой
  поверх окна (`PrysyaChickenAlertTargetBar`) и синхронизируются с ним;
- каждая строка — тёмная полоска-строка, ник цветом класса, справа уровень и счёт
  `победы/поражения/ассисты` (победы зелёные, поражения красные, ассисты жёлтые); блока «кто кого взял в цель» нет;
- окно скрыто в городах (`IsResting`), инстансах и когда врагов нет;
- окно не protected: принудительного показа в бою нет, оно видно только при врагах;
  панель целей отдельная, пустые строки прозрачны.

Настройки — canvas-страницы в стиле нативных (как Shortest Path Forever):
крупный заголовок, секции `SettingsListSectionHeaderTemplate`, галочки
`InterfaceOptionsCheckButtonTemplate`, выпадающие списки `WowStyle1DropdownTemplate`.
**Каждый фрейм настроек получает уникальное глобальное имя** — у безымянного
фрейма шаблон не находит `$parent`-регионы, и галочки выглядят пустыми.

## Проверка перед PR

```powershell
lua5.1 -e "assert(loadfile('PrysyaChickenAlert.lua'))"
```

или в CI (`.github/workflows/ci.yml`). В игре:

```
/reload
/chicken debug
/chicken debug on   # подробный лог обнаружений
/chicken debug off
```

## Документация

- **Любая задача начинается со спеки** `specs/NNNN-короткое-имя.md`
  (шаблон: `specs/TEMPLATE.md`, номер — следующий по порядку).
- В PR — ссылка на спеку. Без спеки PR не принимается, кроме опечаток и мелких правок docs.
- Если меняется поведение — спека обновляется; устаревшая помечается
  `Status: Superseded by NNNN`.
- Значимые технические решения оформляются как **ADR** в `docs/decisions/`
  (`ADR-NNN-короткое-имя.md`: Status, Date, Context, Decision, Alternatives, Consequences).
- Старые ADR не удаляются. Решение поменялось — новый ADR со ссылкой на старый.
- Спеки и ADR пишутся по-русски; заголовки шаблонов не переименовываются.
- **Release notes ведутся в `CHANGELOG.md`** (формат Keep a Changelog).
  Каждый PR добавляет строку в `## [Unreleased]` (Added / Changed / Fixed / Removed),
  с точки зрения игрока. `release.ps1` переносит `[Unreleased]` в раздел версии,
  workflow берёт его в тело GitHub Release. Пустой `[Unreleased]` — релиз не запускается.

## Ревью PR — обязательно для feature/fix → dev

Ревью проходят PR **в `dev`** (фичи и фиксы) — двумя субагентами параллельно (не inline):

- **Standards** — код против этого файла: Lua 5.1, табы, UTF-8 без BOM,
  запрет `COMBAT_LOG_EVENT_UNFILTERED` и `PARTY_KILL`, secure-панель,
  `pcall` для защищённых API, никаких сравнений секретных значений,
  структура настроек, changelog, версия TOC.
- **Spec** — диф против спеки из `specs/`: всё ли из задачи сделано,
  нет ли лишнего, обновлены ли спека/ADR/CHANGELOG.

Запуск: `/review-pr` (номер PR или ветка). Команда описана в
`.opencode/commands/review-pr.md` и использует skill `code-review`.

Правила:

1. Итог ревью публикуется комментарием в PR (`gh pr comment`).
2. Блокирующие замечания исправляются, после чего перезапускается затронутое ревью.
3. Мерж в `dev` разрешён только при **двух пройденных ревью и зелёном CI**.
4. Релизный PR `dev → main` отдельного ревью **не требует**: его содержимое уже
   прошло ревью в `dev` и протестировано там. Для него достаточно зелёного CI.

## Ветки и флоу

- **`main`** — стабильная версия, только релизы и теги. **Прямой пуш запрещён**
  (branch protection на GitHub); изменения попадают только через PR из `dev`.
- **`dev`** — интеграция и тестирование: сюда сливаются фичи и фиксы.
- **`feature/<имя>`** — новая функциональность, ветвится от `dev`, PR в `dev`.
- **`fix/<имя>`** — исправление бага, ветвится от `dev`, PR в `dev`.

Порядок:

1. Спека задачи в `specs/`.
2. Ветка от `dev`: `feature/<имя>` или `fix/<имя>`.
3. Коммиты — небольшие, по-английски, Conventional Commits:
   `fix: ...`, `feat: ...`, `chore: ...`, `docs: ...`.
4. PR в `dev` по шаблону `.github/pull_request_template.md`: CI зелёный →
   ревью субагентами (`/review-pr`) → мерж.
5. Тест на `dev`: `.\sync.ps1`, `/reload`, проверка в игре.
6. После теста — релиз командой (см. ниже).
7. Версию в TOC в PR **не менять** — её поднимает `release.ps1`.

## Релиз и версии

**Релизы пачками, а не по каждой микрофиче.** Несколько фич и фиксов копятся в `dev`,
тестируются, и только потом — один релиз. Пока в `dev` нет значимого набора изменений,
`release.ps1` не запускаем.

Версионирование — semver `MAJOR.MINOR.PATCH`:

- `PATCH` — фиксы;
- `MINOR` — новые возможности;
- `MAJOR` — несовместимые изменения (например, другой клиент).

Релиз одной командой (из чистой `dev`):

```powershell
.\release.ps1 1.1.0
```

Скрипт:

1. проверяет, что рабочее дерево чистое;
2. переключается на `dev`, подтягивает изменения;
3. требует непустой `## [Unreleased]` в `CHANGELOG.md`;
4. меняет `## Version: X.Y.Z` в TOC (UTF-8 без BOM);
5. превращает `[Unreleased]` в `## [X.Y.Z] - дата` и создаёт новый пустой `[Unreleased]`;
6. коммитит TOC и changelog как `chore(release): vX.Y.Z`, пушит `dev`;
7. создаёт (или переиспользует) PR `dev → main`, в тело кладёт release notes;
8. ждёт CI на PR и мержит его;
9. ставит тег `vX.Y.Z` на `main` и пушит тег;
10. синхронизирует `dev` с `main`.

Тег `v*` запускает `.github/workflows/release.yml`:

- собирает `PrysyaChickenAlert-vX.Y.Z.zip` (папка `PrysyaChickenAlert/` внутри);
- подставляет версию из тега в TOC внутри архива;
- берёт раздел `## [X.Y.Z]` из `CHANGELOG.md` и создаёт GitHub Release с этим текстом
  (если раздела нет — фолбэк на авто-ноты).

## Синхронизация с игрой

Репозиторий — источник истины. В папку игры:

```powershell
.\sync.ps1
```

Затем в игре `/reload`.

## Чего не делать

- Не добавлять боевой лог, `PARTY_KILL`, `UNIT_SPELLCAST_SUCCEEDED` и прочие
  restricted-события без проверки `C_EventUtils.IsEventValid` и теста в игре.
- Не добавлять `GameTooltip:HookScript` без `pcall`.
- Не анкорить secure-панель к окну.
- Не трогать `## Interface` без смены клиента.
- Не коммитить бинарники, `*.zip`, `*.bak`, логи.
  Исключение — ассеты самого аддона: `Textures/*.tga` (иконка) идут в репозиторий.
- Не менять версию вручную в PR.
