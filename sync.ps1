# Копирует аддон из этого репозитория в папку игры.
# Запуск:  powershell -ExecutionPolicy Bypass -File .\sync.ps1
# Можно передать свой путь:  .\sync.ps1 -GamePath "D:\...\Interface\AddOns\PrysyaChickenAlert"

param(
    [string]$GamePath = "D:\Games\World of Warcraft\_forever_\Interface\AddOns\PrysyaChickenAlert"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $GamePath)) {
    New-Item -ItemType Directory -Force -Path $GamePath | Out-Null
}

Copy-Item -Path (Join-Path $PSScriptRoot "PrysyaChickenAlert.lua") -Destination $GamePath -Force
Copy-Item -Path (Join-Path $PSScriptRoot "PrysyaChickenAlert.toc") -Destination $GamePath -Force

Write-Host "Скопировано в $GamePath"
Write-Host "В игре: /reload"
