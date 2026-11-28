# Запуск:  .\release.ps1 1.1.0
# Делает: бамп версии в TOC -> коммит -> тег vX.Y.Z -> пуш main и тега.
# Тег запускает GitHub Actions, который соберёт zip и создаст Release.

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Version
)

$ErrorActionPreference = "Stop"

if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    throw "Версия должна быть вида 1.2.3 (semver)"
}

Set-Location $PSScriptRoot

function Invoke-Git {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$GitArgs)
    & git @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "git $($GitArgs -join ' ') завершился с ошибкой"
    }
}

$branch = (& git rev-parse --abbrev-ref HEAD).Trim()
if ($LASTEXITCODE -ne 0) { throw "Это не git-репозиторий" }
if ($branch -ne "main") {
    throw "Релиз делается только из ветки main (сейчас: $branch)"
}

$dirty = (& git status --porcelain)
if ($dirty) {
    throw "Рабочее дерево не чистое. Сначала закоммить или убери изменения."
}

$toc = Join-Path $PSScriptRoot "PrysyaChickenAlert.toc"
$text = [System.IO.File]::ReadAllText($toc)
if ($text -notmatch '(?m)^## Version:') {
    throw "В TOC нет строки ## Version"
}
$text = [regex]::Replace($text, '(?m)^## Version:.*$', "## Version: $Version")
[System.IO.File]::WriteAllText($toc, $text, (New-Object System.Text.UTF8Encoding($false)))

Invoke-Git add "PrysyaChickenAlert.toc"
Invoke-Git commit -m "chore(release): v$Version"
Invoke-Git tag -a "v$Version" -m "Prysya Chicken Alert $Version"
Invoke-Git push origin main
Invoke-Git push origin "v$Version"

Write-Host ""
Write-Host "Готово: v$Version запушен." -ForegroundColor Green
Write-Host "GitHub Actions соберёт релиз: https://github.com/Prysya/chicken-alert/actions"
