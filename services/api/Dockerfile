# syntax=docker/dockerfile:1

FROM swift:6.4.2-noble AS build
WORKDIR /build

# Cache dependency downloads until the package manifest or lockfile changes.
COPY Package.swift Package.resolved ./
RUN swift package resolve --force-resolved-versions

COPY . .
RUN swift build --configuration release --product jlpt-api --force-resolved-versions \
    && mkdir /staging \
    && cp "$(swift build --configuration release --show-bin-path)/jlpt-api" /staging/ \
    && find "$(swift build --configuration release --show-bin-path)" \
        -maxdepth 1 -name '*.resources' -exec cp -R {} /staging/ \;

FROM swift:6.4.2-noble-slim AS runtime

RUN apt-get update \
    && apt-get install --yes --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --uid 10001 --user-group --create-home --home-dir /app app

WORKDIR /app
COPY --from=build /staging/ ./
USER app:app

ENV HTTP_ADDR=:8080 \
    SHUTDOWN_TIMEOUT=10s

EXPOSE 8080
STOPSIGNAL SIGTERM
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD curl --fail --silent --show-error --max-time 2 "http://127.0.0.1:${HTTP_ADDR##*:}/healthz" || exit 1

ENTRYPOINT ["/app/jlpt-api"]
