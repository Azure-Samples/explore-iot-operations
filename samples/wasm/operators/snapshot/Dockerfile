ARG IMAGE=aio-wasm-graph-wasm-rust-build
FROM $IMAGE AS operator-build

ARG APP_NAME
ARG BUILD_MODE="release"

ENV CARGO_NET_GIT_FETCH_WITH_CLI=true

# Use unique path per operator to support debugging multiple operators
WORKDIR /src/${APP_NAME}
COPY ./Cargo.toml ./Cargo.toml
COPY ./src ./src
COPY ./wit ./wit

RUN if [ "${BUILD_MODE}" = "release" ]; then \
        cargo build --release --target wasm32-wasip2; \
    else \
        cargo build --target wasm32-wasip2; \
    fi

FROM scratch
ARG BUILD_MODE="release"
ARG APP_NAME
COPY --from=operator-build "/src/${APP_NAME}/target/wasm32-wasip2/${BUILD_MODE}/${APP_NAME//-/_}.wasm" "${APP_NAME}.wasm"
ENTRYPOINT [ "${APP_NAME}.wasm" ]
