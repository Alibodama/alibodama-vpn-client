# GitHub workspace setup

The repository already has Issues, Projects and Wiki enabled. Actions run CI and release workflows. The following repository-level assets are checked in alongside this guide.

## Code
- `AGENTS.md` and `.github/copilot-instructions.md` describe repository rules and safe working practices.
- `.github/agents/` contains specialist Copilot agent profiles.
- `CONTRIBUTING.md`, `SECURITY.md`, `SUPPORT.md` and `CODE_OF_CONDUCT.md` define contribution and support expectations.

## Issues and pull requests
- Issue forms are in `.github/ISSUE_TEMPLATE/`.
- Pull request checklist is in `.github/PULL_REQUEST_TEMPLATE.md`.
- Use Issues for actionable, reproducible work; do not create placeholder issues solely to make the tab look busy.
- Use labels such as `bug`, `enhancement`, `documentation` and `question` to triage.

## Agents
Repository agents are stored in `.github/agents/*.agent.md`. On GitHub, open the **Agents** tab, choose this repository in the agent selector, and select a specialist profile. Availability depends on the user's Copilot plan and repository policy.

## Actions
- `build.yml`: tests and multi-platform release artifacts, including Flutter analysis and tests.
- `publish-version.yml`: creates and dispatches a versioned release build after CI.
- `docker.yml`: builds the Linux core container.
- `codeql.yml`: CodeQL analysis for the Go core using the supported autobuild path.
- `dependency-review.yml`: reviews changed dependency manifests and blocks newly introduced high-severity vulnerabilities.
- `scorecard.yml`: weekly OpenSSF supply-chain security analysis.

The CodeQL workflow currently scans Go. The Android Java/Kotlin bridge is built and checked by the main Flutter/Gradle CI; CodeQL's automatic builder could not identify the Flutter-managed Gradle build without first generating the Go AAR. Add a Java/Kotlin CodeQL job only after its explicit manual build steps are validated.

**Dependency Review prerequisite:** GitHub reported that Dependency Graph is not enabled for this repository. Open **Settings → Security → Code security and analysis** and enable **Dependency graph** first. Dependency Review is intentionally limited to dependency-manifest pull requests so unrelated documentation and code changes are not marked red while the setting is off.

## Projects
The repository setting permits Projects, but the available GitHub connection cannot create a GitHub Projects V2 board. To create it:
1. Open the **Projects** tab and choose **New project**.
2. Select **Board**, name it **Alibodama VPN Roadmap**, and add this repository as a source.
3. Add fields **Priority**, **Platform** and **Type** using the values in [PROJECT_ROADMAP.md](PROJECT_ROADMAP.md).
4. Create the Roadmap, By platform and Release readiness views.
5. Add Issues to the project as real work is triaged. Use [PROJECT_ROADMAP.md](PROJECT_ROADMAP.md) as the planning guide.

## Wiki
Wiki is enabled in the repository settings, but GitHub has not created the separate Wiki repository yet. Open **Wiki** and choose **Create the first page**. Use the starter pages in [docs/wiki](wiki/) as the initial Home, Installation, Troubleshooting and Architecture pages. After the first page exists, maintain those pages through the Wiki tab.

## Discussions
Discussions are currently disabled. To enable them, open **Settings → General → Features**, enable **Discussions**, and create categories:
- Announcements
- General
- Questions & Answers
- Ideas and feedback

Keep bug reports in Issues and security reports private.

## Security and quality
This repository is public, so it is eligible for GitHub CodeQL code scanning when Actions is enabled. The checked-in CodeQL workflow uses the advanced setup method. CodeQL results appear under **Security → Code scanning** after the workflow completes. See [GitHub's CodeQL documentation](https://docs.github.com/en/code-security/concepts/code-scanning/codeql/codeql-code-scanning).

To receive private vulnerability reports, open **Settings → Security → Code security and analysis** and enable private vulnerability reporting if the control is available.

## Settings: protect main
The GitHub connection can read repository metadata and rulesets but cannot change repository Settings or branch protection. In **Settings → Rules → Rulesets**, create a branch ruleset:
- Target branch: `main`
- Require a pull request before merging.
- Require the successful **Build / test** check and the CodeQL checks.
- Require conversation resolution.
- Block force pushes and branch deletion.
- Do not require signed commits unless the maintainer has configured commit signing.

Keep the release tag workflow and signing secrets unchanged. Review this rule before requiring approvals on a single-maintainer repository, because it can otherwise block the maintainer from merging.

## Insights
GitHub populates Insights from repository activity. Commits, Issues, pull requests, releases and contributors feed activity views automatically. Traffic views are visible only to repository administrators. No separate workflow is needed to fabricate metrics.
