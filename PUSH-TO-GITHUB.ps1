# Upload this complete source folder to the configured GitHub repository.
# Uses Git Credential Manager / the user's existing GitHub login; no token is
# stored in the project or written to the command line.
# Run from the extracted source folder with PowerShell 7 or newer.
$ErrorActionPreference = 'Stop'
$RepositoryUrl = 'https://github.com/Alibodama/alibodma-vpn-client.git'
$Branch = 'main'
$Source = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw 'Git was not found. Install Git for Windows, then run this script again.'
}

$GitName = (& git config --global --get user.name 2>$null)
if (-not $GitName) {
    $GitName = Read-Host 'Enter the name to record in this Git commit'
    if (-not $GitName) { throw 'A Git commit name is required.' }
    & git config --global user.name $GitName
    if ($LASTEXITCODE -ne 0) { throw 'Could not save the Git author name.' }
}
$GitEmail = (& git config --global --get user.email 2>$null)
if (-not $GitEmail) {
    $GitEmail = Read-Host 'Enter the email to record in this Git commit'
    if (-not $GitEmail) { throw 'A Git commit email is required.' }
    & git config --global user.email $GitEmail
    if ($LASTEXITCODE -ne 0) { throw 'Could not save the Git author email.' }
}

$Work = Join-Path ([System.IO.Path]::GetTempPath()) ('alibodama-vpn-client-' + [guid]::NewGuid().ToString('N'))
Write-Host "Cloning $RepositoryUrl ..." -ForegroundColor Cyan
& git clone $RepositoryUrl $Work
if ($LASTEXITCODE -ne 0) {
    throw 'Could not clone the repository. Check your internet connection and GitHub sign-in/permissions.'
}

# An empty GitHub repository has no remote branch yet. Keep the configured
# default branch name and create it as an orphan when there is no commit.
$CurrentBranch = (& git -C $Work branch --show-current 2>$null)
if (-not $CurrentBranch) {
    & git -C $Work switch --orphan $Branch
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the initial main branch.' }
} elseif ($CurrentBranch -ne $Branch) {
    & git -C $Work switch $Branch 2>$null
    if ($LASTEXITCODE -ne 0) {
        & git -C $Work switch --orphan $Branch
        if ($LASTEXITCODE -ne 0) { throw 'Could not switch to the main branch.' }
    }
}

Get-ChildItem -LiteralPath $Source -Force |
    Where-Object { $_.Name -ne '.git' } |
    ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $Work -Recurse -Force
    }

Push-Location $Work
try {
    & git add --all
    if ($LASTEXITCODE -ne 0) { throw 'git add failed.' }

    & git diff --cached --quiet
    if ($LASTEXITCODE -eq 1) {
        & git commit -m 'Publish Alibodama VPN 1.0.0 source'
        if ($LASTEXITCODE -ne 0) { throw 'git commit failed.' }
    } elseif ($LASTEXITCODE -ne 0) {
        throw 'Could not inspect the staged changes.'
    } else {
        Write-Host 'No source changes to commit.'
    }

    & git push -u origin $Branch
    if ($LASTEXITCODE -ne 0) {
        throw 'Push failed. Resolve the GitHub authentication or branch error and rerun this script.'
    }
} finally {
    Pop-Location
}

Write-Host ''
Write-Host 'Source upload completed.' -ForegroundColor Green
Write-Host 'Repository: https://github.com/Alibodama/alibodma-vpn-client'
Write-Host "Local working copy: $Work"
