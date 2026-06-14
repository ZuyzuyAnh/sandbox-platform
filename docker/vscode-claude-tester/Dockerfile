FROM opensandbox/vscode-claude:latest

USER root

# System deps for Playwright + Python
RUN apt-get update && apt-get install -y --no-install-recommends \
        python3 python3-pip \
        libnss3 libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 \
        libxkbcommon0 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 \
        libgbm1 libasound2 \
    && rm -rf /var/lib/apt/lists/*

# k6 — install from GitHub releases (supports amd64 + arm64)
RUN ARCH=$(dpkg --print-architecture) \
    && K6_VER=$(curl -fsSL https://api.github.com/repos/grafana/k6/releases/latest \
        | python3 -c "import sys,json; print(json.load(sys.stdin)['tag_name'])") \
    && curl -fsSL "https://github.com/grafana/k6/releases/download/${K6_VER}/k6-${K6_VER}-linux-${ARCH}.tar.gz" \
       | tar xz --strip-components=1 -C /usr/local/bin "k6-${K6_VER}-linux-${ARCH}/k6"

RUN pip3 install --no-cache-dir --break-system-packages pytest pytest-asyncio requests

RUN npm install -g newman playwright

RUN npx playwright install --with-deps chromium

USER vscode

WORKDIR /workspace
