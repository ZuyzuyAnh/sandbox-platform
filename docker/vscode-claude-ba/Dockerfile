FROM opensandbox/vscode-claude:latest

USER root

# Python runtime (Node.js 20 already in base image)
RUN apt-get update && apt-get install -y --no-install-recommends \
        python3 python3-pip python3-venv \
    && rm -rf /var/lib/apt/lists/*

USER vscode

WORKDIR /workspace
