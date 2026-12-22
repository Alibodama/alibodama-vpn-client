#!/usr/bin/env bash
# Cross-builds the single-file Alibodama Windows application on Linux/macOS.
# Requires Go (the version in core/go.mod) and a network on first build.
set -euo pipefail

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
version=$(sed -n 's/^version: \([0-9][0-9.]*\).*/\1/p' "$root/app/pubspec.yaml" | head -1)
version=${version:-2.0.0}
mkdir -p "$root/release"

cd "$root/core"
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
  -ldflags "-s -w -H windowsgui -X github.com/alibodama/alibodma-vpn-client/core/internal/version.Current=$version" \
  -o "$root/windows-shell/assets/alibodma-vpn-core.exe" ./cmd/alibodma-vpn-core

cd "$root/windows-shell"
# The resource generator runs on the build machine, not on Windows.
go run ./cmd/winres "$version"
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath \
  -ldflags "-s -w -H windowsgui -X main.appVersion=$version" \
  -o "$root/release/Alibodama-$version-Windows-x64.exe" .

printf 'Built %s\n' "$root/release/Alibodama-$version-Windows-x64.exe"