# 0002 — Выбор звука для событий

Status: Proposed · Date: 2026-11-28

## Problem Statement

Звуки для событий были жёстко зашиты: «вас взяли в цель» — тревога, «рядом PvP» — пинг.
Игрок не может подобрать звук под себя: кому-то тревога слишком громкая, кому-то пинг
не слышно в бою. Отключить звук можно, выбрать другой — нельзя.

## Solution

В настройках, в категории «Оповещения», у каждого звукового события появляется кнопка
с названием текущего звука. Клик по ней переключает на следующий звук и сразу его
проигрывает. Выбор сохраняется.

События: «вас атакуют», «рядом PvP», «рядом новый враг», «вас взяли в цель».
Включение/выключение звука остаётся отдельной галочкой.

## User Stories

1. As a player, I want to choose the sound for "someone targeted me", so that I notice it immediately.
2. As a player, I want to choose the sound for "PvP nearby", so that it differs from the targeted warning.
3. As a player, I want to preview a sound while choosing it, so that I don't have to wait for the event.
4. As a player, I want the chosen sounds saved, so that they survive `/reload` and relogin.
5. As a player, I want to keep the on/off toggle separate from the sound choice, so that I can mute an event without losing the selected sound.
6. As a player, I want a small set of built-in sounds, so that I don't need external files.
7. As a player, I want the sound buttons to show the current sound name, so that I see the setting at a glance.
8. As a player, I want the same picker for all four sound events, so that the behavior is consistent.

## Implementation Decisions

- Список звуков — фиксированный набор ключей `SOUNDKIT` (тревога, пинг, щелчки, квест,
  приглашение, LFG, босс, окно) с файловым фолбэком для старых клиентов.
- Выбор хранится в SavedVariables: `soundChoices.<event>` = ключ звука.
- Воспроизведение — одна функция `PlaySoundChoice(event)`: сначала `SOUNDKIT`,
  иначе `PlaySoundFile`.
- UI — кнопка `UIPanelButtonTemplate` рядом с галочкой; клик циклически меняет звук
  и проигрывает его. Без dropdown, чтобы не зависеть от шаблонов клиента.
- Все четыре события используют один и тот же список и одну функцию.

## Testing Decisions

- Проверка в игре: открыть настройки → «Оповещения», кликнуть по кнопкам звуков —
  каждый клик меняет название и проигрывает звук.
- `/reload` — выбранные звуки сохранились.
- Спровоцировать события: цель на игроке, PvP рядом, новый враг — играет выбранный звук.
- Галочка выключения по-прежнему глушит событие, не сбрасывая выбор.
- CI: компиляция Lua 5.1.

## Out of Scope

- Загрузка своих звуковых файлов.
- Регулировка громкости внутри аддона.
- Отдельные звуки для конкретных игроков.

## Further Notes

- Список звуков легко расширить: добавить запись в `SOUND_CHOICES`.
- Если на клиенте нет `SOUNDKIT`-ключа, играет файловый фолбэк.
