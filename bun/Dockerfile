# syntax=docker/dockerfile:1
# ptero-yolks Bun image. Build from the repository root:
#   docker build -f bun/Dockerfile --build-arg BUN_VERSION=1 -t ptero-yolks:bun .
ARG BUN_VERSION=1
FROM oven/bun:${BUN_VERSION}-slim
LABEL org.opencontainers.image.title="ptero-yolks bun" \
      org.opencontainers.image.description="Bun yolk for Pterodactyl/Pelican" \
      org.opencontainers.image.licenses="MIT"

# Runtime helpers Pterodactyl eggs expect: tini (PID 1), iproute2 (INTERNAL_IP),
# curl/git/ca-certificates for downloads, tzdata for TZ.
RUN apt-get update \
 && apt-get install -y --no-install-recommends tini iproute2 ca-certificates curl git tzdata \
 && rm -rf /var/lib/apt/lists/* \
 && useradd -m -d /home/container -s /bin/bash -u 988 -U container

ENV USER=container HOME=/home/container TZ=UTC YOLK_VERSION_CMD="echo bun $(bun --version)"
WORKDIR /home/container
COPY --chmod=0755 entrypoint.sh /entrypoint.sh

USER 988:988
STOPSIGNAL SIGINT
ENTRYPOINT ["/usr/bin/tini", "-g", "--"]
CMD ["/entrypoint.sh"]
