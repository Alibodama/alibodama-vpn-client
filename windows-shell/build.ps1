# Builds the single-file Alibodama Windows application.
# Requires Go (the version in core/go.mod). Run from PowerShell 7:
#   .\windows-shell\build.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$match = Select-String -Path "$root\app\pubspec.yaml" -Pattern '^version:\s*(\d+\.\d+\.\d+)'
if (-not $match) { throw 'No version in app/pubspec.yaml' }
$version = $match.Matches[0].Groups[1].Value
New-Item -ItemType Directory -Force "$root\release" | Out-Null

$env:GOOS = 'windows'
$env:GOARCH = 'amd64'
$env:CGO_ENABLED = '0'
Push-Location "$root\core"
try {
    go build -trimpath -ldflags "-s -w -H windowsgui -X github.com/alibodama/alibodma-vpn-client/core/internal/version.Current=$version" `
        -o "$root\windows-shell\assets\alibodma-vpn-core.exe" ./cmd/alibodma-vpn-core
    if ($LASTEXITCODE -ne 0) { throw 'core build failed' }
} finally { Pop-Location }

Push-Location "$root\windows-shell"
try {
    # The resource generator runs on this machine, not on Windows.
    Remove-Item Env:GOOS, Env:GOARCH, Env:CGO_ENABLED -ErrorAction SilentlyContinue
    go run ./cmd/winres $version
    if ($LASTEXITCODE -ne 0) { throw 'resource build failed' }
    $env:GOOS = 'windows'
    $env:GOARCH = 'amd64'
    $env:CGO_ENABLED = '0'
    go build -trimpath -ldflags "-s -w -H windowsgui -X main.appVersion=$version" -o "$root\release\Alibodama-$version-Windows-x64.exe" .
    if ($LASTEXITCODE -ne 0) { throw 'app build failed' }
} finally {
    Remove-Item Env:GOOS, Env:GOARCH, Env:CGO_ENABLED -ErrorAction SilentlyContinue
    Pop-Location
}
Write-Host "Built $root\release\Alibodama-$version-Windows-x64.exe"