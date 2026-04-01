FROM alpine:latest

RUN apk add --no-cache gcc make musl-dev bash \
  pkgconfig upx fuse-static fuse-dev glib-dev \
  glib-static attr-dev attr-static

# Copy source
COPY upstream/ciopfs /build/ciopfs
WORKDIR /build/ciopfs

# Build
ENV LDFLAGS="-static"
RUN make

# Strip
RUN strip -s -R .comment -R .gnu.version --strip-unneeded ciopfs
