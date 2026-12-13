FROM ghcr.io/astral-sh/uv:0.13.15 AS uv
FROM oven/bun:1.4.5-slim AS bun

FROM node:26-trixie-slim

# Links the published package to its repo on GitHub.
LABEL org.opencontainers.image.source="https://github.com/ryanspletzer/claude-devcontainer"

# Claude Code is updated by rebuilding the image; the auto-updater is off.
ARG CLAUDE_CODE_VERSION=latest
ARG MARKDOWNLINT_CLI2_VERSION=0.24.2

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    aggregate \
    ca-certificates \
    curl \
    dnsutils \
    gh \
    git \
    gnupg \
    iproute2 \
    ipset \
    iptables \
    jq \
    less \
    make \
    nano \
    procps \
    python3 \
    ripgrep \
    shellcheck \
    sudo \
    unzip \
  && rm -rf /var/lib/apt/lists/*

COPY --from=uv /uv /uvx /usr/local/bin/
COPY --from=bun /usr/local/bin/bun /usr/local/bin/bun
RUN ln -s bun /usr/local/bin/bunx

# The three-day dependency cool-down, for this build and for the container
# user, in each package manager's own unit: days for npm, seconds for Bun.
# npm reads min-release-age from 11.10; fail on an older one instead of
# silently installing without the gate.
COPY bunfig.toml /root/.bunfig.toml
COPY bunfig.toml /home/node/.bunfig.toml
RUN npm config set --global min-release-age=3 \
  && test "$(npm config get min-release-age)" = "3"

# Bun is the package manager for everything except Claude Code.
# Bun's cool-down also skips releases that were superseded within the window,
# which would hold a package that ships daily about a week further back, so
# Claude Code alone is installed with npm.
RUN npm install --global --min-release-age=3 "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
  && npm cache clean --force
RUN BUN_INSTALL=/usr/local bun add --global "markdownlint-cli2@${MARKDOWNLINT_CLI2_VERSION}" \
  && rm -rf /root/.bun/install/cache

COPY --chmod=0755 init-firewall.sh /usr/local/bin/init-firewall.sh
COPY allowed-domains.txt /etc/claude-firewall/allowed-domains.txt
COPY gitconfig /etc/gitconfig
COPY managed-memory.md /etc/claude-code/CLAUDE.md

# The firewall script is the only thing the user may run as root.
# Do not add passwordless sudo (the devcontainer common-utils feature does):
# it would let the agent switch the firewall off.
RUN echo 'node ALL=(root) NOPASSWD: /usr/local/bin/init-firewall.sh' > /etc/sudoers.d/node-firewall \
  && chmod 0440 /etc/sudoers.d/node-firewall \
  && install -d -o node -g node /home/node/.claude /home/node/.cache /workspaces

ENV DEVCONTAINER=true \
  CLAUDE_CONFIG_DIR=/home/node/.claude \
  DISABLE_AUTOUPDATER=1 \
  CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
  UV_LINK_MODE=copy

USER node
WORKDIR /workspaces
