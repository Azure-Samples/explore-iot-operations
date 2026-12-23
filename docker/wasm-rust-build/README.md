# WASM Rust Build Base Image

This Docker image provides a base environment for building WebAssembly (WASM) applications with Rust targeting the `wasm32-wasip2` platform.

## Features

- Based on Alpine Linux with Rust 1.95.0
- Pre-configured for WASM compilation with `wasm32-wasip2` target
- Required build tools: clang, lld, musl-dev, git, perl, make, cmake
- Builds operators with `azure_iot_operations_wasm_graph` from crates.io

## Usage

Build this base image from this directory with `docker build -t aio-wasm-graph-wasm-rust-build .`. Use it as a build stage in multi-stage Docker builds for WASM operators:

```dockerfile
ARG IMAGE=aio-wasm-graph-wasm-rust-build
FROM $IMAGE AS operator-build

ARG APP_NAME
ARG BUILD_MODE="release"

WORKDIR /src
COPY ./Cargo.toml ./Cargo.toml
COPY ./src ./src

RUN if [ "${BUILD_MODE}" = "release" ]; then \
        cargo build --release --target wasm32-wasip2; \
    else \
        cargo build --target wasm32-wasip2; \
    fi

FROM scratch
ARG BUILD_MODE="release"
ARG APP_NAME
COPY --from=operator-build "/src/target/wasm32-wasip2/${BUILD_MODE}/${APP_NAME//-/_}.wasm" "${APP_NAME}.wasm"
ENTRYPOINT [ "${APP_NAME}.wasm" ]
```

## Build Arguments

- `RUST_VERSION`: Rust version to use (default: 1.95.0)
- `ARCH`: Target architecture (default: x86_64)

## Environment Variables

- `CARGO_NET_GIT_FETCH_WITH_CLI`: Use Git CLI for fetching dependencies

## Publishing

The [Rust builder workflow](../../.github/workflows/wasm-rust-build.yml) publishes the separate [standalone builder](../../samples/wasm/README.md#rust-builds-docker-builder) from `samples/wasm/Dockerfile`.
