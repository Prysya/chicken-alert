# 0010 — Изменяемый размер окна, строки по высоте и скролл

Status: Accepted · Date: 2026-12-01

## Problem Statement

Окно фиксированного размера и максимум 8 строк. В массовом PvP врагов больше —
часть не видна, а окно нельзя ни сузить, ни растянуть под себя. Внизу нет
информации о радиусе, в шапке нет быстрых кнопок блокировки и настроек.

## Solution

Окно тянется за грип в правом нижнем углу (как в Details), ширина и высота
сохраняются. Число строк определяется высотой: сколько влезло по высоте — столько
и показывается; если врагов больше — работает колесо мыши и тонкий ползунок справа.
В футере слева — число врагов и текущий радиус, справа — грип. В шапке справа —
замок (блокировка перетаскивания и ресайза) и шестерёнка (настройки).
В настройках появляются «Высота строки» и «Радиус, м».

## User Stories

1. As a player, I want to resize the window by dragging its bottom-right corner, so that it fits my UI.
2. As a player, I want the number of enemy rows to follow the window height, so that I don't waste space.
3. As a player, I want to scroll the list with the mouse wheel, so that I can see all enemies.
4. As a player, I want a thin scrollbar, so that I see when there is more below.
5. As a player, I want to set the row height, so that the list matches my other addons.
6. As a player, I want the enemy count and radius in the footer, so that I know the current detection range.
7. As a player, I want a lock button in the header, so that I don't resize or drag the window by accident.
8. As a player, I want a gear button in the header, so that I open settings in one click.
9. As a player, I want the size and row height saved, so that they survive relogin.
10. As a player, I want scrolling frozen during combat, so that a click never targets the wrong player.

## Implementation Decisions

- Размер: `db.width` / `db.height`, по умолчанию 238×124 (5 строк по 16).
  Минимум 190×(+1 строка), максимум 460×(~24 строки).
- `db.height` — **желаемая** высота: визуально окно снапится к строкам, но
  сохранённое значение не перезаписывается, чтобы смена высоты строки туда-обратно
  не теряла строки.
- Геометрия: `HEADER_H=20`, `ROWS_TOP=26`, `FOOTER_H=18`;
  `rows = floor((height - ROWS_TOP - FOOTER_H) / rowHeight)`.
  При отпускании грипа высота снапится к `ROWS_TOP + rows*rowHeight + FOOTER_H`.
- Пул secure-кнопок — 24 (`BAR_POOL`), создаётся один раз. Видимые строки
  определяются высотой; лишние кнопки `alpha 0` и без мыши (вне боя).
- Панель целей: ширина = ширина окна − 12, высота = `rows * rowHeight`,
  позиция — верх окна − `ROWS_TOP`; всё пересчитывается только вне боя.
- Скролл: `scrollOffset` — индекс первого видимого врага. Колесо на окне и на
  строках; шаг 1 строка. В бою скролл заблокирован: макросы secure-кнопок нельзя
  менять, поэтому видимая страница фиксируется (согласовано с пользователем).
- Ползунок — тонкая полоса 3 px справа от списка, высота бегунка пропорциональна
  видимым строкам; показывается только если врагов больше, чем строк.
- Футер: слева `Врагов: N · радиус R м`, справа грип 16×16 (две диагональные
  линии, как у AceGUI/Details).
- Шапка: слева название; справа шестерёнка (`UI-OptionsButton` → настройки)
  и замок (`LockButton-Locked-Up` / `LockButton-Unlocked-Up`). Замок = `db.locked`:
  блокирует и перетаскивание, и ресайз; иконка синхронизируется при клике,
  из настроек и из `/chicken lock|unlock`.
- Настройки: «Высота строки» 14–28 px (default 16) и «Радиус, м» 20–60 (default 60).
  Радиус применяется к `nameplateDistance` / `nameplateMaxDistance` и к футеру;
  `/chicken range N` пишет `db.range`.
- Высота окна больше не растёт от числа врагов: размер фиксирован, лишнее — скролл.
- При смене высоты строки или ресайзе панель и строки пересобираются только вне боя;
  в бою изменения откладываются до `PLAYER_REGEN_ENABLED` (как сейчас с macrotext).

## Testing Decisions

- В игре: тянуть грип — окно меняет ширину/высоту, число строк меняется, размер
  сохраняется после `/reload`.
- Врагов больше, чем строк — колесо листает, ползунок показывает позицию.
- В бою колесо не листает; клики берут только видимых.
- Замок блокирует перетаскивание и ресайз; шестерёнка открывает настройки.
- «Высота строки» 14/28 пересобирает список без ошибок.
- Радиус в футере совпадает с настройкой и `/chicken range`.
- Мок-тест: размеры/строки считаются, макросы назначаются видимым врагам.
- CI: компиляция Lua 5.1.

## Out of Scope

- Горизонтальный скролл и колонки.
- Изменение размера в бою.
- Свободная (не снапнутая к строкам) высота.

## Further Notes

- Скролл в бою сознательно нельзя: это ограничение secure-кнопок, а не лень.
- В бою тексты видимых строк обновляются, но `macrotext` остаётся с момента до боя —
  клик ведёт в того, на кого кнопка была настроена; новые враги за пределами страницы
  недоступны до конца боя.
- Пул 24 строки — компромисс между памятью и максимальной высотой.
