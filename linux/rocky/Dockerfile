# Built by scripts/images.sh, which passes the base image from images.json.
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

# --allowerasing lets the full curl replace curl-minimal.
RUN dnf -y --setopt=retries=5 upgrade \
    && dnf -y --setopt=retries=5 install --allowerasing ca-certificates curl shadow-utils \
    && dnf clean all \
    && rm -rf /var/cache/dnf \
    && useradd --create-home --uid 10001 --shell /bin/bash app

USER 10001
WORKDIR /home/app

CMD ["/bin/bash"]
