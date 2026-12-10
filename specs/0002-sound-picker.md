# 0002 — Выбор звука для событий

Status: Accepted · Date: 2026-11-28

## Problem Statement

Звуки для событий были жёстко зашиты: «вас взяли в цель» — тревога, «рядом PvP» — пинг.
Игрок не может подобрать звук под себя: кому-то тревога слишком громкая, кому-то пинг
не слышно в бою. Отключить звук можно, выбрать другой — нельзя.

## Solution

В настройках, в категории «Оповещения», у каждого звукового события появляется строка:
галочка включения, выпадающий список звуков, кнопка «Плей» и кнопка «Сохранить».
Выбор в списке сразу проигрывается, «Плей» повторяет выбранный звук, «Сохранить»
записывает его в профиль. Так же устроен выбор звука в WeakAuras.

События: «вас атакуют», «рядом PvP», «рядом новый враг», «вас взяли в цель».
Включение/выключение звука остаётся отдельной галочкой.

## User Stories

1. As a player, I want a dropdown with sound names, so that I can see all choices at once.
2. As a player, I want to choose the sound for "someone targeted me", so that I notice it immediately.
3. As a player, I want to choose the sound for "PvP nearby", so that it differs from the targeted warning.
4. As a player, I want a Play button, so that I can preview the chosen sound without waiting for the event.
5. As a player, I want a Save button, so that a mis-click in the list doesn't change my profile.
6. As a player, I want the chosen sounds saved, so that they survive `/reload` and relogin.
7. As a player, I want to keep the on/off toggle separate from the sound choice, so that I can mute an event without losing the selected sound.
8. As a player, I want a small set of built-in sounds, so that I don't need external files.
9. As a player, I want the dropdown to show the current sound, so that I see the setting at a glance.
10. As a player, I want the same picker for all four sound events, so that the behavior is consistent.

## Implementation Decisions

- Список звуков — фиксированный набор ключей `SOUNDKIT` (тревога, пинг, щелчки, квест,
  приглашение, LFG, босс, окно) с файловым фолбэком для старых клиентов.
- Выбор хранится в SavedVariables: `soundChoices.<event>` = ключ звука.
- Выпадающий список — `DropdownButton` + `WowStyle1DropdownTemplate` (нативный вид).
  Если шаблон недоступен, остаётся кнопка-переключатель.
- Выбор в списке и «Плей» играют звук, но не пишут в профиль; «Сохранить» пишет
  `soundChoices.<event>`. При открытии страницы выбор сбрасывается к сохранённому.
- Воспроизведение — одна функция `PlaySoundKey(key)`: сначала `SOUNDKIT`,
  иначе `PlaySoundFile`.
- Все четыре события используют один и тот же список и одну функцию.

## Testing Decisions

- Проверка в игре: открыть настройки → «Оповещения», раскрыть каждый список,
  выбрать звук — он играет сразу; «Плей» повторяет; «Сохранить» пишет в профиль.
- `/reload` — сохранённые звуки на месте; несохранённый выбор сбрасывается.
- Спровоцировать события: цель на игроке, PvP рядом, новый враг — играет выбранный звук.
- Галочка выключения по-прежнему глушит событие, не сбрасывая выбор.
- CI: компиляция Lua 5.1.

## Out of Scope

- Загрузка своих звуковых файлов.
- Регулировка громкости внутри аддона.
- Отдельные звуки для конкретных игроков.
- Дерево «Sound Kits / Sound Files», как в WeakAuras.

## Further Notes

- Список звуков легко расширить: добавить запись в `SOUND_CHOICES`.
- Если на клиенте нет `SOUNDKIT`-ключа, играет файловый фолбэк.

