# 0009 — Обязательное ревью PR субагентами

Status: Accepted · Date: 2026-11-30

## Problem Statement

PR мержились после зелёного CI, но без содержательного ревью: CI проверяет только
компиляцию Lua, а не соответствие правилам клиента, спеке и стилю проекта. Ошибки
вроде сравнения секретных значений или забытого changelog ловятся уже в игре.

## Solution

Каждый PR **feature/fix → dev** перед мержем проходит ревью **двумя субагентами
параллельно**: Standards (правила проекта и клиента) и Spec (соответствие задаче).
Запуск — команда `/review-pr`; итог публикуется комментарием в PR.
Без двух пройденных ревью PR в `dev` не мержится, даже если CI зелёный.
Релизный PR `dev → main` отдельного ревью не требует: его содержимое уже прошло
ревью в `dev` и протестировано; для него достаточно CI.

## User Stories

1. As a maintainer, I want every feature/fix PR reviewed by subagents, so that client-specific mistakes are caught before merge.
2. As a maintainer, I want standards and spec checked separately, so that neither is skipped.
3. As a maintainer, I want the review posted on the PR, so that the decision is visible.
4. As a maintainer, I want blockers fixed and re-reviewed, so that "approved" means something.
5. As a maintainer, I do not want to re-review `dev → main`, so that releases are not blocked by a duplicate review of already-approved code.

## Implementation Decisions

- Команда `.opencode/commands/review-pr.md` требует два отдельных субагента
  (Standards + Spec) с коротким чек-листом, не inline-ревью.
- Бюджет ревью: только диф и затронутые файлы, ≤ 8 инструментальных вызовов на
  ревьюера, ответ ≤ 5 пунктов с `file:line`; тесты/линтеры не запускаются (CI).
- Standards проверяет: Lua 5.1, табы, UTF-8 без BOM, запрет `COMBAT_LOG_EVENT_UNFILTERED`
  и `PARTY_KILL`, secure-панель, `pcall` для защищённых API, секретные значения,
  настройки, changelog, версию TOC.
- Spec проверяет: реализацию против `specs/NNNN-*.md`, отсутствие лишнего,
  обновление спеки/ADR/CHANGELOG.
- Итог — комментарий в PR через `gh pr comment`; блокеры исправляются,
  затронутое ревью перезапускается.
- Правило зафиксировано в `AGENTS.md`, `CONTRIBUTING.md` и PR-шаблоне.
- **Гейты:** перед пушем исправлений спросить, протестировано ли; после APPROVE
  не мержить автоматически, а спросить «Можно мержить?». Пуш и мерж — отдельные
  вопросы, без «да» от пользователя не выполняются.
- Область действия — только PR в `dev`. Релиз `dev → main` создаётся из уже
  отревьюенного `dev`, ревью не дублируется (иначе релиз блокируется дважды).

## Testing Decisions

- Прогон на живом PR: два субагента, вердикт, комментарий в PR.
- Проверка, что без ревью PR в `dev` не мержится (правило в AGENTS).
- Релизный PR проходит только CI.
- CI остаётся обязательным, но недостаточным для feature/fix PR.

## Out of Scope

- Автоматический запуск ревью из GitHub Actions (нужен внешний раннер с моделью).
- Формальные approve-ревью от GitHub-аккаунтов.

## Further Notes

- Две оси ревью (Standards и Spec) запускаются параллельно, чтобы не ждать дважды.
- Для мелких правок docs в `dev` ревью всё равно запускается — правило без исключений.
