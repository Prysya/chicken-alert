# 0005 — Окно: только полоски врагов

Status: Accepted · Date: 2026-11-28

## Problem Statement

В окне есть блок «кто кого взял в цель»: две плашки и «VS» между ними. Он занимает
почти половину высоты, дублирует то, что и так показывает алерт, и мешает быстро
прочитать список. Нужен компактный список: тёмная строка-полоска на каждого
врага, ник цветом класса, уровень и счёт.

## Solution

Блок «кто кого» убирается из окна полностью. Под шапкой сразу идёт список:
каждая строка — тёмная полоска (как health bar), ник цветом класса, справа
уровень и счёт побед/поражений. Клик по полоске по-прежнему берёт врага в цель.
Подвал с зоной и «PvP: вкл/выкл» тоже убран: он дублировал информацию, которую
и так видно по неймплейтам и статусу PvP.
Алерты «вас взяли в цель» и «рядом PvP» остаются: они всплывают баннером.

## User Stories

1. As a player, I want to see only enemy bars, so that the window is compact and scannable.
2. As a player, I want my class-colored nickname on a dark bar, so that I recognize the class without a wall of color.
3. As a player, I want the name on the left and level plus score on the right, so that the row is easy to read.
4. As a player, I want the window to start right under the header, so that there is no empty space.
5. As a player, I want to click a bar to target that enemy, so that targeting still works.
6. As a player, I want the window height to follow the number of bars, so that it doesn't take extra space.
7. As a player, I want the targeting and PvP banners to keep working, so that I don't lose alerts.
8. As a player, I want the pair block gone from the window, so that it doesn't duplicate the banner.
9. As a player, I want no zone/PvP footer, so that the window is only the enemy list.

## Implementation Decisions

- Пара `frame.src` / `frame.dst` / `VS` и функции `MakeChip` / `SetChip` удаляются.
- Подвал с зоной и PvP-статусом удаляется вместе с `ZONE_INFO`, `Colorize`
  и строками локализации. `zoneType` остаётся только для условия «звук нового врага
  в PvP-зоне».
- Строка — secure-кнопка с тёмной подложкой `0.10, 0.10, 0.11` (альфа 0.85), как в
  исходном окне; цвет класса только у ника. Отдельного `StatusBar` и 1 px отступов нет.
- Текст: имя цветом класса с тенью, справа `уровень  победы/поражения  ассисты`;
  счёт побед зелёный, поражений красный, ассисты жёлтые.
- Высота окна: `32 + число_строк * ROW_H`, список начинается сразу под шапкой,
  secure-панель синхронизируется на то же место (`-26` от верха окна).
- `currentEvent` больше не нужен для отрисовки; логика алертов (баннеры и звуки)
  не меняется. `state.lastSignal` по-прежнему держит окно открытым при `alwaysOpen`.
- `ChipSub` остаётся для баннеров, `HealthPercent` — для отладки.

## Testing Decisions

- В игре: окно показывает полоски без блока «кто кого», высота совпадает с числом врагов.
- Цвет ника совпадает с классом (маг — голубой, варлок — фиолетовый и т.д.),
  сама полоска остаётся тёмной.
- Клик по полоске берёт врага в цель; в бою строки обновляются, макрос — после боя.
- Баннеры «вас взяли в цель» и «рядом PvP» работают как раньше, звуки играют.
- CI: компиляция Lua 5.1.

## Out of Scope

- Настройки высоты строки и текстуры полоски — позже, если попросят.
- HP-бар вместо статичной полоски.
- Удаление алертов про цель.

## Further Notes

- Строка — secure-кнопка с тёмной подложкой, ник слева, уровень и счёт справа.
- Спека 0001 описывает старый блок «кто кого»; он заменён этой задачей.
