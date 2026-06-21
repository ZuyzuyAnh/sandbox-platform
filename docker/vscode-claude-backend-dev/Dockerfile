FROM opensandbox/vscode-claude:latest

USER root

# Python 3, pip, venv + common backend system deps
RUN apt-get update && apt-get install -y --no-install-recommends \
        python3 python3-pip python3-venv \
        postgresql-client \
        redis-tools \
        httpie \
    && rm -rf /var/lib/apt/lists/*

# uv — fast Python package / project manager
RUN pip3 install --no-cache-dir --break-system-packages uv

# Docker CLI only (no daemon — connects to host socket if mounted)
RUN apt-get update \
    && install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/debian/gpg \
        | gpg --dearmor -o /etc/apt/keyrings/docker.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
        https://download.docker.com/linux/debian bookworm stable" \
        > /etc/apt/sources.list.d/docker.list \
    && apt-get update && apt-get install -y --no-install-recommends docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

USER vscode

WORKDIR /workspace
