<p align="center">
  <img src="docs/images/logo.png" width="112" alt="Alibodama VPN logo">
</p>

<h1 align="center">Alibodama VPN</h1>

<p align="center">
  <strong>A cross-platform VPN client with a Flutter interface and a native Go networking core.</strong>
</p>

<p align="center">
  <a href="https://github.com/Alibodama/alibodma-vpn-client/actions/workflows/build.yml"><img src="https://github.com/Alibodama/alibodma-vpn-client/actions/workflows/build.yml/badge.svg" alt="Build status"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue.svg" alt="GPL-3.0 license"></a>
  <a href="https://github.com/Alibodama/alibodma-vpn-client/releases"><img src="https://img.shields.io/github/v/release/Alibodama/alibodma-vpn-client" alt="Latest release"></a>
</p>

<p align="center">
  <a href="https://github.com/Alibodama/alibodma-vpn-client/releases/latest">Downloads</a> ·
  <a href="docs/readme/README_fa.md">راهنمای فارسی</a> ·
  <a href="docs/DOCKER.md">Docker</a> ·
  <a href="docs/OPENWRT.md">OpenWrt</a> ·
  <a href="docs/SECRETS.md">Secrets & API keys</a>
</p>

---

## Overview

Alibodama VPN is a desktop and mobile client built around a Flutter application and a native Go core. The core manages account authentication, proxy sessions, routing, DNS, diagnostics, the local control API, and platform-specific networking services.

The client uses Firefox Account authentication for the upstream proxy service. Access to that upstream service, account eligibility, and its availability are controlled by the service provider; this repository does not create upstream accounts or guarantee that the provider will remain available.

### Highlights

- **Connection dashboard** with connection state, diagnostics, and route information.
- **Location selection** with latency checks, search, and favourites.
- **Privacy and network controls**, including DNS options, routing preferences, and split tunnelling where supported by the platform.
- **Account management** with multiple accounts and token refresh handled by the core.
- **WARP integration** through the separately pinned Aether engine when that engine is available for the target platform.
- **Cross-platform codebase** for Android, Windows, macOS, and Linux, plus a local web panel and Docker deployment path.
- **Automated CI** for Go tests, Flutter analysis/tests, relay syntax checks, and tagged release builds.

## Screenshots

<p align="center">
  <img src="docs/screenshots/main.webp" width="760" alt="Alibodama VPN desktop interface">
</p>

<p align="center">
  <img src="docs/screenshots/phone_01.webp" width="230" alt="Connection screen">
  <img src="docs/screenshots/phone_02.webp" width="230" alt="Locations screen">
  <img src="docs/screenshots/phone_03.webp" width="230" alt="Insights screen">
</p>

> The screenshots shipped with this source package are the supplied project artwork. Replace them with fresh captures when preparing a public product release.

## Downloads

Release packages are published by GitHub Actions when a matching version tag is pushed. Until the first successful tagged release, the Downloads links will show an empty release page.

**In-app update behavior:** this source currently has its GitHub self-updater disabled (`githubRepo` is empty in `app/lib/app_info.dart`) and its default update-manifest URL points to the separate `alibodma-org/update-manifests` project. Publishing a release in this repository does not, by itself, make installed clients offer that release as an update. Review the release/manifest setup in `core/doc/DEVELOPMENT.md` before promising automatic updates or changing these endpoints.

<table>
  <thead>
    <tr><th>Platform</th><th>Packages</th><th>Download</th></tr>
  </thead>
  <tbody>
    <tr><td>Windows x64</td><td>Portable ZIP and Setup installer</td><td><a href="https://github.com/Alibodama/alibodma-vpn-client/releases/latest">GitHub Releases</a></td></tr>
    <tr><td>Android</td><td>ARM64 APK for 64-bit Android devices</td><td><a href="https://github.com/Alibodama/alibodma-vpn-client/releases/latest">GitHub Releases</a></td></tr>
    <tr><td>Linux</td><td>tar.gz, AppImage, DEB, and RPM for supported architectures</td><td><a href="https://github.com/Alibodama/alibodma-vpn-client/releases/latest">GitHub Releases</a></td></tr>
    <tr><td>macOS</td><td>DMG and tar.gz</td><td><a href="https://github.com/Alibodama/alibodma-vpn-client/releases/latest">GitHub Releases</a></td></tr>
  </tbody>
</table>

## Build from source

Use the versions pinned by the repository's CI wherever possible:

- Go: the version declared in [`core/go.mod`](core/go.mod) (currently `1.27.2`).
- Flutter: `3.50.2` (see `FLUTTER_VERSION` in the build workflow).
- Android builds also need a JDK, Android SDK, and the NDK version declared in `app/android/app/build.gradle.kts`.
- Windows installer builds need PowerShell 7, Inno Setup 6, and the Windows SDK components described by the build script.

### Core tests

```bash
cd core
go vet ./...
go test ./...
go vet -tags with_gvisor ./internal/tunstack/
go test -tags with_gvisor ./internal/tunstack/
```

### Flutter checks

```bash
cd app
flutter pub get
flutter analyze
flutter test
```

### Windows release packages

Run in PowerShell 7 from the repository root:

```powershell
.\scripts\build-windows.ps1
```

This produces a portable ZIP and an installer under `dist/`. The build also compiles the Go core and TUN service.

### Android release packages

Run in PowerShell 7 from the repository root after installing the Android SDK/NDK and JDK:

```powershell
.\scripts\build-android.ps1
```

The script builds the Go mobile library (`core.aar`) before running the Flutter Android build. The generated AAR is intentionally ignored by Git and must not be committed.

### Windows WebView shell (alternative)

The optional native WebView2 shell is under `windows-shell/`:

```powershell
cd windows-shell
.\build.ps1
```

It requires Go 1.24.4 or newer and the Microsoft Edge WebView2 Runtime on the target machine. The standard CI release workflow builds the Flutter desktop app; this shell is an additional build target.

### Linux, macOS, and Docker

See the platform scripts in `scripts/`, the Docker guide at [`docs/DOCKER.md`](docs/DOCKER.md), and the OpenWrt guide at [`docs/OPENWRT.md`](docs/OPENWRT.md). The CI workflows contain the complete release build matrix.

## Upload this project to GitHub

The prepared source package includes `PUSH-TO-GITHUB.ps1`. After extracting the ZIP on Windows, open PowerShell 7 in the extracted folder and run:

```powershell
.\PUSH-TO-GITHUB.ps1
```

The script clones `Alibodama/alibodma-vpn-client`, copies the complete source tree, creates a commit, and pushes to `main`. It uses your existing Git/Git Credential Manager sign-in; it does not contain or request a personal access token or API key. Git must be installed and your GitHub account must have write access to the repository.

## Repository layout

| Path | Purpose |
| --- | --- |
| `app/` | Flutter application and Android, Windows, macOS, and Linux platform projects |
| `app/lib/ui/` | User interface and design system |
| `app/assets/` | Brand artwork, flags, icons, and fonts |
| `core/` | Go networking core, account handling, routing, DNS, local API, and services |
| `windows-shell/` | Optional native Windows WebView2 shell |
| `scripts/` | Build, packaging, update, and signing helpers |
| `.github/workflows/` | CI, platform release builds, and Docker publishing |
| `docs/` | User guides, relay examples, screenshots, and architecture material |

## API keys and credentials

No shared API key or `.env` file is required for the default build. User authentication tokens are created per account and stored in the application's private data directory; they are not source-code constants. See [`docs/SECRETS.md`](docs/SECRETS.md) before configuring release automation.

**Do not place API keys, OAuth client secrets, private signing keys, keystores, passwords, or real user tokens in source files, commits, issue reports, or release binaries.** A value embedded in a client app or executable cannot be kept secret from someone who downloads it.

## License

This repository is distributed under the GNU General Public License v3.0. See [`LICENSE`](LICENSE) and the notices in the relevant third-party directories for licensing details.
