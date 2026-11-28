# 0004 — Release notes из CHANGELOG.md

Status: Accepted · Date: 2026-11-28

## Problem Statement

Релизы собирались по тегу, а GitHub Release создавался с авто-нотами: списком
коммитов вроде `fix(settings): ...`. Игроку это ни о чём не говорит: он не видит,
что изменилось в аддоне, и не понимает, стоит ли обновляться. Отдельного файла
с историей изменений нет.

## Solution

В репозитории появляется `CHANGELOG.md` в формате Keep a Changelog.
Каждый PR добавляет строку в раздел `[Unreleased]` на языке игрока.
При релизе `.\release.ps1 X.Y.Z` переносит `[Unreleased]` в раздел
`## [X.Y.Z] - дата`, создаёт новый пустой `[Unreleased]` и коммитит вместе
с версией в TOC. GitHub Actions берёт этот раздел в тело GitHub Release.

## User Stories

1. As a player, I want human-readable release notes, so that I know what changed before updating.
2. As a player, I want notes grouped into Added/Changed/Fixed, so that I can scan them fast.
3. As a maintainer, I want the release to fail when the changelog is empty, so that I don't ship undocumented changes.
4. As a maintainer, I want one place to write notes while doing the work, so that I don't reconstruct them at release time.
5. As a maintainer, I want the PR body to show the release notes, so that the merge is reviewable.
6. As a maintainer, I want a fallback to generated notes, so that an old tag without a section still releases.

## Implementation Decisions

- `CHANGELOG.md` — Keep a Changelog, разделы `Added`, `Changed`, `Fixed`, `Removed`;
  текст по-русски, версии semver.
- `[Unreleased]` — единственное место, куда пишут в PR. Строку добавляет автор изменения.
- `release.ps1`:
  - отказывается работать, если `[Unreleased]` пуст или раздела нет;
  - заменяет заголовок `## [Unreleased]` на `## [Unreleased]` + `## [X.Y.Z] - YYYY-MM-DD`
    (одна замена, сохраняя порядок разделов);
  - коммитит `CHANGELOG.md` и TOC одним релизным коммитом;
  - кладёт тело `[Unreleased]` в описание PR `dev → main`.
- `.github/workflows/release.yml` вырезает `awk`-ом раздел `## [X.Y.Z]` и передаёт
  его в `gh release create --notes-file`; если раздела нет — `--generate-notes`.
- История до 1.0.1 восстановлена по коммитам и specs.

## Testing Decisions

- Локально: `release.ps1` на тестовой версии с заполненным `[Unreleased]` —
  раздел переносится, дата верная, новый `[Unreleased]` пуст.
- Локально: пустой `[Unreleased]` — скрипт падает с понятным сообщением.
- На GitHub: тег → Release, тело совпадает с разделом changelog.
- CI: компиляция Lua 5.1 (release-notes не влияют).

## Out of Scope

- Автоматическая генерация заметок из коммитов.
- Локализация changelog на английский.
- Отдельные release notes для каждой платформы.

## Further Notes

- Формат: https://keepachangelog.com/ru/1.1.0/
- Правило продублировано в `AGENTS.md`, `CONTRIBUTING.md` и PR-шаблоне.
