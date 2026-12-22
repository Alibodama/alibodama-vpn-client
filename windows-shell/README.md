# Alibodama for Windows

This folder builds **`Alibodama-1.0.0-Windows-x64.exe`**, a single portable
Windows application. The app is a resizable desktop WebView2 window with a
liquid-glass interface, and the Go core (including the redesigned web
interface) is embedded inside the same `.exe`. No Flutter runtime or
installer is needed.

The app has no update checker, announcement feed or update prompt.

## Connection behavior

The Windows app starts in **Whole device** mode. Its private loopback
HTTP/SOCKS5 proxy is written to Windows' system proxy setting while the
proxy runs, so browsers and other applications actually use the tunnel.
Earlier builds left `system_proxy.mode` at the core's server-oriented
`clear` default; that made the in-app status and latency checks work while
Windows applications still used the ordinary internet connection. The
shell now writes `"system_proxy": {"mode": "set"}` for a new profile and
upgrades an existing one once, without undoing a later explicit choice of
**Manual proxy**.

A **Whole device** / **Manual proxy** chip and an in-app action show the
current Windows routing mode. The proxy setting is restored when the app
exits, so Windows is never left pointing at a closed local port.

## Window and interface

The desktop window opens maximized and has a native Windows title bar:
drag the edges or corners to resize, and use the standard minimize,
maximize/restore, and close buttons. **F11** or **Alt+Enter** switches to a
borderless fullscreen on the current monitor; **Esc** leaves fullscreen.
The same command is available from the fullscreen button in the top bar.

The responsive glass interface is used at desktop sizes, with a compact
navigation dock on narrow windows. It includes animated ambient light,
translucent layered surfaces, a pointer-responsive connection stage,
animated page and card entrances, connection pulses, and dark/light themes.
Windows' reduced-motion preference disables nonessential animation.

## Build

On Windows with Go installed:

```powershell
.\windows-shell\build.ps1
```

Cross-build from Linux or macOS:

```bash
./windows-shell/build-cross.sh
```

The output is written to `release/`. The version comes from
`app/pubspec.yaml` (`1.0.0`) and is also embedded in the Windows file
properties. The first build downloads Go modules; later builds work offline
when the module cache is present.

## Data and runtime

- User settings, accounts and logs: `%APPDATA%\Alibodama` (or `user-data`
  beside the app with `--portable`, or the folder passed with
  `--data-dir=<path>`).
- The embedded core is unpacked once per version under
  `%LOCALAPPDATA%\Alibodama\runtime`; the WebView2 browser data lives in the
  user data folder.
- The app starts its core as a private child process on a loopback port.
  Closing the window closes the pipe and the core restores the system proxy
  and exits. A second launch focuses the existing window.
- Logs for diagnosis are `shell.log`, `core-process.log`, and the core's
  `logs` folder inside the data folder.

## Source map

| Path | Purpose |
| --- | --- |
| `main.go` | WebView2 shell, process lifetime, single instance, config |
| `window_windows.go` | native sizing, maximize, monitor fullscreen, window actions |
| `assets/alibodma-vpn-core.exe` | embedded core produced by the build |
| `assets/app_icon.ico` | Windows icon resource |
| `cmd/winres` | icon, version and manifest resource generator |
| `../core/internal/service/web` | dashboard interface, `app.css`, `liquid.css`, API client |
| `../core/internal/desktop/sysproxy*` | Windows system-proxy handling |

The Flutter application in `../app` remains buildable for Android and the
other desktop targets; the Windows `.exe` above is the lightweight native
shell for the same local core.