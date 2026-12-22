# Mocked storage

Created: 2026-12-17 17:07:47 UTC (cleanup completed 17:12 UTC)

These paths held reference material or regenerable caches, not files
needed to run or build alibodma. Their contents were replaced with small
`MOCKED.txt` placeholders so the workspace keeps the paths without the bytes.

| Path | Approx. size before | Why it was safe to mock |
| --- | ---: | --- |
| `/home/user/arman-vpn-client` | 20539 KiB | Reference source only; the new app lives in `/home/user/alibodma-vpn`. |
| `/home/user/arman-upstream-arm64.apk` | 20677 KiB | Reference APK only; the alibodma APK is in `/home/user/alibodma-vpn/dist/`. |
| `/home/user/upstream-core` | 49306 KiB | Reference core build material; `app/android/app/libs/core.aar` is kept. |
| `/home/user/go/pkg` | 1402811 KiB | Go module/toolchain download cache; system Go (`/usr/bin/go`), gomobile/gobind, and alibodma core source are kept. |
| `/home/user/.cache` | 1849979 KiB | Regenerable application caches, including a duplicate Flutter SDK; `/home/user/flutter-sdk` is kept. |
| `/home/user/.dartServer` | 41924 KiB | Regenerable Dart analysis-server cache. |
| `/home/user/.gradle/.tmp` | 125927 KiB | Gradle temporary files; the wrapper distribution and dependency caches are kept. |
| `/home/user/alibodma-vpn/app/build/test_cache` | 83837 KiB | Regenerable Flutter test cache; build outputs and the delivered APK are kept. |

## Result

- Workspace disk usage fell from about 9.3 GiB (50%) to 5.7 GiB (29%).
- About 3.6 GiB was removed from the counted workspace usage, including
  roughly 1.0 GiB that remained in `/home/user/go/pkg` after the first pass
  because Go marks module files read-only.
- The APK itself was verified by `unzip -t` with no errors.

## To rebuild the app, use the preserved source and toolchains

- Flutter: `/home/user/flutter-sdk`
- Android SDK/NDK: `/home/user/android-sdk`
- Dart packages: `/home/user/.pub-cache`
- Gradle cache: `/var/tmp/gradle-home` (and `/home/user/.gradle`)
- Go toolchain: `/usr/bin/go`; gomobile/gobind: `/home/user/go/bin`
- Native core: `/home/user/alibodma-vpn/app/android/app/libs/core.aar`
- Delivered APK: `/home/user/alibodma-vpn/dist/alibodma-1.0.0-arm64-v8a-release.apk`

The mocked paths are not needed by the app or by `flutter build apk`.
The cleanup script is `/home/user/mock_unneeded_storage.sh`.
