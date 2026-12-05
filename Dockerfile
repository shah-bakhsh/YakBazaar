# Dart-only model gateway. No Flutter runtime or AI key is included.
# Build from the YakBazaar repository root.
FROM dart:3.14.2 AS build
WORKDIR /src
COPY server/lib/ server/lib/
COPY server/bin/ server/bin/
RUN dart compile exe server/bin/server.dart -o /src/yak_ai_gateway

# Minimal non-root runtime with CA certificates for HTTPS outbound calls.
FROM gcr.io/distroless/cc-debian12:nonroot
LABEL org.opencontainers.image.source="https://github.com/shah-bakhsh/YakBazaar"
LABEL org.opencontainers.image.description="YakBazaar authenticated read-only Gemini/Dart API gateway"
COPY --from=build /src/yak_ai_gateway /app/yak_ai_gateway
ENV HOST=0.0.0.0
ENV PORT=8088
EXPOSE 8088
ENTRYPOINT ["/app/yak_ai_gateway"]
