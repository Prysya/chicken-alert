# 0007 — Окно только при врагах рядом

Status: Accepted · Date: 2026-11-28

## Problem Statement

Окно могло висеть в открытом мире пустым: за это отвечали две настройки —
«показывать всегда» и «скрывать, если врагов нет». Их легко перепутать, и в итоге
на экране висит пустая рамка. Нужно простое правило: нет врагов — нет окна.

## Solution

Окно показывается только когда рядом есть хотя бы один враг-игрок (и не город,
не инстанс/БГ, и аддон не выключен). Пустая рамка не появляется никогда.
Настройки «показывать всегда» и «скрывать, если пусто» убраны.
Кнопка на странице About теперь «Проверить алерт» — она показывает баннер, а не окно.

## User Stories

1. As a player, I want the window to appear only when an enemy is nearby, so that the screen stays clean.
2. As a player, I want the window to disappear as soon as the last enemy leaves, so that I don't see an empty frame.
3. As a player, I want no confusing show/hide toggles in settings, so that the behavior is obvious.
4. As a player, I want the master on/off switch to still work, so that I can disable the window completely.
5. As a player, I want empty target slots to stay invisible, so that no protected frames show on screen.

## Implementation Decisions

- В `Render`: `show = db.shown and not disabled and not city and (#list > 0)`.
  Ветки `hideWhenEmpty` / `alwaysOpen` и `active` удалены.
- Окно не protected: его можно показывать и скрывать в бою. Поэтому принудительный
  показ в бою убран — раньше из-за него окно всплывало в бою с мобом без игроков.
- Панель целей — отдельная secure-рамка, её нельзя прятать в бою. В открытом мире
  она всегда показана, пустые строки `alpha 0`; это гарантирует, что новая цель
  появится в бою без Show/Hide. Скрывается только мастер-выключателем вне боя.
- Из настроек убраны «Показывать окно всегда в открытом мире» и
  «Скрывать, если врагов рядом нет»; ключи `alwaysOpen` / `hideWhenEmpty`
  удалены из defaults и больше не читаются.
- `/chicken` и ЛКМ по иконке переключают `db.shown` (мастер-выключатель).
- `TestAlert` больше не форсит окно: он только показывает баннер.

## Testing Decisions

- В открытом мире без врагов окно скрыто; панель целей может оставаться показанной,
  но все строки прозрачные.
- Появился враг в бою — строки панели становятся видимыми без Show/Hide панели.
- В бою с мобом без врагов-игроков окно не появляется.
- В городе и в инстансе окно скрыто даже при врагах.
- `/chicken` скрывает/показывает окно (пока есть враги).
- Баннер «Проверить алерт» работает без врагов.
- CI: компиляция Lua 5.1.

## Out of Scope

- Отдельный режим «всегда показывать» (осознанно убран).
- Настройка задержки исчезновения окна (есть `keep` для врагов в списке).

## Further Notes

- Спека 0005 описывает вид окна; эта задача меняет только условие показа.
