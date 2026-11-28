# Как контрибьютить

Коротко: изменения — через PR, версии — через `release.ps1`.

## Спека

Перед кодом — спека в `specs/NNNN-короткое-имя.md` по шаблону `specs/TEMPLATE.md`.
В PR — ссылка на спеку. Значимые решения — отдельным ADR в `docs/decisions/`.

## Ветки

- `main` — стабильная, релизная;
- `feature/<имя>` — новая функциональность;
- `fix/<имя>` — исправления;
- `docs/<имя>` — документация.

## Процесс

```powershell
git switch -c feature/my-change
# ... правки ...
.\sync.ps1          # скопировать в папку игры
# в игре /reload и проверить
git add .
git commit -m "feat: что сделано"
git push -u origin feature/my-change
```

Дальше — Pull Request в `main`. CI (`.github/workflows/ci.yml`) проверяет, что Lua
компилируется. Мерж — после зелёного CI.

## Версии и релиз

Версию в `## Version` в TOC в PR не меняем. Релиз делает мейнтейнер:

```powershell
.\release.ps1 1.2.0
```

Скрипт поднимет версию, поставит тег `v1.2.0` и запушит. GitHub Actions соберёт
`PrysyaChickenAlert-v1.2.0.zip` и создаст Release.

## Перед PR

- `lua5.1 -e "assert(loadfile('PrysyaChickenAlert.lua'))"` (или CI);
- `/reload`, `/chicken debug`, ошибок в BugSack нет;
- скриншот, если менялся UI.
