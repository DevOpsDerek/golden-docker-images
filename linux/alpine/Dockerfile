# Built by scripts/images.sh, which passes the base image from images.json.
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

RUN apk upgrade --no-cache \
    && apk add --no-cache ca-certificates curl \
    && adduser -D -u 10001 -s /bin/sh app

USER 10001
WORKDIR /home/app

CMD ["/bin/sh"]
