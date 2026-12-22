# Troubleshooting

## The APK will not install
- Confirm the phone is ARM64 and running Android 7.0 / API 24 or later.
- If Android blocks the installation, allow installs for the specific browser or file manager used to open the APK.
- If Android reports a signature conflict, uninstall the older copy first. Uninstalling may remove local application data.

## Firefox Account sign-in fails
- Check that the device has working internet access and the date/time are correct.
- Complete email verification or the requested second factor in the sign-in flow.
- Do not paste passwords, session tokens, cookies or recovery codes into public Issues.

## VPN permission or connection fails
- Approve the Android VPN permission dialog.
- Disable conflicting VPN applications while testing.
- Record the app version, device model, Android version and exact error.
- Check whether the upstream account and service are available in your region.

## Windows warning
The installer is not Authenticode publisher-signed. Verify the download came from the official GitHub release. Do not disable SmartScreen globally.

## macOS warning
The app is ad-hoc signed and not notarized. Gatekeeper can show a warning the first time it is opened.

## How to report a bug
Use the repository's Issue forms. Remove email addresses, IP addresses, tokens and credentials from logs before attaching them.
