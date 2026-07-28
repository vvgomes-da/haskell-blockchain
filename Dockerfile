# syntax=docker/dockerfile:1

# ---- Build stage ----
# Official Haskell image pinned to the GHC version this project uses.
FROM haskell:9.10.3 AS build

WORKDIR /build

# System libraries required to build some Haskell deps:
#  - pkg-config + zlib1g-dev: needed by the `zlib` package (via warp/streaming-commons)
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        pkg-config \
        zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

# Copy only the files needed to resolve/build dependencies first,
# so this layer is cached and only rebuilt when deps change.
COPY haskell-blockchain.cabal cabal.project.freeze* ./

# Pre-fetch and build dependencies (cached layer).
RUN cabal update && cabal build --only-dependencies

# Now copy the rest of the source and build the executable.
COPY . .
RUN cabal build exe:haskell-blockchain

# Copy the built binary to a known path.
RUN mkdir -p /build/out \
    && cp "$(cabal list-bin exe:haskell-blockchain)" /build/out/haskell-blockchain

# ---- Runtime stage ----
# Slim Debian with just the shared libraries the GHC-compiled binary needs.
FROM debian:bookworm-slim AS runtime

# GHC binaries dynamically link against libgmp and libffi; ca-certificates
# is included for good measure (e.g. any outbound TLS).
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libgmp10 \
        libffi8 \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Run as a non-root user in production.
RUN useradd --system --create-home --shell /usr/sbin/nologin app
USER app
WORKDIR /home/app

COPY --from=build /build/out/haskell-blockchain /usr/local/bin/haskell-blockchain

# The server listens on port 3000 (hardcoded in Main.hs).
EXPOSE 3000

ENTRYPOINT ["/usr/local/bin/haskell-blockchain"]
