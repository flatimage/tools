FROM alpine:latest

RUN apk update && apk add wget

ARG DWARFS_VERSION
ARG ARCH
ARG DWARFS_SOURCE

RUN mkdir -p /dist
RUN DWARFS_VERSION_NOPFX="${DWARFS_VERSION#v}" \
    && wget -O /dist/dwarfs_aio "${DWARFS_SOURCE}/releases/download/${DWARFS_VERSION}/dwarfs-universal-${DWARFS_VERSION_NOPFX}-Linux-${ARCH}"
RUN chmod +x /dist/dwarfs_aio
