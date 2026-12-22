# Contributing

Thanks for helping improve Alibodama VPN. Keep changes focused and include tests for behavioral changes where practical.

## Before opening a pull request

1. Explain the problem and the intended behavior.
2. Keep credentials, generated builds, local account data, and signing material out of the commit.
3. Run the relevant checks listed below, and include the exact commands and results in the pull request.
4. Update user or operator documentation when behavior, configuration, or build steps change.

## Checks

```bash
# Go core
cd core
go vet ./...
go test ./...
go vet -tags with_gvisor ./internal/tunstack/
go test -tags with_gvisor ./internal/tunstack/

# Flutter app
cd ../app
flutter pub get
flutter analyze
flutter test

# Cloudflare relay syntax
cd ..
node --check docs/relay/cloudflare/worker.js
```

Use the toolchain versions pinned in `.github/workflows/build.yml` and `core/go.mod`. Some platform integration tests require a matching operating system, Android SDK/NDK, or elevated permissions; report skipped checks honestly.

## Pull request scope

- Avoid unrelated formatting or generated-file churn.
- Preserve the existing license and third-party notices.
- Do not commit `app/android/app/libs/core.aar`; the Android build script regenerates it.
- Do not commit `dist/`, `build/`, `.dart_tool/`, release binaries, or local `user-data/`.
