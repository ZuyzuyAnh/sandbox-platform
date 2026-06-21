FROM opensandbox/vscode-claude:latest

USER root

# Node.js 20 + npm are already in the base image.
# Add yarn and pnpm as alternative package managers.
RUN npm install -g yarn pnpm

# Vite, Storybook CLI, ESLint, Prettier as global dev tools.
RUN npm install -g vite create-vite storybook eslint prettier

USER vscode

WORKDIR /workspace
