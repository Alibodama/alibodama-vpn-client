<p align="center">
  <img src="docs/images/logo.png" width="112" alt="Alibodama VPN logo">
</p>

<h1 align="center">Alibodama VPN</h1>

<p align="center">
  <strong>An open-source, cross-platform client for Firefox VPN / IP Protection.</strong>
  <br>
  <sub>Flutter application · Go networking core · Android · Windows · macOS · Linux</sub>
</p>

<p align="center">
  <a href="https://github.com/Alibodama/alibodama-vpn-client/actions/workflows/build.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/Alibodama/alibodama-vpn-client/build.yml?branch=main&label=Build" alt="Build status">
  </a>
  <a href="https://github.com/Alibodama/alibodama-vpn-client/releases">
    <img src="https://img.shields.io/github/v/release/Alibodama/alibodama-vpn-client?label=Release" alt="Latest release">
  </a>
  <a href="https://img.shields.io/github/downloads/Alibodama/alibodama-vpn-client/total">
    <img src="https://img.shields.io/github/downloads/Alibodama/alibodama-vpn-client/total?label=Downloads" alt="Downloads">
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-GPL--3.0-blue.svg" alt="GPL-3.0 license">
  </a>
</p>

<p align="center">
  <a href="https://github.com/Alibodama/alibodama-vpn-client/releases/latest">Download</a>
  · <a href="docs/readme/README_fa.md">راهنمای فارسی</a>
  · <a href="docs/DOCKER.md">Docker</a>
  · <a href="docs/OPENWRT.md">OpenWrt</a>
  · <a href="docs/SECRETS.md">Secrets &amp; release configuration</a>
</p>

<p align="center">
  <a href="https://github.com/Alibodama/alibodama-vpn-client/issues">Issues</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/pulls">Pull requests</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/actions">Actions</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/projects">Projects</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/wiki">Wiki</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/security">Security</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/pulse">Insights</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/agents">Agents</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/tree/main/.github/agents">Agent profiles</a> ·
  <a href="https://github.com/Alibodama/alibodama-vpn-client/settings">Settings</a> ·
  <a href="docs/GITHUB_WORKSPACE.md">GitHub workspace guide</a>
</p>

---

> **Unofficial community project.** Alibodama VPN is independently developed and is not made, owned, sponsored, endorsed, or supported by Mozilla, Guardian, Fastly, or Cloudflare. Product names and trademarks belong to their respective owners.

## Overview

**Alibodama VPN** is a Flutter-based desktop and mobile application backed by a native **Go networking core**. It provides a convenient interface for connecting to the upstream Firefox VPN / IP Protection service with a Firefox Account. The core handles sign-in, session and quota management, server selection, local proxy services, DNS, routing, diagnostics, and platform-specific VPN integration.

The upstream service determines account eligibility, available regions, usage limits, and which destination ports it accepts. Alibodama VPN does not create upstream accounts, operate Mozilla's exit servers, or guarantee that an account or location will be available.

## Highlights

- **One application, multiple platforms** — Android, Windows, macOS, and Linux.
- **Connection dashboard** — connection state, account allowance, route health, diagnostics, and traffic insights.
- **Location selection** — browse locations, measure latency, search, pin favourites, or choose the fastest available route.
- **Firefox Account sign-in** — guided sign-in and verification flows, with local multi-account management.
- **Account-aware session handling** — quota monitoring, token renewal, and account failover when another enabled account is usable.
- **Local proxy** — SOCKS5 and HTTP proxy endpoints for compatible applications.
- **Whole-device integration** — Android `VpnService` and desktop TUN/system-proxy integrations where supported by the operating system.
- **Traffic controls** — routing rules, per-app bypass on Android, split tunnelling, and supported direct-route options.
- **Privacy and diagnostics** — configurable DNS, DNS checks, destination tracing, connection logs, and usage statistics.
- **Optional Cloudflare WARP integration** — available on supported builds when the required Aether engine is packaged.
- **Network recovery options** — optional upstream proxy, TLS fragmentation, and Guardian API relay options for networks that interfere with sign-in or control-plane requests.
- **Localized interface** — 15 application locales, including English and Persian.
- **Open development** — source code, build scripts, tests, and CI workflows are maintained in this repository.

## Download

Download the latest published build from **[GitHub Releases](https://github.com/Alibodama/alibodama-vpn-client/releases/latest)**. The actual files attached to a release are the source of truth for that version; do not assume every package is present in every release.

| Platform | Release packages produced by the build workflow | Suggested choice |
| --- | --- | --- |
| Android | ARM64 APK (`arm64-v8a`) in the current `v1.0.0` release | For 64-bit ARM Android phones and tablets; this published APK is not for 32-bit devices. |
| Windows | x64 installer and portable ZIP | Use the installer for a normal setup, or the portable ZIP to run without installing. |
| macOS | DMG and tar.gz | Use the DMG for a normal Mac installation. |
| Linux desktop | AppImage, DEB, and RPM for supported x64/ARM64 builds | Use AppImage for a portable desktop package, or the package matching your distribution. |
| Linux server / router | Core tarballs for supported architectures | Use the core package with the [Linux server](docs/DOCKER.md) or [OpenWrt](docs/OPENWRT.md) instructions. |

**Android compatibility for `v1.0.0`:** Android 7.0 or later (API 24+) on a 64-bit ARM device. The currently published Android asset is `arm64-v8a`; check the release page for the exact files available in later versions.

### Verify a release

When provided, download `SHA256SUMS.txt` and compare the checksum of the file you downloaded before installing it. Releases may also include `SHA256SUMS.txt.sig`; this signature is used by the application's signed-update mechanism. A checksum confirms file integrity only when the checksum file itself is obtained from a trusted release source.

## Getting started

### Android

1. Download the `arm64-v8a` APK from [Releases](https://github.com/Alibodama/alibodama-vpn-client/releases/latest). The `v1.0.0` release targets Android 7.0+ (API 24+) on 64-bit ARM devices; it does not include a 32-bit ARM APK.
2. Install the APK. Android may ask you to allow installation from the browser or file manager used for the download.
3. Open Alibodama VPN and sign in with an eligible Firefox Account.
4. Approve Android's VPN connection prompt when it appears.
5. Choose a location or use the automatic/fastest option, then connect.

The Android app uses the system VPN service. It also includes Android-specific controls such as per-app bypass and a Quick Settings tile where supported by the device.

### Windows

1. Download the x64 installer or portable ZIP from [Releases](https://github.com/Alibodama/alibodama-vpn-client/releases/latest).
2. Run the installer, or extract the portable package to a folder you control.
3. Launch Alibodama VPN and complete Firefox Account sign-in.
4. Select a location and connect. Approve any Windows networking or TUN permission prompt shown by the build.

The Windows desktop integration can route supported device traffic through the core. The local proxy and routing mode are configurable; consult the [operator guide](core/doc/OPERATOR.md) when changing system-proxy or TUN settings.

### macOS and Linux

Download the package matching your operating system and architecture from [Releases](https://github.com/Alibodama/alibodama-vpn-client/releases/latest). Open the application, complete sign-in, and follow any operating-system permission prompts. Linux server and router deployments use the Go core rather than the desktop GUI; see [Docker](docs/DOCKER.md) and [OpenWrt](docs/OPENWRT.md).

### Local proxy and web dashboard

When the core is running, its default local endpoints are:

| Service | Default address | Purpose |
| --- | --- | --- |
| SOCKS5 / HTTP proxy | `127.0.0.1:10810` | For browsers and other applications configured to use a local proxy. |
| Web dashboard | `http://127.0.0.1:10820/app/` | Local account, connection, settings, and diagnostics management. |

These listeners are local by default. Do not expose the dashboard or proxy ports to the public internet. If an application uses SOCKS5, enable remote DNS through the proxy (often shown as `socks5h`) when you want the destination hostname to be resolved through the proxy path.

## Important network limitations

Alibodama VPN is a client for a particular upstream service, not a general-purpose VPN server. The upstream service enforces restrictions that this application cannot remove:

- The Mozilla proxy accepts TCP traffic on ports **80, 443, 8080, and 8443**. Arbitrary TCP ports such as SSH on port 22 are not carried by that proxy.
- SOCKS5 UDP support is limited to the upstream-supported port ranges. The documented ranges are **80, 443, 3478, 8080, 8443, and 49152–65534**. The HTTP proxy does not provide UDP forwarding.
- HTTP/2 over TLS is the normal transport. HTTP/3 is experimental and may time out on networks that block or limit UDP; use HTTP/2 when HTTP/3 is unreliable.
- WARP is an optional path for supported builds and situations; it is not a guarantee that every destination, protocol, or network will work.
- Account quotas, entitlement, regional availability, and renewal rules are controlled by the upstream service and can change independently of this repository.

See the [core operator guide](core/doc/OPERATOR.md) for detailed behavior and troubleshooting.

## Privacy and security

- Firefox Account credentials and session material are stored in the application's local data directory. Keep that directory private and never attach it to public bug reports.
- The current core documentation describes account records as local JSON files with owner-only permissions on Linux; Windows DPAPI-backed encryption is not implemented. Protect access to your Windows user profile and device.
- The local web dashboard uses HTTP and is intended for loopback access. Do not publish port `10820` on an untrusted network.
- Do not place OAuth secrets, API keys, private signing keys, Android keystores, passwords, or real account tokens in the repository, commits, screenshots, issue reports, or release binaries.
- Public issues and logs should be scrubbed of email addresses, tokens, proxy credentials, and other private information.

For responsible disclosure, see [SECURITY.md](SECURITY.md). For CI and release secrets, see [docs/SECRETS.md](docs/SECRETS.md).

## How it works

At a high level, the application and core are separated:

1. The **Flutter UI** presents connection controls, locations, account pages, settings, diagnostics, and platform-specific controls.
2. The **Go core** performs Firefox Account authentication, obtains and renews upstream proxy passes, manages sessions and account selection, and runs the local proxy and dashboard APIs.
3. Traffic configured for the local proxy is forwarded through the upstream service using HTTP/2 over TLS; HTTP/3 is an experimental alternative. Platform VPN/TUN integrations feed supported device traffic into the same core.
4. Optional WARP and network-recovery features are used only when enabled and when the relevant engine or relay is available for that platform.

API relays are for the upstream Guardian control-plane requests described in the documentation; they are not a replacement for the VPN data path and should not be described as carrying all user traffic.

## Build from source

Use the toolchain versions pinned by the repository:

- **Go:** `1.27.2` (`core/go.mod`).
- **Flutter:** `3.50.2` (the `FLUTTER_VERSION` value in `.github/workflows/build.yml`).
- **Android:** JDK 21, Android SDK, and the NDK version pinned in `app/android/app/build.gradle.kts`.
- **Windows installer:** PowerShell 7 and Inno Setup 6, in addition to the Windows build tools.
- **Linux desktop:** Flutter's Linux dependencies, including GTK, Clang, CMake, Ninja, and pkg-config.

### Core checks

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

### Build packages

Run the platform-specific scripts from the repository root:

```powershell
# Windows PowerShell 7
.\scripts\build-windows.ps1

# Android (PowerShell 7 with JDK, SDK and NDK configured)
.\scripts\build-android.ps1
```

On Linux and macOS, use the matching scripts under `scripts/` and the platform build instructions in [core/doc/DEVELOPMENT.md](core/doc/DEVELOPMENT.md). Release CI is defined in [`.github/workflows/build.yml`](.github/workflows/build.yml); a version tag in the form `vX.Y.Z` triggers the release pipeline.

## Repository structure

```text
.
├── app/                    # Flutter application and platform integrations
│   ├── lib/                # UI, localization, and core API clients
│   ├── android/            # Android VPNService and app integration
│   ├── windows/            # Windows desktop integration
│   ├── macos/              # macOS desktop integration
│   └── linux/              # Linux desktop integration
├── core/                   # Go networking core, proxy, auth, routing, and APIs
│   ├── cmd/                # Core and platform service entry points
│   ├── internal/           # Networking, account, session, and security packages
│   ├── mobile/             # Go mobile bindings for Android
│   └── doc/                # Core architecture and operator documentation
├── windows-shell/          # Optional native Windows WebView2 shell
├── scripts/                # Build, packaging, signing, and maintenance scripts
├── docs/                   # User guides, screenshots, relay examples, and docs
└── .github/workflows/      # CI, platform builds, and release automation
```

## Documentation

| Guide | Description |
| --- | --- |
| [Persian README](docs/readme/README_fa.md) | راهنمای فارسی نصب و استفاده |
| [Core architecture](core/doc/ARCHITECTURE.md) | Core packages and execution flow |
| [Authentication](core/doc/AUTHENTICATION.md) | Firefox Account and upstream session handling |
| [Sessions and transports](core/doc/SESSIONS.md) | Proxy sessions, HTTP/2, HTTP/3, and renewal |
| [Configuration](core/doc/CONFIGURATION.md) | Settings and local data files |
| [Operator guide](core/doc/OPERATOR.md) | Desktop, proxy, TUN, WARP, Linux, and troubleshooting |
| [Development guide](core/doc/DEVELOPMENT.md) | Local development and build workflow |
| [Docker](docs/DOCKER.md) | Run the Linux core in a container |
| [OpenWrt](docs/OPENWRT.md) | Use the core on a compatible router |
| [Browser sign-in](docs/BROWSER-SIGNIN.md) | Sign-in flow and verification notes |
| [Relay guide](docs/relay/README.md) | Optional Guardian API relay setup |
| [Security policy](SECURITY.md) | Vulnerability reporting and credential handling |
| [Contributing](CONTRIBUTING.md) | How to propose changes |

## Contributing

Issues and pull requests are welcome. Before opening a pull request:

1. Describe the problem and expected behavior.
2. Keep changes focused and include tests for behavioral changes.
3. Run the relevant Go, Flutter, and relay checks listed above.
4. Update the documentation when behavior, configuration, or build instructions change.
5. Never include generated binaries, local account data, credentials, signing files, or keystores.

Read [CONTRIBUTING.md](CONTRIBUTING.md) for the full contribution workflow.

## License

Alibodama VPN is distributed under the **GNU General Public License v3.0 (GPL-3.0)**. See [`LICENSE`](LICENSE) and the applicable third-party notices for details.

---

<p align="center">
  Made with care by <a href="https://github.com/Alibodama">Alibodama</a>
  <br>
  <sub>Independent open-source software. Use the upstream service in accordance with its terms and your local laws.</sub>
</p>
