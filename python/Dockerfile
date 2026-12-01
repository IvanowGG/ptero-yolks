# syntax=docker/dockerfile:1
# ptero-yolks Python image. Build from the repository root:
#   docker build -f python/Dockerfile --build-arg PYTHON_VERSION=3.13 -t ptero-yolks:python .
ARG PYTHON_VERSION=3.13
FROM python:${PYTHON_VERSION}-slim-trixie
LABEL org.opencontainers.image.title="ptero-yolks python" \
      org.opencontainers.image.description="Python yolk for Pterodactyl/Pelican" \
      org.opencontainers.image.licenses="MIT"
ENV PIP_DISABLE_PIP_VERSION_CHECK=1 PIP_NO_CACHE_DIR=1 PYTHONUNBUFFERED=1

# Runtime helpers Pterodactyl eggs expect: tini (PID 1), iproute2 (INTERNAL_IP),
# curl/git/ca-certificates for downloads, tzdata for TZ.
RUN apt-get update \
 && apt-get install -y --no-install-recommends tini iproute2 ca-certificates curl git tzdata \
 && rm -rf /var/lib/apt/lists/* \
 && useradd -m -d /home/container -s /bin/bash -u 988 -U container

ENV USER=container HOME=/home/container TZ=UTC YOLK_VERSION_CMD="python --version"
WORKDIR /home/container
COPY --chmod=0755 entrypoint.sh /entrypoint.sh

USER 988:988
STOPSIGNAL SIGINT
ENTRYPOINT ["/usr/bin/tini", "-g", "--"]
CMD ["/entrypoint.sh"]
