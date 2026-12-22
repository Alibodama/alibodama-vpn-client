# Repository agent instructions

This repository contains the Alibodama VPN Flutter application, Go networking core, platform integrations, release automation, and documentation.

## Start here
- Product and build overview: `README.md`
- Contributor checks: `CONTRIBUTING.md`
- Security and credential handling: `SECURITY.md`
- Repository map and specialist guidance: `.github/copilot-instructions.md`
- Release workflow: `.github/workflows/build.yml`

## Non-negotiable rules
- Never request, print, commit, or expose passwords, OAuth tokens, user credentials, signing seeds, keystores, `.env` files, or real user data.
- Never put secrets in workflow output, logs, screenshots, test fixtures, issues, or pull requests.
- Do not weaken authentication, authorization, TLS validation, update-signature verification, or VPN permission checks to make a test pass.
- Do not claim that a build, installation, sign-in, or live VPN connection was tested unless the corresponding evidence exists.
- Do not merge dependency updates solely because the version number is newer. Require passing checks and inspect breaking changes.
- Preserve third-party licenses and notices. Do not commit generated build outputs such as `dist/`, `build/`, `.dart_tool/`, or the generated Android `core.aar`.

## Required validation
Run the narrowest relevant tests first, then the broader checks in `CONTRIBUTING.md`. For release-sensitive changes, inspect generated artifact names, architecture, signature/checksum flow, and release job logs. Report platform-specific tests that could not run.

## Change discipline
Keep pull requests focused. Explain the behavior change, threat model where relevant, tests run, platforms affected, and release implications. Prefer a small reviewed pull request over direct changes to `main`.
