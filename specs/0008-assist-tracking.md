# 0008 — Ассисты: кто бил вас, но не убил

Status: Accepted · Date: 2026-11-30

## Problem Statement

В массовом PvP враг может бить вас, но ни он, ни вы никого не убили — в статистике
остаются только килы и смерти, и такой игрок ничем не выделен. Непонятно, кого
из списка нужно убивать в первую очередь.

## Solution

Аддон помечает врагов, которые в бою брали вас в цель: в строке появляется красный
«!», а в тултипе — счёт «Бил вас (ассисты): N». Пометка живёт, пока враг рядом
и недавно наводился на вас. Счёт сохраняется в статистике по имени игрока.

## User Stories

1. As a player, I want to see who attacked me without a kill, so that I know whom to focus.
2. As a player, I want a clear marker on the row, so that I find the attacker in a long list.
3. As a player, I want the assist count in the tooltip, so that I remember repeat offenders.
4. As a player, I want the marker to fade when the enemy stops attacking me, so that the list doesn't stay red forever.
5. As a player, I want to turn the feature off, so that I can keep the list minimal.
6. As a player, I want assists saved per player name, so that they survive relogin and are shared across characters.

## Implementation Decisions

- На Midnight нет боевого лога, поэтому «бил» = враг-игрок **в бою** держал в цели
  вас (`UnitIsUnit(unit .. "target", "player")`) и вы тоже в бою. Это тот же признак,
  что у алерта «вас взяли в цель», но здесь он ещё и записывается.
- Живая пометка: `entry.assistAt` обновляется на каждом скане; красный «!» показывается
  `ASSIST_MARK_TIME` = 30 секунд после последнего такого момента.
- Статистика: `rec.assists` в `db.players` (по имени), +1 не чаще раза в
  `ASSIST_COUNT_COOLDOWN` = 60 секунд на игрока, чтобы переключение цели не накручивало счёт.
- Тултип строки и тултип юнита показывают assists, если включены ассисты и счёт > 0.
- Настройка: «Поведение» → «Ассисты» → галочка «Помечать тех, кто вас бил» (`db.assists`),
  по умолчанию включена.
- Счёт не зависит от килов/смертей: если игрок потом убил вас или вы его — assists
  остаются историей, килы и смерти считаются отдельно.

## Testing Decisions

- В игре: враг в бою берёт вас в цель — в строке «!», в тултипе +1 ассист.
- Перестал брать в цель — через 30 секунд «!» исчезает, счёт остаётся.
- `/reload` — счёт на месте.
- Галочка выключает и «!», и строку в тултипе.
- CI: компиляция Lua 5.1.
- Мок-тест: враг в бою наводится на игрока → в `db.players` появляется `assists >= 1`.

## Out of Scope

- Точное определение урона и «кто именно ударил» — боевой лог на клиенте недоступен.
- Ассисты в смысле «помог убить» (учёт чужих килов).
- Отдельный звук или алерт на ассист.

## Further Notes

- ADR-001 (детект только неймплейтами) дополнен: ассисты тоже приблизительные.
- Порог 30/60 секунд — константы в коде, при необходимости вынесем в настройки.
