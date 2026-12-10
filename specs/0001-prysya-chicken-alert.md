# 0001 — Prysya Chicken Alert

Status: Partially superseded by 0005 (блок «кто кого» убран, список — полоски), 0007 (окно только при врагах) and 0010 (ресайз, строки по высоте, скролл), 0012 (окно держится в бою) · Date: 2026-11-28

## Problem Statement

Игрок за Орду на PvP-сервере Forever часто не замечает, что рядом появился альянс:
неймплейты сливаются с окружением, звука нет, а в момент нападения уже поздно.
Отдельно раздражает, что нет быстрого способа взять в цель конкретного врага из списка
и нет памяти, с кем уже дрался и с каким счётом.

Нужно компактное окно, которое:

- показывает врагов-игроков рядом;
- подсказывает, когда враг взял вас в цель;
- показывает, что рядом идёт PvP;
- позволяет взять врага в цель кликом;
- помнит счёт убийств/смертей по игрокам.

## Solution

Аддон добавляет одно окно в стиле ElvUI. В открытом мире оно показывает список врагов
рядом, пару «кто бьёт / кого бьют», счёт по каждому игроку и предупреждения. В городах,
инстансах и на БГ окно скрыто; при желании скрывается и когда врагов нет.

Клик по строке списка берёт врага в цель (через secure-кнопку).
Все настройки — в Blizzard Settings, как в Clique: страница About + категории.

## User Stories

1. As a Horde player, I want to see enemy players nearby, so that I can react before they attack.
2. As a player, I want to see each enemy's name, level and class color, so that I can judge the threat.
3. As a player, I want to see enemy HP, so that I know who is weak.
4. As a player, I want the list sorted by newest, so that a freshly appeared enemy is on top.
5. As a player, I want to click a row to target that enemy, so that I don't have to find their nameplate.
6. As a player, I want the target list to show up to 8 enemies and grow with their number, so that a small skirmish fits and a big one doesn't take the whole screen.
7. As a player, I want a loud banner and sound when an enemy targets me, so that I'm not caught off guard.
8. As a player, I want the "targets you" warning repeated no more than once per 12 seconds per player, so that it doesn't spam.
9. As a player, I want to see an "enemy attacks an ally" warning when a fight is happening nearby, so that I can join or avoid it.
10. As a player, I want that warning only when both the enemy and the ally are in combat, so that two players just looking at each other don't trigger it.
11. As a player, I want the pair area to show the enemy and the victim (me or an ally), so that I understand the situation at a glance.
12. As a player, I want to see how many times I killed a player and how many times they killed me, so that I know my history with them.
13. As a player, I want that score in the row and in the tooltip, so that I see it both quickly and in detail.
14. As a player, I want the window to hide in cities, sanctuaries, dungeons, raids and battlegrounds, so that it doesn't clutter PvE and instanced PvP.
15. As a player, I want the window to hide when no enemies are nearby, so that the screen stays clean.
16. As a player, I want an option to always show the window in the open world, so that I can choose between always-on and event-like behavior.
17. As a player, I want to drag the window out of combat and lock it, so that I can place it and not move it accidentally.
18. As a player, I want the target bar to stay attached to the window during combat, so that it doesn't float on screen.
19. As a player, I want a settings page with author and version plus categories, so that I can find options quickly.
20. As a player, I want a minimap icon, so that I can open settings and toggle the window.
21. As a player, I want my position and settings saved, so that I don't configure it every login.
22. As a player, I want no Lua errors or "protected action" warnings in BugSack, so that the addon doesn't break the UI.
23. As a player, I want nameplate distance increased to the maximum, so that I see enemies as early as the client allows.
24. As a player, I want the addon to work without external libraries, so that installing is just one folder.
25. As a player, I want a `/chicken debug` command, so that I can report why the list is empty.
26. As a player, I want ready-to-install zip releases on GitHub, so that updating is simple.

## Implementation Decisions

- Один Lua-файл, TOC `Interface: 16001`, без внешних библиотек.
- Определение игроков — только неймплейты/юниты, без боевого лога (ADR-001).
- Идентичность и статистика — по имени (`Имя-Фамилия`), GUID только если читаемый (ADR-003).
- Окно — обычная рамка, привязана верхним левым углом; до 0010 росло вниз и имело
  до 8 строк, теперь размер задаётся игроком, строк — по высоте (спека 0010).
- Строки списка — secure-кнопки на отдельной панели, панель не дочерняя к окну (ADR-002).
- В открытом мире панель всегда показана; пустые строки прозрачные и без мыши.
- В бою строки обновляются визуально, `macrotext` меняется только вне боя.
- В бою окно не скрывается, чтобы secure-панель не отвязалась.
- Смерти — `PLAYER_DEAD` + death recap; килы — приблизительно по смерти неймплейта,
  пока он был целью и игрок в бою.
- «Вас взяли в цель» — `UnitIsUnit(unit .. "target", "player")`.
- «Рядом PvP» — цель врага — игрок своей фракции, и оба в бою.
- Город — `IsResting()`, инстансы — `IsInInstance()`, радиус — 60 на входе в мир.
- Тултип — через `TooltipDataProcessor`, без `GameTooltip:HookScript`.
- Настройки — Blizzard Settings: About + «Общие», «Оповещения», «Поведение», «Статистика»
  (ADR-004).
- Релиз — тег `vX.Y.Z`, GitHub Actions собирает zip и создаёт Release.

## Testing Decisions

Хороший тест проверяет внешнее поведение, а не внутренние функции: видно ли врага,
скрыто ли окно в городе, появляется ли алерт, нет ли ошибок.

- CI: компиляция `PrysyaChickenAlert.lua` под Lua 5.1, проверка TOC.
- Ручная матрица в игре:
  - открытый мир, враг рядом / далеко / за спиной;
  - цель на враге, клик по строке, клик в бою;
  - город, инстанс, БГ — окно скрыто;
  - «врагов нет» — окно скрыто;
  - враг берёт в цель — баннер и звук;
  - враг бьёт союзника, оба в бою — баннер;
  - `/chicken debug` и `/chicken debug on` дают осмысленный вывод;
  - в BugSack чисто после `/reload`.
- Отдельного автотеста UI нет: поведение завязано на защищённые API и живой клиент.

## Out of Scope

- Точное «кто кого бьёт» по боевому логу — недоступно на клиенте.
- Взятие в цель врагов, появившихся во время боя (ограничение secure-кнопок).
- Поддержка БГ/арен как отдельный режим.
- KOS-листы, анонсы в чат, предупреждения о стелсе — возможные будущие задачи.
- Локализация кроме ruRU/enUS.
- Интеграция с WeakAuras/ElvUI API.

## Further Notes

- ADR-001: почему без боевого лога.
- ADR-002: почему окно и панель целей раздельные.
- ADR-003: почему ключ — имя.
- ADR-004: почему настройки такие.
- Известное ограничение: килы приблизительные; смерти точные.
