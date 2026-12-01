# syntax=docker/dockerfile:1
# ptero-yolks Go image. Build from the repository root:
#   docker build -f go/Dockerfile --build-arg GO_VERSION=1.25 -t ptero-yolks:go .
ARG GO_VERSION=1.25
FROM golang:${GO_VERSION}-trixie
LABEL org.opencontainers.image.title="ptero-yolks go" \
      org.opencontainers.image.description="Go toolchain yolk for Pterodactyl/Pelican" \
      org.opencontainers.image.licenses="MIT"
# Module and build caches live in the server volume so they persist.
ENV GOPATH=/home/container/.go GOCACHE=/home/container/.cache/go-build CGO_ENABLED=0

# Runtime helpers Pterodactyl eggs expect: tini (PID 1), iproute2 (INTERNAL_IP),
# curl/git/ca-certificates for downloads, tzdata for TZ.
RUN apt-get update \
 && apt-get install -y --no-install-recommends tini iproute2 ca-certificates curl git tzdata \
 && rm -rf /var/lib/apt/lists/* \
 && useradd -m -d /home/container -s /bin/bash -u 988 -U container

ENV USER=container HOME=/home/container TZ=UTC YOLK_VERSION_CMD="go version"
WORKDIR /home/container
COPY --chmod=0755 entrypoint.sh /entrypoint.sh

USER 988:988
STOPSIGNAL SIGINT
ENTRYPOINT ["/usr/bin/tini", "-g", "--"]
CMD ["/entrypoint.sh"]
