FROM alpine:latest

# Install deps
RUN apk update && apk add alpine-sdk gnupg bash autoconf bison wget tar ncurses-libs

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

# Set compilation flags
ENV CFLAGS="${CFLAGS:-} -Os -static"
ENV CPPFLAGS="$CFLAGS"

# Compile bash
RUN autoconf -f
RUN ./configure --without-bash-malloc --enable-silent-rules
RUN make -s -j$(nproc)

# Copy static binary
RUN mkdir -p /dist
RUN cp bash /dist/bash

# Strip
RUN strip -s -R .comment -R .gnu.version --strip-unneeded /dist/bash
