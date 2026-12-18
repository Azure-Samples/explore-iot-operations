ARG RUST_VERSION=1.95.0
FROM rust:${RUST_VERSION}-alpine

ARG ARCH="x86_64"

RUN apk add --no-cache clang lld musl-dev git perl make cmake
RUN rustup target add wasm32-wasip2 ${ARCH}-unknown-linux-gnu

ENV CARGO_NET_GIT_FETCH_WITH_CLI=true

WORKDIR /src
