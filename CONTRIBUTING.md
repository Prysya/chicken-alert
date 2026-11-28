# Как контрибьютить

Коротко: спека → ветка от `dev` → PR в `dev` → тест → релиз командой.

## Спека

Перед кодом — спека в `specs/NNNN-короткое-имя.md` по шаблону `specs/TEMPLATE.md`.
В PR — ссылка на спеку. Значимые решения — отдельным ADR в `docs/decisions/`.

## Release notes

Любое изменение поведения попадает в `CHANGELOG.md`, в раздел `## [Unreleased]`,
в подходящую подсекцию: `Added`, `Changed`, `Fixed`, `Removed`. Пиши строку
с точки зрения игрока: что он увидит, а не какой файл поменялся.

`release.ps1` при выпуске версии превращает `[Unreleased]` в раздел
`## [X.Y.Z] - дата` и создаёт новый пустой `[Unreleased]`. GitHub Actions берёт
этот раздел в тело GitHub Release. Если `[Unreleased]` пуст — релиз не запустится.

## Ветки

- **`main`** — стабильная версия, только релизы и теги. Прямой пуш запрещён
  (branch protection), изменения — через PR из `dev`.
- **`dev`** — интеграция и тестирование, сюда сливаются фичи и фиксы.
- **`feature/<имя>`** — новая функциональность, ветвится от `dev`.
- **`fix/<имя>`** — исправление бага, ветвится от `dev`.
- **`docs/<имя>`** — документация, тоже в `dev`.

## Процесс

```powershell
git switch dev
git pull
git switch -c feature/my-change
# ... правки ...
.\sync.ps1          # скопировать в папку игры
# в игре /reload и проверить
git add .
git commit -m "feat: что сделано"
git push -u origin feature/my-change
```

Дальше — Pull Request в **`dev`**. CI (`.github/workflows/ci.yml`) проверяет, что Lua
компилируется. Мерж — после зелёного CI.

## Версии и релиз

**Релизы пачками:** несколько фич/фиксов копятся в `dev`, тестируются, и только потом
делается один релиз. По каждой микрофиче релиз не выкатываем.

Версию в `## Version` в TOC в PR не меняем. После теста на `dev` мейнтейнер делает релиз:

```powershell
.\release.ps1 1.2.0
```

Скрипт поднимет версию на `dev`, перенесёт `[Unreleased]` из `CHANGELOG.md`
в раздел версии, сделает PR `dev → main`, дождётся CI, смержит,
поставит тег `v1.2.0` и запушит. GitHub Actions соберёт zip и Release
с текстом из changelog.

## Перед PR

- `lua5.1 -e "assert(loadfile('PrysyaChickenAlert.lua'))"` (или CI);
- `/reload`, `/chicken debug`, ошибок в BugSack нет;
- скриншот, если менялся UI.
