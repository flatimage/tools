FROM alpine:3.20

RUN apk add build-base libc++-static libpng-dev libpng-static libjpeg-turbo \
  jpeg-dev libjpeg-turbo-dev libjpeg-turbo-static zlib-static libxml2 \
  libxml2-dev libxml2-static xz-static clang

# Use clang — GCC segfaults under QEMU emulation on non-x86_64
ENV CC=clang

# Copy source
COPY upstream/imagemagick /build/imagemagick
WORKDIR /build/imagemagick

ENV LDFLAGS="-static"
ENV CFLAGS="-no-pie --static -Wl,-static"
ENV CXXFLAGS="-no-pie --static -Wl,-static"

RUN ./configure --disable-shared --enable-static --without-threads \
  --with-magick-plus-plus=no --with-modules=yes --enable-hdri=no \
  --with-png=yes --with-jpeg=yes --with-xml=yes --without-x

RUN make -j1

RUN mkdir -p /dist && cp utilities/magick /dist

RUN strip -s -R .comment -R .gnu.version --strip-unneeded /dist/magick
