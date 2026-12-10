# 0011 — Звук и «!» для опасных игроков в радиусе

Status: Accepted · Date: 2026-12-06

## Problem Statement

Аддон помнит, кто уже бил или убивал вас, но при появлении такого игрока в радиусе
ничем не выделяет его: приходится смотреть в тултип. Нужно звуковое уведомление
и заметный маркер в строке.

## Solution

Когда в радиусе появляется враг-игрок, у которого в статистике есть смерти
(он убивал вас) или ассисты (он бил вас), играет отдельный звук «опасный игрок рядом».
Перед ником в полоске всегда стоит красный «!» — и для таких игроков, и для тех,
кто бьёт вас прямо сейчас.

Звук настраивается отдельно: «Оповещения» → галочка и выбор звука (как у остальных
событий). По умолчанию включён, звук — тревога.

## User Stories

1. As a player, I want a sound when a player who killed me appears nearby, so that I notice him.
2. As a player, I want a sound when a player who hit me before appears nearby, so that I don't get ambushed.
3. As a player, I want a red "!" before the name, so that I recognize the threat in the list.
4. As a player, I want the marker to stay while the player is in the list, so that history is visible, not just the last 30 seconds.
5. As a player, I want to choose the sound, so that it differs from the new-enemy ping.
6. As a player, I want to turn this alert off, so that the list stays quiet.

## Implementation Decisions

- «Опасный» = `rec.deaths > 0` или `rec.assists > 0` по ключу имени.
- Звук играется при **создании записи врага** (появление в неймплейтах), не чаще
  раза в 30 секунд на игрока и не чаще раза в 2 секунды суммарно (массовый заход).
- Новое событие `threat`: `db.sounds.threat` (default true) и `db.soundChoices.threat`
  (default `RAID_WARNING`), строка в «Оповещениях» через общий `SoundRow`.
- Маркер: `liveMark` (ассист недавно) **или** `historyMark` (deaths/assists в истории).
  Оба рисуют красный `!` перед ником.
- История не сбрасывается при выходе из радиуса: маркер снова появится при возвращении.

## Testing Decisions

- В игре: игрок с `deaths > 0` появляется в неймплейтах — играет звук, в строке «!».
- Игрок без истории — звука нет.
- Повторное появление в течение 30 секунд не спамит.
- Галочка/выбор звука в настройках работают.
- Мок-тест: запись с assists/deaths даёт маркер «!» и вызов звука.

## Out of Scope

- Отдельные звуки для «убивал» и «бил».
- KOS-список и ручное добавление в опасные.
- Алерт на игроков, которых вы убивали (только истории против вас).

## Further Notes

- Счётчики ведутся по имени (ADR-003), поэтому смена ника создаёт новую запись.
- Звук `threat` использует тот же `PlaySoundChoice`, что и остальные события.
