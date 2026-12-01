<div align="center">

# 🥚 ptero-yolks

**Small, non-root, multi-arch Docker images ("yolks") for Pterodactyl and Pelican panels.**

[![CI](https://github.com/IvanowGG/ptero-yolks/actions/workflows/ci.yml/badge.svg)](https://github.com/IvanowGG/ptero-yolks/actions/workflows/ci.yml)
[![Release](https://github.com/IvanowGG/ptero-yolks/actions/workflows/release.yml/badge.svg)](https://github.com/IvanowGG/ptero-yolks/actions/workflows/release.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Docker](https://img.shields.io/badge/docker-multi--arch-2496ED?logo=docker&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-amd64%20%7C%20arm64-555)

<img src="docs/screenshots/test-run.png" alt="scripts/test.sh building and smoke-testing every yolk" width="820">

</div>

## Features

- **8 images** from one matrix: Java 21 and 25 (Minecraft, Velocity), Node.js 22 and 24, Python 3.13, Bun, Go, and a generic Debian base.
- **Drop-in compatible with Wings**: `/home/container` workdir, `container` user (uid/gid **988**, the Wings default), `STARTUP` with `{{VARIABLE}}` placeholders expanded exactly like the official yolks, `INTERNAL_IP` exported.
- **tini as PID 1** (`tini -g`), so `stop` signals reach the whole process group and zombies are reaped. `STOPSIGNAL SIGINT` like upstream.
- **Safer placeholder expansion**: only valid identifiers (`{{SERVER_PORT}}`) become `${SERVER_PORT}`; anything else is left untouched.
- **Readable console**: the runtime version and the fully expanded startup line are printed before the server starts.
- **Multi-arch** (linux/amd64, linux/arm64) builds pushed to GHCR, rebuilt weekly for base image security fixes. The arm64 build was checked locally with buildx + QEMU (`arch=aarch64`).
- **Tested**: every image is built and run in CI with a Wings-style startup line; Dockerfiles go through hadolint, scripts through shellcheck.

## Quick start

```bash
docker pull ghcr.io/ivanowgg/ptero-yolks:java_21
docker run --rm -e STARTUP='java -version && echo running on port {{SERVER_PORT}}' \
  -e SERVER_PORT=25565 ghcr.io/ivanowgg/ptero-yolks:java_21
```

In the panel, add the image to an egg (**Admin → Nests → Egg → Docker Images**):

```text
Java 21|ghcr.io/ivanowgg/ptero-yolks:java_21
```

## Images

| Tag | Base image | Runtime | Typical use |
|-----|------------|---------|-------------|
| `java_21` | `eclipse-temurin:21-jre-noble` | Temurin JRE 21 | Minecraft 1.20.5 to 1.21.x, Velocity |
| `java_25` | `eclipse-temurin:25-jre-noble` | Temurin JRE 25 | Newest Paper builds |
| `nodejs_22` | `node:22-trixie-slim` | Node.js 22 LTS | Discord bots, web apps |
| `nodejs_24` | `node:24-trixie-slim` | Node.js 24 LTS | Discord bots, web apps |
| `python_3.13` | `python:3.13-slim-trixie` | CPython 3.13 | Bots, scripts, APIs |
| `bun_1` | `oven/bun:1-slim` | Bun 1.x | TypeScript apps |
| `go_1.25` | `golang:1.25-trixie` | Go 1.25 toolchain | Build and run Go servers |
| `debian` | `debian:trixie-slim` | none | Static binaries, custom stacks |

Sizes in the test output are uncompressed on-disk sizes; pulls are roughly a quarter of that (for example `debian` is about 70 MB compressed). Every image adds `tini`, `iproute2`, `ca-certificates`, `curl`, `git` and `tzdata`. Release tags are also published as `<tag>-vX.Y.Z` (for example `java_21-v1.0.0`) for pinning.

## How the entrypoint works

Wings starts the container with the egg's startup line in `STARTUP` and every egg variable as an environment variable:

```text
STARTUP="java -Xms128M -Xmx{{SERVER_MEMORY}}M -jar {{SERVER_JARFILE}}"
SERVER_MEMORY=2048   SERVER_JARFILE=server.jar
```

[`entrypoint.sh`](entrypoint.sh) then:

1. `cd /home/container` and exports `INTERNAL_IP` (the container's address, read from `ip route`).
2. Prints the runtime version (`YOLK_VERSION_CMD`, set per image).
3. Rewrites `{{NAME}}` to `${NAME}` for valid shell identifiers only.
4. Prints `container@pterodactyl~ java -Xms128M -Xmx2048M -jar server.jar` with the values filled in.
5. `eval`s the line, so `&&`, `$(...)` and `if` blocks in startup commands keep working.

If `STARTUP` is empty it exits with a clear error instead of starting a shell.

## Installation

| Way | Command |
|-----|---------|
| Pull from GHCR | `docker pull ghcr.io/ivanowgg/ptero-yolks:<tag>` |
| Build one locally | `docker build -f java/Dockerfile --build-arg JAVA_VERSION=21 -t ptero-yolks:java_21 .` |
| Build and test all | `scripts/test.sh` |
| Your own registry | Fork, then the **Release** workflow pushes to `ghcr.io/<you>/ptero-yolks` with no secrets to set |

## Usage

Run a yolk outside the panel exactly like Wings would:

```bash
docker run --rm -it -p 25565:25565 -v "$PWD/server:/home/container" \
  -e SERVER_MEMORY=2048 -e SERVER_JARFILE=paper.jar \
  -e STARTUP='java -Xms128M -Xmx{{SERVER_MEMORY}}M -jar {{SERVER_JARFILE}} nogui' \
  ghcr.io/ivanowgg/ptero-yolks:java_21
```

Output of the smoke test for one image:

```text
==> ptero-yolks:python_3.13 (python, PYTHON_VERSION=3.13)
  | Python 3.13.18
  | container@pterodactyl~ echo "port=25565 memory=1024M user=$(id -un) ..." && python -c ...
  | port=25565 memory=1024M user=container uid=988 cwd=/home/container pid1=tini
  | python 3.13.18
  PASS python_3.13 (313 MB)
```

## Configuration

| Variable | Set by | Default | Purpose |
|----------|--------|---------|---------|
| `STARTUP` | Wings / you | (required) | Startup command with `{{VAR}}` placeholders |
| `SERVER_PORT`, `SERVER_MEMORY`, `SERVER_IP` | Wings | none | Standard Pterodactyl variables, usable as placeholders |
| `TZ` | Wings / you | `UTC` | Container time zone |
| `INTERNAL_IP` | entrypoint | detected | Container IP for apps that must bind explicitly |
| `YOLK_VERSION_CMD` | image | per image | Command printed at start (for example `java -version`) |

Build arguments: `JAVA_VERSION`, `NODE_VERSION`, `PYTHON_VERSION`, `BUN_VERSION`, `GO_VERSION`, `DEBIAN_RELEASE`. Add a variant by adding one line to [`images.json`](images.json); CI and the release matrix read that file.

## Screenshots

| Build and test every image | One image in detail |
|---|---|
| ![test run](docs/screenshots/test-run.png) | ![java](docs/screenshots/java-run.png) |

![How ptero-yolks and ptero-eggs fit together](docs/screenshots/architecture.png)

## Project structure

```text
entrypoint.sh          shared entrypoint (startup variable expansion)
images.json            build matrix: family, build arg, version, tag
java/ nodejs/ python/  one Dockerfile per runtime family,
bun/ go/ debian/       version picked with a build arg
scripts/test.sh        build + Wings-style smoke test for every image
.github/workflows/
  ci.yml               shellcheck, hadolint, build + test matrix
  release.yml          multi-arch buildx push to GHCR, GitHub release on v* tags
```

## Development and tests

```bash
scripts/test.sh                 # build and test all images
scripts/test.sh java_21 debian  # only some tags
SKIP_BUILD=1 scripts/test.sh    # test already built images
shellcheck entrypoint.sh scripts/*.sh
```

The test runs each image with a startup line that mixes placeholders, `$(...)` and `&&`, and checks: placeholders expanded, user `container` with uid 988, working directory `/home/container`, `tini` as PID 1, the console line printed, an empty `STARTUP` rejected, invalid placeholders left alone, and `docker stop` delivering SIGINT through tini so the server exits cleanly with code 0.

## Roadmap

- Java 17 and 8 images for older modpacks
- Optional Steam/SteamCMD yolk
- SBOM and provenance attestations on published images

## Related

- [ptero-eggs](https://github.com/IvanowGG/ptero-eggs): eggs that use these images

## License

[MIT](LICENSE) © 2026 Ivailo Ivanov
