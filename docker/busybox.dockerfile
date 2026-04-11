FROM alpine:3.20

# Requirements
RUN apk update && apk upgrade
RUN apk add --no-cache build-base linux-headers clang

# Use clang — GCC segfaults under QEMU emulation on non-x86_64
ENV CC=clang

# Copy source
COPY upstream/busybox /build/busybox
WORKDIR /build/busybox

# Static binary
ENV LDFLAGS="-static"

# Build (HOSTCC needed — kbuild uses gcc for host tools even with CC=clang)
RUN make CC=clang HOSTCC=clang defconfig
RUN sed -i "s/CONFIG_SHA1_HWACCEL=y/CONFIG_SHA1_HWACCEL=n/" .config
RUN sed -i "s/CONFIG_SHA256_HWACCEL=y/CONFIG_SHA256_HWACCEL=n/" .config
## Causes the compilation to break if turn on
RUN sed -i "s/CONFIG_TC=y/CONFIG_TC=n/" .config
RUN make CC=clang HOSTCC=clang -j1

# Strip
RUN strip -s -R .comment -R .gnu.version --strip-unneeded busybox
