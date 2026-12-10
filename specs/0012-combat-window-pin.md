# 0012 — Окно не пропадает в бою, если уже было показано

Status: Accepted · Date: 2026-12-06

## Problem Statement

Если бой начался при показанном окне, а враги из радиуса ушли, окно скрывается,
но secure-панель целей в бою скрыть нельзя — полоски остаются висеть без фона
и шапки. Выглядит как баг.

## Solution

Если на входе в бой окно было показано, оно остаётся показанным до конца боя,
даже когда врагов в радиусе не осталось. После боя видимость снова считается
по обычному правилу «есть враги рядом».

## User Stories

1. As a player, I want the window to stay during combat if it was already open, so that the target bar doesn't float without a frame.
2. As a player, I want the window to hide after combat when there are no enemies, so that the screen stays clean.
3. As a player, I want no empty window during a mob fight if it wasn't open, so that nothing pops up.

## Implementation Decisions

- `combatWindowPinned` ставится на `PLAYER_REGEN_DISABLED` как `frame:IsShown()`.
- В `Render` при `InCombatLockdown()` и `combatWindowPinned` (и `db.shown`,
  не город/инстанс) `show = true`.
- На `PLAYER_REGEN_ENABLED` флаг снимается; видимость считается заново.
- В бою окно не открывается, если было скрыто (нет врагов на входе в бой):
  `combatView` пуст, строк нет.

## Testing Decisions

- В открытом мире окно с врагом → бой → враг ушёл: окно и панель остаются до конца боя.
- После боя без врагов окно и панель скрываются.
- Бой с мобом без врагов-игроков окно не открывает.
- Мок-тест: `IN_COMBAT` + пустой список после показа → окно остаётся; после регена скрывается.

## Out of Scope

- Ручное закрытие окна в бою.
- Удержание окна после боя.

## Further Notes

- Причина — secure-панель нельзя скрыть в бою; это то же ограничение, что в ADR-002/ADR-006.
