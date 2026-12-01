# syntax=docker/dockerfile:1
# ptero-yolks Java (Minecraft) image. Build from the repository root:
#   docker build -f java/Dockerfile --build-arg JAVA_VERSION=21 -t ptero-yolks:java .
ARG JAVA_VERSION=21
FROM eclipse-temurin:${JAVA_VERSION}-jre-noble
LABEL org.opencontainers.image.title="ptero-yolks java" \
      org.opencontainers.image.description="Eclipse Temurin JRE yolk for Pterodactyl/Pelican (Minecraft, Velocity)" \
      org.opencontainers.image.licenses="MIT"

# Runtime helpers Pterodactyl eggs expect: tini (PID 1), iproute2 (INTERNAL_IP),
# curl/git/ca-certificates for downloads, tzdata for TZ.
RUN apt-get update \
 && apt-get install -y --no-install-recommends tini iproute2 ca-certificates curl git tzdata \
 && rm -rf /var/lib/apt/lists/* \
 && useradd -m -d /home/container -s /bin/bash -u 988 -U container

ENV USER=container HOME=/home/container TZ=UTC YOLK_VERSION_CMD="java -version"
WORKDIR /home/container
COPY --chmod=0755 entrypoint.sh /entrypoint.sh

USER 988:988
STOPSIGNAL SIGINT
ENTRYPOINT ["/usr/bin/tini", "-g", "--"]
CMD ["/entrypoint.sh"]
