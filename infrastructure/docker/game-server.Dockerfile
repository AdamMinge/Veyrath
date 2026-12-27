# Build context: repository root (see .dockerignore for what it contains)

FROM debian:trixie-20261218-slim AS build
# hadolint ignore=DL3008 # Debian removes old package versions, so pins would break.
RUN apt-get update \
    && apt-get install --yes --no-install-recommends ca-certificates curl unzip \
    && rm -rf /var/lib/apt/lists/*
COPY tools/versions.env tools/install-godot.sh /tools/
RUN /tools/install-godot.sh /opt/godot
COPY game/ /app/game/
# The client is not part of this image, so its scene cannot be the default.
RUN sed -i 's#^run/main_scene=.*#run/main_scene="res://server/bootstrap/server_main.tscn"#' \
        /app/game/project.godot \
    && /opt/godot/godot --headless --path /app/game --import

FROM debian:trixie-20261218-slim
RUN useradd --uid 10001 --create-home veyrath
COPY --from=build /opt/godot/godot /usr/local/bin/godot
COPY --from=build --chown=veyrath /app/game /app/game
COPY tools/graceful-godot.sh infrastructure/docker/game-server-healthcheck.sh /usr/local/bin/
USER 10001
EXPOSE 7777/udp
ENTRYPOINT ["graceful-godot.sh", "godot", "--headless", "--path", "/app/game"]
