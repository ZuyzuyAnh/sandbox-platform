FROM sandbox-registry.cn-zhangjiakou.cr.aliyuncs.com/opensandbox/vscode:latest

USER root

# Base image has code-server only; Node/npm are required for Claude Code (Node 18+).
# Using NodeSource repo instead of Debian's default packages — avoids stale apt cache
# hash mismatches and ensures a current Node.js LTS version.
RUN apt-get update && apt-get install -y --no-install-recommends \
        curl ca-certificates git \
        net-tools iproute2 iputils-ping dnsutils \
    && curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && npm install -g @anthropic-ai/claude-code@latest --quiet \
    && rm -rf /var/lib/apt/lists/*

RUN echo '#!/bin/bash\nexport ANTHROPIC_AUTH_TOKEN=${ANTHROPIC_AUTH_TOKEN}\nexec claude "$@"' \
    > /usr/local/bin/claude-auth && chmod +x /usr/local/bin/claude-auth

RUN chsh -s /bin/bash vscode

ENV TERM=xterm-256color

USER vscode

# When 'npm run dev' is run inside a Vite project, auto-inject --base ./
# so all asset paths are relative. This makes the URL printed in the terminal
# (e.g. http://localhost:5173) work when clicked — code-server rewrites it to
# /proxy/5173/ which is a subpath, and relative assets load correctly through it.
RUN printf '\nnpm() {\n  if [ "$1" = "run" ] && [ "$2" = "dev" ]; then\n    for f in vite.config.js vite.config.ts vite.config.mjs vite.config.cjs; do\n      if [ -f "$f" ]; then command npm run dev -- --base ./ "${@:3}"; return; fi\n    done\n  fi\n  command npm "$@"\n}\nexport -f npm\n' >> ~/.bashrc

WORKDIR /workspace

# Auto-start code-server (base image CMD is just bash — must override)
CMD ["/bin/bash", "-c", "code-server --bind-addr 0.0.0.0:8443 --auth none /workspace"]
