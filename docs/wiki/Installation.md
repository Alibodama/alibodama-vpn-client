# Installation

Always download the latest stable package from [GitHub Releases](https://github.com/Alibodama/alibodama-vpn-client/releases/latest).

## Android
- Requires Android 7.0 / API 24 or later and a 64-bit ARM64 device.
- Download `Alibodma-VPN-Android-arm64-v8a.apk`.
- Open the APK. When prompted, allow installation for the browser or file manager that downloaded it.
- Start the app, add a Firefox Account, complete any email or two-factor verification, select a location, press Connect, and approve Android's VPN connection prompt.
- This release does not include 32-bit ARM or x86 APKs.

## Windows
- Use `Alibodma-VPN-Windows-Setup-x64.exe` for a normal installation.
- Use `Alibodma-VPN-Windows-x64.zip` for the portable build.
- Windows SmartScreen may show a publisher warning because the installer is not signed with an Authenticode publisher certificate. Download only from the official release page.

## macOS
- Download `Alibodma-VPN-macOS.dmg`, open it and move the application to Applications.
- The build is ad-hoc signed and is not notarized by Apple. Gatekeeper may show a first-run warning.

## Linux
- Select the AppImage, DEB or RPM package matching your CPU architecture and distribution.
- AppImage is intended for desktop use; the Linux Core archive is for headless server deployments, not the desktop GUI.

## First connection
The app authenticates with a Firefox Account. Add your own account inside the app; never share its password, session token or exported account data. The operating system asks for VPN permission the first time a tunnel is created.

An installed package does not guarantee upstream service access. Account eligibility, regional availability and service limits are determined by the upstream provider.
