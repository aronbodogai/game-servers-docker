# Dockerfile for Factorio Headless Server
FROM ubuntu:22.04

RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        wget \
        ca-certificates \
        xz-utils \
        tar \
        rclone && \
    rm -rf /var/lib/apt/lists/* && \
    useradd -m -d /opt/factorio -s /bin/bash factorio

WORKDIR /opt

# Download and extract Factorio headless server (.tar.xz)
RUN wget -O factorio_headless.tar.xz https://factorio.com/get-download/stable/headless/linux64 && \
    tar -xf factorio_headless.tar.xz && \
    rm factorio_headless.tar.xz && \
    mkdir -p /opt/factorio/mods /opt/factorio/saves /opt/factorio/data && \
    chown -R factorio:factorio /opt/factorio

USER root
WORKDIR /opt/factorio

# Copy entrypoint script and set permissions
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh && chown factorio:factorio /usr/local/bin/entrypoint.sh

USER factorio

# Entrypoint to start the server; will select specific save if .save_name.txt present
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
