# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-01

### Added
- Yolks for Java 21 and 25 (Temurin JRE), Node.js 22 and 24, Python 3.13, Bun 1, Go 1.25 and generic Debian trixie.
- Shared `entrypoint.sh`: `{{VAR}}` startup placeholder expansion (valid identifiers only), `INTERNAL_IP`, runtime version banner, expanded startup line, clear error when `STARTUP` is empty.
- Non-root `container` user (uid/gid 988), `/home/container` workdir, `tini -g` as PID 1, `STOPSIGNAL SIGINT`.
- `images.json` build matrix shared by CI and release.
- `scripts/test.sh` Wings-style smoke test for every image, including a graceful `docker stop` check.
- CI: shellcheck, hadolint, per-image build and test. Release: multi-arch (amd64/arm64) push to GHCR, weekly rebuilds, GitHub release on `v*` tags.

[Unreleased]: https://github.com/IvanowGG/ptero-yolks/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/IvanowGG/ptero-yolks/releases/tag/v1.0.0
