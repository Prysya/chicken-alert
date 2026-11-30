# 0006 — Иконка петуха

Status: Accepted · Date: 2026-11-28

## Problem Statement

У аддона стандартная иконка лупы (`INV_Misc_Spyglass_03`): она не говорит ни о
названии, ни о теме. На миникарте и в списке аддонов хочется узнаваемого петуха.

## Solution

Своя иконка: пиксельный петух в тёплой палитре (белое тело, красный гребень,
оранжевый клюв и лапы), нарисованный с нуля. Используется и на кнопке у миникарты,
и как `IconTexture` в TOC.

## User Stories

1. As a player, I want a rooster icon on the minimap, so that I find the addon at a glance.
2. As a player, I want the addon list to show the same icon, so that it is recognizable everywhere.
3. As a player, I want transparent corners, so that the icon doesn't look like a square sticker.
4. As a maintainer, I want the icon inside the addon folder, so that the release zip is self-contained.

## Implementation Decisions

- Рисунок — 32×32 логических пикселя, увеличение ×4 (128×128), 32-битный TGA (BGRA)
  с альфой, строки снизу вверх (стандартный порядок TGA).
- Арт оригинальный, сгенерирован кодом (скрипт не входит в аддон); чужие спрайты
  и лицензированные ассеты не используются.
- Файл: `Textures/RoosterIcon.tga`; путь в Lua и TOC —
  `Interface\AddOns\PrysyaChickenAlert\Textures\RoosterIcon`.
- `SetTexCoord` не применяется: прозрачные поля уже входят в текстуру.
- `sync.ps1` копирует папку `Textures`, `release.yml` кладёт её в zip.

## Testing Decisions

- В игре: у миникарты и в списке аддонов виден петух, углы прозрачные.
- `/reload` не ломает текстуру, ошибок в BugSack нет.
- Сборка релиза содержит `Textures/RoosterIcon.tga`.

## Out of Scope

- Анимация иконки, BLP-конвертация, разные иконки для фракций.
- Настройка иконки пользователем.

## Further Notes

- При желании иконку можно заменить, не трогая код: достаточно перезаписать TGA
  с тем же именем.
