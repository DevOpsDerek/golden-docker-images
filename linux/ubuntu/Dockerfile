# Built by scripts/images.sh, which passes the base image from images.json.
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

ARG DEBIAN_FRONTEND=noninteractive

# Recent Ubuntu bases include Pebble, a service manager these images do not use.
# Removing it also removes its vulnerabilities.
RUN apt-get -o Acquire::Retries=5 update \
    && apt-get -o Acquire::Retries=5 upgrade -y \
    && apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
        ca-certificates \
        curl \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* \
    && rm -f /usr/bin/pebble \
    && useradd --create-home --uid 10001 --shell /bin/bash app

USER 10001
WORKDIR /home/app

ENTRYPOINT []
CMD ["/bin/bash"]
