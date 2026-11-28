# Как контрибьютить

Коротко: спека → ветка от `dev` → PR в `dev` → тест → релиз командой.

## Спека

Перед кодом — спека в `specs/NNNN-короткое-имя.md` по шаблону `specs/TEMPLATE.md`.
В PR — ссылка на спеку. Значимые решения — отдельным ADR в `docs/decisions/`.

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

Версию в `## Version` в TOC в PR не меняем. После теста на `dev` мейнтейнер делает релиз:

```powershell
.\release.ps1 1.2.0
```

Скрипт поднимет версию на `dev`, сделает PR `dev → main`, дождётся CI, смержит,
поставит тег `v1.2.0` и запушит. GitHub Actions соберёт zip и Release.

## Перед PR

- `lua5.1 -e "assert(loadfile('PrysyaChickenAlert.lua'))"` (или CI);
- `/reload`, `/chicken debug`, ошибок в BugSack нет;
- скриншот, если менялся UI.
