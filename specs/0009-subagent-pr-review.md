# 0009 — Обязательное ревью PR субагентами

Status: Accepted · Date: 2026-11-30

## Problem Statement

PR мержились после зелёного CI, но без содержательного ревью: CI проверяет только
компиляцию Lua, а не соответствие правилам клиента, спеке и стилю проекта. Ошибки
вроде сравнения секретных значений или забытого changelog ловятся уже в игре.

## Solution

Каждый PR перед мержем проходит ревью **двумя субагентами параллельно**:
Standards (правила проекта и клиента) и Spec (соответствие задаче).
Запуск — команда `/review-pr`; итог публикуется комментарием в PR.
Без двух пройденных ревью PR не мержится, даже если CI зелёный.

## User Stories

1. As a maintainer, I want every PR reviewed by subagents, so that client-specific mistakes are caught before merge.
2. As a maintainer, I want standards and spec checked separately, so that neither is skipped.
3. As a maintainer, I want the review posted on the PR, so that the decision is visible.
4. As a maintainer, I want blockers fixed and re-reviewed, so that "approved" means something.
5. As a maintainer, I want the rule to apply to release PRs too, so that `dev → main` is not a blind merge.

## Implementation Decisions

- Команда `.opencode/commands/review-pr.md` запускает skill `code-review`
  и требует два отдельных субагента (Standards + Spec), не inline-ревью.
- Standards проверяет: Lua 5.1, табы, UTF-8 без BOM, запрет `COMBAT_LOG_EVENT_UNFILTERED`
  и `PARTY_KILL`, secure-панель, `pcall` для защищённых API, секретные значения,
  настройки, changelog, версию TOC.
- Spec проверяет: реализацию против `specs/NNNN-*.md`, отсутствие лишнего,
  обновление спеки/ADR/CHANGELOG.
- Итог — комментарий в PR через `gh pr comment`; блокеры исправляются,
  затронутое ревью перезапускается.
- Правило зафиксировано в `AGENTS.md`, `CONTRIBUTING.md` и PR-шаблоне.

## Testing Decisions

- Прогон на живом PR: два субагента, вердикт, комментарий в PR.
- Проверка, что без ревью PR не мержится (правило в AGENTS).
- CI остаётся обязательным, но недостаточным.

## Out of Scope

- Автоматический запуск ревью из GitHub Actions (нужен внешний раннер с моделью).
- Формальные approve-ревью от GitHub-аккаунтов.

## Further Notes

- Skill `code-review` уже умеет запускать две оси ревью параллельно.
- Для мелких правок docs ревью всё равно запускается — правило без исключений.
