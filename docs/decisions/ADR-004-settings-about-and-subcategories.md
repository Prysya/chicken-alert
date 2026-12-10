# ADR-004: Настройки как в Clique — About + подкатегории

## Status
Accepted

## Date
2026-11-28

## Context

Клиент использует современный Blizzard Settings API (`Settings.RegisterCanvasLayoutCategory`,
`Settings.RegisterCanvasLayoutSubcategory`, `Settings.OpenToCategory`).
Пользователь попросил оформление «как в Clique»: главная страница с автором и версией,
а настройки — по категориям. Внешние библиотеки (Ace3) в аддоне не используются.

## Decision

- Главная категория «Prysya Chicken Alert» — страница About: название, описание,
  автор/версия/интерфейс из TOC (`GetAddOnMetadata`), кнопка «Проверить алерт»
  (показывает баннер, а не окно — см. спеку 0007).
- Подкатегории: «Общие», «Оповещения», «Поведение», «Статистика».
- Виджеты — стандартные (`InterfaceOptionsCheckButtonTemplate`,
  `UIPanelButtonTemplate`, `SettingsListSectionHeaderTemplate`,
  `DropdownButton` + `WowStyle1DropdownTemplate`), без AceConfig.
- Все фреймы настроек создаются **с уникальным глобальным именем**.
  Безымянный фрейм ломает `$parent`-регионы шаблонов: галочка рисуется, но её
  текстура и подпись не находятся, и страница выглядит как «ни одной галочки».
- Регистрация обёрнута в `pcall`; если Settings недоступен — фолбэк на
  `InterfaceOptions_AddCategory`.

## Alternatives Considered

### Одна длинная страница
- Pros: проще.
- Cons: не то, что просили; сложно найти настройку.
- Rejected.

### AceConfig / AceGUI
- Pros: быстро, дерево из коробки.
- Cons: тянет библиотеки в репозиторий и вес аддона.
- Rejected: аддон намеренно без зависимостей.

## Consequences

- Автор/версия всегда совпадают с TOC.
- Страницы настроек выглядят как нативные: крупный заголовок, секции, галочки
  `InterfaceOptionsCheckButtonTemplate`, ровные отступы.
- Часть настроек применяется сразу, часть — по `/reload` (иконка миникарты, имя кнопки
  для MinimapButtonButton).
- При смене API Settings достаточно поправить регистрацию в одном месте.
