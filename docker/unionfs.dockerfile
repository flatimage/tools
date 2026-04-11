FROM alpine:latest

# Install deps
RUN apk update && apk upgrade
RUN apk add --no-cache build-base linux-headers cmake libbsd-dev fuse-dev \
  fuse3-dev fuse3-static patch clang

# Use clang — GCC segfaults under QEMU emulation on non-x86_64
ENV CC=clang

# Copy source and patch
COPY upstream/unionfs /build/unionfs
COPY patches/unionfs.patch /build/

# Patch
RUN cd /build && patch -p1 < unionfs.patch
WORKDIR /build/unionfs

# Compile
ENV LD_FLAGS="-static"
RUN cmake -H. -DWITH_LIBFUSE3=TRUE -DWITH_XATTR=TRUE -DCMAKE_C_COMPILER=clang -Bbuild
RUN cmake --build build

# Strip
RUN strip -s -R .comment -R .gnu.version --strip-unneeded build/src/unionfs

# Copy to distribution directory
RUN mkdir -p /dist && cp build/src/unionfs /dist/unionfs
