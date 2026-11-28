# Usage:  .\release.ps1 1.1.0
# Bumps the TOC version, commits, tags vX.Y.Z and pushes main + tag.
# The tag triggers GitHub Actions, which builds the zip and creates a Release.

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Version
)

$ErrorActionPreference = "Stop"

if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    throw 'Version must look like 1.2.3 (semver)'
}

Set-Location $PSScriptRoot

function Invoke-Git {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$GitArgs)
    & git @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw ('git ' + ($GitArgs -join ' ') + ' failed')
    }
}

$branch = (& git rev-parse --abbrev-ref HEAD).Trim()
if ($LASTEXITCODE -ne 0) { throw 'Not a git repository' }
if ($branch -ne 'main') {
    throw ('Release only from the main branch (current: ' + $branch + ')')
}

$dirty = (& git status --porcelain)
if ($dirty) {
    throw 'Working tree is not clean. Commit or stash changes first.'
}

$toc = Join-Path $PSScriptRoot 'PrysyaChickenAlert.toc'
$text = [System.IO.File]::ReadAllText($toc)
if ($text -notmatch '(?m)^## Version:') {
    throw 'TOC has no ## Version line'
}
$text = [regex]::Replace($text, '(?m)^## Version:.*$', ('## Version: ' + $Version))
[System.IO.File]::WriteAllText($toc, $text, (New-Object System.Text.UTF8Encoding($false)))

Invoke-Git add 'PrysyaChickenAlert.toc'
Invoke-Git commit -m ('chore(release): v' + $Version)
Invoke-Git tag -a ('v' + $Version) -m ('Prysya Chicken Alert ' + $Version)
Invoke-Git push origin main
Invoke-Git push origin ('v' + $Version)

Write-Host ''
Write-Host ('Done: v' + $Version + ' pushed.') -ForegroundColor Green
Write-Host 'GitHub Actions will build the release: https://github.com/Prysya/chicken-alert/actions'
