# Copilot instructions for Alibodama VPN

## Architecture
- `app/`: Flutter UI and platform shells (Android, Windows, macOS, Linux).
- `core/`: Go networking engine, Firefox Account authentication, proxy sessions, routing, DNS, TUN services, dashboard API and update verification.
- `windows-shell/`: optional native WebView2 shell.
- `docs/relay/`: relay examples and worker code.
- `scripts/` and `.github/workflows/`: build, packaging, signing and release automation.

## How to work
1. Read the relevant package README and nearby tests before editing.
2. Keep core networking and platform UI changes separated unless the feature needs both.
3. Add deterministic tests for behavior changes; isolate network-dependent tests behind explicit opt-in.
4. Use versions pinned in `core/go.mod` and `.github/workflows/build.yml`.
5. Keep public docs accurate about CPU architectures, minimum OS versions, update behavior and provider/account limitations.
6. For a release, confirm `app/pubspec.yaml`, tag, asset names, signatures, checksums and workflow results agree.

## Security
- Treat account tokens, session tokens, passwords, private signing keys, keystore bytes and profile secrets as sensitive.
- Never add a secret to a client binary or repository file.
- Never bypass Firefox Account verification, the Android VPN consent screen, certificate checks, TUN protections or release signature verification.
- Redact email addresses, tokens, IP addresses and local filesystem paths in logs and examples.
- Do not run live authentication tests unless the user explicitly supplies an authorized test setup outside the repository.

## Validation commands
```bash
cd core
go vet ./...
go test ./...
go vet -tags with_gvisor ./internal/tunstack/
go test -tags with_gvisor ./internal/tunstack/

cd ../app
flutter pub get
flutter analyze
flutter test
```

See `CONTRIBUTING.md` for complete checks, including relay syntax validation and platform-specific limitations.
