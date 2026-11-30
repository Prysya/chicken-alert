# Usage:  .\release.ps1 1.1.0
# Flow: bump version on dev -> push dev -> PR dev->main -> wait CI -> merge
#       -> tag vX.Y.Z on main -> push tag -> sync dev with main.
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

function Invoke-Gh {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$GhArgs)
    $output = & gh @GhArgs
    if ($LASTEXITCODE -ne 0) {
        throw ('gh ' + ($GhArgs -join ' ') + ' failed')
    }
    return $output
}

$dirty = (& git status --porcelain)
if ($dirty) {
    throw 'Working tree is not clean. Commit or stash changes first.'
}

Invoke-Git fetch --all --tags
Invoke-Git switch dev
Invoke-Git pull origin dev

$toc = Join-Path $PSScriptRoot 'PrysyaChickenAlert.toc'
$text = [System.IO.File]::ReadAllText($toc)
$match = [regex]::Match($text, '(?m)^## Version:\s*(.+)$')
if (-not $match.Success) {
    throw 'TOC has no ## Version line'
}
$currentVersion = $match.Groups[1].Value.Trim()

$changelog = Join-Path $PSScriptRoot 'CHANGELOG.md'
$date = Get-Date -Format 'yyyy-MM-dd'
$notes = ''

if ($currentVersion -ne $Version) {
    if (-not (Test-Path $changelog)) {
        throw 'CHANGELOG.md is missing. Add it with an [Unreleased] section.'
    }
    $clText = [System.IO.File]::ReadAllText($changelog)
    $unreleased = [regex]::Match($clText, '(?ms)^## \[Unreleased\][^\r\n]*\r?\n(.*?)(?=^## \[|\z)')
    if (-not $unreleased.Success) {
        throw 'CHANGELOG.md has no ## [Unreleased] section.'
    }
    $notes = $unreleased.Groups[1].Value.Trim()
    if ($notes -eq '') {
        throw 'CHANGELOG.md [Unreleased] is empty. Add release notes before releasing.'
    }

    $tocText = [regex]::Replace($text, '(?m)^## Version:.*$', ('## Version: ' + $Version))
    [System.IO.File]::WriteAllText($toc, $tocText, (New-Object System.Text.UTF8Encoding($false)))

    $nl = if ($clText -match "`r`n") { "`r`n" } else { "`n" }
    $unreleasedHeading = New-Object System.Text.RegularExpressions.Regex('(?m)^## \[Unreleased\][^\r\n]*$')
    $clText = $unreleasedHeading.Replace(
        $clText,
        ('## [Unreleased]' + $nl + $nl + '## [' + $Version + '] - ' + $date),
        1
    )
    [System.IO.File]::WriteAllText($changelog, $clText, (New-Object System.Text.UTF8Encoding($false)))

    Invoke-Git add 'PrysyaChickenAlert.toc' 'CHANGELOG.md'
    Invoke-Git commit -m ('chore(release): v' + $Version)
    Invoke-Git push origin dev
}
else {
    Write-Host ('TOC is already at v' + $Version + ', skipping bump')
    # Re-run after a partial failure: take notes from the version section itself.
    if (Test-Path $changelog) {
        $clText = [System.IO.File]::ReadAllText($changelog)
        $section = [regex]::Match(
            $clText,
            ('(?ms)^## \[' + [regex]::Escape($Version) + '\][^\r\n]*\r?\n(.*?)(?=^## \[|\z)')
        )
        if ($section.Success) {
            $notes = $section.Groups[1].Value.Trim()
        }
    }
    if ($notes -eq '') {
        Write-Host ('WARNING: no changelog section for v' + $Version + '; PR body will be short.') -ForegroundColor Yellow
    }
}

# PR dev -> main (reuse an open one)
$prBody = 'Release v' + $Version
if ($notes -ne '') {
    $prBody = $prBody + "`n`n" + $notes
}
$existing = & gh pr list --base main --head dev --state open --json number --jq '.[0].number'
if (-not $existing -or $existing -eq '') {
    Invoke-Gh pr create --base main --head dev --title ('Release v' + $Version) --body $prBody | Out-Null
}

# Wait until CI checks appear on the PR and finish
$checksPassed = $false
for ($attempt = 1; $attempt -le 40; $attempt++) {
    $output = & gh pr checks --watch 2>&1
    if ($LASTEXITCODE -eq 0) {
        $checksPassed = $true
        break
    }
    if (($output -join ' ') -match 'no checks reported') {
        Start-Sleep -Seconds 5
        continue
    }
    throw ('CI checks failed on the release PR: ' + ($output -join ' '))
}
if (-not $checksPassed) {
    throw 'CI checks did not appear on the release PR in time.'
}

Invoke-Gh pr merge dev --merge | Out-Null

Invoke-Git switch main
Invoke-Git pull origin main
Invoke-Git tag -a ('v' + $Version) -m ('Prysya Chicken Alert ' + $Version)
Invoke-Git push origin ('v' + $Version)

# Keep dev in sync with main
Invoke-Git switch dev
Invoke-Git merge main
Invoke-Git push origin dev

Write-Host ''
Write-Host ('Done: v' + $Version + ' tagged and pushed.') -ForegroundColor Green
Write-Host 'GitHub Actions will build the release: https://github.com/Prysya/chicken-alert/actions'
