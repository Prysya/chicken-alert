# 0003 — Настройки в стиле нативных страниц

Status: Accepted · Date: 2026-11-28

## Problem Statement

Страницы настроек рисовались вручную на `UICheckButtonTemplate` без имени у фрейма.
На клиенте это даёт пустые чекбоксы: разметка есть, галочек не видно, значения
из SavedVariables не читаются глазами. Плюс вёрстка «стремная»: всё прижато к верху,
нет секций и нормальных отступов, кнопки разного размера.

Хочется, чтобы настройки выглядели как нативные страницы Shortest Path Forever:
крупный заголовок, заголовки секций, аккуратные галочки, ровные отступы.

## Solution

Страницы остаются canvas-категориями (About + подкатегории), но собираются
из тех же шаблонов, что и нативные настройки:

- заголовок страницы — `GameFontHighlightHuge`;
- секции — `SettingsListSectionHeaderTemplate` + `CreateSettingsListSectionHeaderInitializer`;
- галочки — `InterfaceOptionsCheckButtonTemplate` **с именем фрейма** и своей подписью;
- кнопки — `UIPanelButtonTemplate`, один размер;
- шаговые поля (секунды) — компактные «- / значение / +».

Каждая страница обновляет значения из `db` при показе, поэтому настройки всегда
соответствуют сохранённым.

## User Stories

1. As a player, I want to see checked boxes for the options that are on, so that I trust the settings page.
2. As a player, I want options grouped under headings, so that I find them quickly.
3. As a player, I want the page to reflect my saved settings every time I open it, so that it never lies.
4. As a player, I want the same widget style as other Forever addons, so that it doesn't look foreign.
5. As a player, I want the settings page to survive a missing Settings API, so that the addon still loads.

## Implementation Decisions

- Стиль повторяет canvas-страницу ForeverCore (Shortest Path Forever): отступ 16,
  высота секции 45, галочка 28, кнопка 36.
- Все создаваемые фреймы получают уникальное глобальное имя
  (`PrysyaChickenAlert<Prefix><N>`): шаблоны используют `$parent`-имена для своих
  текстур и шрифтов, у безымянного фрейма галочка не отрисовывается.
- `SettingsListSectionHeaderTemplate` и `CreateSettingsListSectionHeaderInitializer`
  опциональны: без них секция рисуется обычным `GameFontNormal`.
- Регистрация категорий остаётся в `pcall`; при отсутствии `Settings` работает
  старый `InterfaceOptions_AddCategory`.

## Testing Decisions

- В игре: открыть каждую подкатегорию — галочки видны и соответствуют сохранённым
  значениям; переключение сохраняется после `/reload`.
- Секции и отступы не наезжают друг на друга при 560 px ширины.
- CI: компиляция Lua 5.1.

## Out of Scope

- Переход на `Settings.RegisterVerticalLayoutCategory` (нативные строки): canvas
  нужен, чтобы держать кнопки Play/Save рядом с выпадающим списком звуков.
- Скроллbar для очень длинных страниц — страницы короткие.

## Further Notes

- Причина пустых галочек зафиксирована в ADR-004 (обновлён).
- Спека 0002 описывает выбор звуков, который использует эту вёрстку.
