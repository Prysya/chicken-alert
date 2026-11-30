# Copies the addon from this repository into the game AddOns folder.
# Usage:  powershell -ExecutionPolicy Bypass -File .\sync.ps1
# Custom path:  .\sync.ps1 -GamePath "D:\...\Interface\AddOns\PrysyaChickenAlert"

param(
    [string]$GamePath = "D:\Games\World of Warcraft\_forever_\Interface\AddOns\PrysyaChickenAlert"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $GamePath)) {
    New-Item -ItemType Directory -Force -Path $GamePath | Out-Null
}

Copy-Item -Path (Join-Path $PSScriptRoot "PrysyaChickenAlert.lua") -Destination $GamePath -Force
Copy-Item -Path (Join-Path $PSScriptRoot "PrysyaChickenAlert.toc") -Destination $GamePath -Force

$textures = Join-Path $PSScriptRoot "Textures"
if (Test-Path $textures) {
    Copy-Item -Path $textures -Destination $GamePath -Recurse -Force
}

Write-Host "Copied to $GamePath"
Write-Host "In game: /reload"
