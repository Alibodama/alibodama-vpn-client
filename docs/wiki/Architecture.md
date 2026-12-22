# Architecture

Alibodama VPN is built from a Flutter application and a native Go networking core.

## Main components
- `app/`: user interface, localization, platform shells and application lifecycle.
- `core/`: Firefox Account authentication, upstream proxy sessions, routing, DNS, diagnostics, local control API, update verification and platform services.
- Android integration: the Go core is bound into an AAR; the app coordinates Android's VPN service and TUN stack.
- Desktop integration: platform-specific shells host the Flutter UI and launch the Go core and TUN service.
- `docs/relay/`: optional relay examples.
- `.github/workflows/`: tests, platform packaging, container builds, security scans and release publishing.

## Release process
The version comes from `app/pubspec.yaml`. GitHub Actions tests the source, builds platform artifacts, generates `SHA256SUMS.txt`, signs the checksum list and publishes the versioned GitHub Release. Never commit signing keys or Android keystores.

## Security boundaries
- User credentials and account files remain local to the device.
- Android VPN authorization is granted by the operating system.
- Release updates are accepted only through the project's configured verification path.
- Public client binaries cannot keep embedded secrets confidential.
