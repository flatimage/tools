FROM alpine:3.20

# Install deps
RUN apk update && apk add alpine-sdk gnupg bash autoconf bison wget tar ncurses-libs clang

# Use clang — GCC segfaults under QEMU emulation on non-x86_64
ENV CC=clang

ARG BASH_VERSION

# Download and extract bash
WORKDIR /build
RUN wget http://ftpmirror.gnu.org/gnu/bash/bash-$BASH_VERSION.tar.gz
RUN tar -xf bash-$BASH_VERSION.tar.gz
RUN mv bash-$BASH_VERSION bash

# Copy patch and apply
COPY patches/bash.patch /build/
RUN cd /build && patch -p1 < bash.patch
WORKDIR /build/bash

# Set compilation flags (-O0: optimizer triggers QEMU segfaults on some architectures)
ENV CFLAGS="-O0 -static"
ENV CPPFLAGS="-O0 -static"

# Compile bash
RUN autoconf -f
RUN ./configure --without-bash-malloc --disable-nls
RUN make -s -j1

# Copy static binary
RUN mkdir -p /dist
RUN cp bash /dist/bash

# Strip
RUN strip -s -R .comment -R .gnu.version --strip-unneeded /dist/bash
