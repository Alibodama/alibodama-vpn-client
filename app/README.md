# Alibodma VPN app

The Flutter application for Android, Windows, macOS and Linux. The app holds
no VPN protocol logic: it talks to the local Go core through its dashboard
API on loopback, authorised by the `X-Local-Token` header from
`local-api.token` in the data folder.

## Interface

Alibodma's UI is built around five destinations:

1. **Home** — the Connection Shield, smart actions, live pulse and account
   allowance.
2. **Locations** — recommended/fastest routes, measured latency, search and
   pinned exits.
3. **Insights** — live throughput graphs, route health and daily usage.
4. **Privacy centre** — routing rules, encrypted DNS, WARP, split tunneling,
   DNS leak checks and destination tracing.
5. **Settings** — appearance, connection, network, automation, data and
   advanced pages. Settings intentionally has no About page.

Accounts open from the profile action. Diagnostics is available from
Insights and Advanced settings.

The theme is in `lib/ui/design.dart`. The shared app shell is
`lib/ui/app.dart`; each destination has its own page under `lib/ui/`. The
core/API layer under `lib/core/` is independent of the visual design.

## Desktop model

The desktop app starts `alibodma-vpn-core` as a child process and stops it on
quit. It uses the same core API as Android. Platform integration lives in:

- Windows: `windows/runner/desktop_bridge.cpp`, method channel `app/desktop`
- Linux: `linux/runner/desktop_bridge.cc`, AppIndicator and D-Bus
- macOS: `macos/Runner/MainFlutterWindow.swift`, menu bar integration

App preferences (language, theme, accent, favourites and home options) are
stored in `app-settings.json` beside the core files. VPN settings belong to
the core's `config.json`.

## Android model

The core runs in the app process through `core/mobile`, packaged as
`android/app/libs/core.aar`. `CoreService.kt` runs the foreground service and
VPN tunnel; the Quick Settings tile and home-screen widget use the same
native service. The UI talks to the local API through
`lib/core/android_core.dart`.

Android is a VPN by default: the core runs with the proxy off while only the
UI is open, and the shield button or Quick Settings tile turns it on.
Per-app routing is handled by `BypassAppsPage` and `CoreService.kt`.

## Assets

The supplied brand image is kept at `assets/brand/alibodma.png`. Running

```bash
python tool/app_icons.py
```

regenerates the Android adaptive/launcher icons, TV banner, status icons,
tray states, Windows/macOS/Linux icons, the core web icon, and documentation
artwork from that image. The app's in-UI logo is the same supplied image at
`assets/logo.png`.

Country flags are the bundled flag-icons SVGs (MIT) and are intentionally
left as flags. Cloudflare's cloud remains Cloudflare's own brand mark for
WARP.

## Build and check

```bash
flutter pub get
flutter analyze
flutter build apk --release       # Android
flutter build linux --release     # on a Linux build host
flutter build windows --release   # on a Windows build host
flutter build macos --release     # on a macOS build host
```

The core is built separately with Go. See `core/doc/DEVELOPMENT.md` for the
core/mobile build and `scripts/` for packaging.
