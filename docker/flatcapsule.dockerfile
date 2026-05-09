FROM alpine:latest

RUN apk update && apk add wget

ARG FLATCAPSULE_URL_RELEASE

RUN mkdir -p /dist
RUN wget -O /dist/flatcapsule "${FLATCAPSULE_URL_RELEASE}"
RUN chmod +x /dist/flatcapsule
