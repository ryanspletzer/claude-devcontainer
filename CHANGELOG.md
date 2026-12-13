# Changelog

All notable changes to this image are recorded here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-13

### Added

- Bun 1.4.5, with the three-day cool-down set in the container user's `bunfig.toml`.

### Changed

- markdownlint-cli2 is installed with Bun.
  Claude Code is still installed with npm, whose cool-down tracks its daily releases more closely than Bun's.

## [0.1.0] - 2026-12-13

### Added

- Base image on Node 24 (Debian trixie) with Claude Code, uv, `gh`, `jq`, ripgrep, shellcheck, and markdownlint-cli2.
- `init-firewall.sh`: a default-deny egress firewall that fails closed, allows only tcp/443 to an allowlist,
  limits DNS to the configured resolvers, blocks IPv6, and can be re-run to refresh addresses.
- A system git config that requires signing, so commits attempted in the container fail.
- A managed Claude Code memory file describing the container's limits to the agent.
- Multi-architecture (amd64 and arm64) images published to `ghcr.io/ryanspletzer/claude-devcontainer`.

[Unreleased]: https://github.com/ryanspletzer/claude-devcontainer/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/ryanspletzer/claude-devcontainer/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/ryanspletzer/claude-devcontainer/releases/tag/v0.1.0
