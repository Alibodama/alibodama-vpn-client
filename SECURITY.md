# Security policy

## Supported versions

Security fixes are applied to the current maintained source branch and future releases. Older downloaded binaries may not receive fixes; use the latest release available from the repository's Releases page.

## Reporting a vulnerability

Please do not publish exploitable vulnerabilities, private keys, account tokens, or unredacted diagnostic logs in a public issue. Use the private vulnerability reporting option in the repository's **Security** tab when it is available. Include the affected version, platform, reproduction steps, and the minimum evidence needed to investigate.

If private reporting is not enabled, open a minimal issue asking for a private contact route without including exploit details or secrets.

## Credential handling

Read [docs/SECRETS.md](docs/SECRETS.md). Never commit API keys, OAuth secrets, signing keys, keystores, passwords, user credentials, or the application's `user-data/` directory. Treat release binaries as public: any credential embedded in a client binary can potentially be extracted.
