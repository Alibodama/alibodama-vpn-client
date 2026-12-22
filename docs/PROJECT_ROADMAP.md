# Alibodama VPN — Project Roadmap

This is the planning source for the repository's GitHub Projects board. Items are intentions, not promises of delivery dates. Track each implementation task as a GitHub Issue and move it through the board only when its acceptance criteria are met.

## Board layout
Recommended fields:
- **Status:** Backlog, Ready, In progress, In review, Done
- **Priority:** P0, P1, P2, P3
- **Platform:** Core, Android, Windows, macOS, Linux, Docs, Repository
- **Type:** Bug, Feature, Security, Maintenance, Documentation

Recommended views:
- **Roadmap:** grouped by Status, sorted by Priority
- **By platform:** grouped by Platform
- **Release readiness:** filters Security, Bug and Release labels
- **Automation:** open pull requests and dependency updates

## Current workstreams

### Release reliability
- Keep the version in `app/pubspec.yaml`, the tag, release notes, artifact names and checksum list consistent.
- Verify every release package exists and that the signed checksum list can be checked.
- Maintain platform-specific installation notes and supported architectures.

### Application quality
- Add repeatable first-run smoke tests for Android and desktop builds.
- Maintain Firefox Account sign-in coverage without using real user credentials in CI.
- Expand tests for VPN permission, reconnect, routing, DNS and app shutdown behavior.

### Security and dependencies
- Review CodeQL and OpenSSF Scorecard alerts.
- Review Dependabot pull requests with CI and upstream changelogs; do not merge on version number alone.
- Keep Actions permissions minimal and signing secrets confined to release jobs.

### Documentation and community
- Keep the installation and troubleshooting pages aligned with the latest release.
- Triage Issues and Discussions; route vulnerability reports privately.
- Update the Wiki when a documented workflow changes.

## Definition of done
A task is done only when acceptance criteria are met, the relevant checks pass, user-facing documentation is updated, and any release or migration impact is recorded.
