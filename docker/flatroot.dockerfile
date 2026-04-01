FROM alpine:latest

RUN apk update && apk add wget

ARG FLATROOT_URL_RELEASE

RUN mkdir -p /dist
RUN wget -O /dist/flatroot "${FLATROOT_URL_RELEASE}"
RUN chmod +x /dist/flatroot
