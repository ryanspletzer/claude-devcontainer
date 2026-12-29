# claude-devcontainer

[![CI](https://github.com/ryanspletzer/claude-devcontainer/actions/workflows/ci.yml/badge.svg)](https://github.com/ryanspletzer/claude-devcontainer/actions/workflows/ci.yml)

A base container image for running [Claude Code](https://claude.com/claude-code) against a repo
without giving it the host.

The container edits, builds, and tests.
The host reviews, signs, commits, and pushes.

## What the image contains

- Claude Code, with the auto-updater off (rebuild the image to update it).
- Node 24, Bun, uv, git, `gh`, `jq`, ripgrep, shellcheck, markdownlint-cli2, and Python 3.
- `init-firewall.sh`, a default-deny egress firewall.
- A system git config that requires signing, so a commit attempted inside fails instead of landing unsigned.
- A managed Claude Code memory file that tells the agent it is in a container and what that means.

The container user is `node`.
It can run the firewall script through `sudo` and nothing else.

## Get the image

Releases are published for amd64 and arm64:

```bash
docker pull ghcr.io/ryanspletzer/claude-devcontainer:latest
```

Each release is also tagged with its version, for example `:0.1.0`.

## Build

```bash
make build   # builds ghcr.io/ryanspletzer/claude-devcontainer:latest locally
make smoke   # builds, runs the firewall self-test, checks the tools
make check   # lint, zizmor, typos, betterleaks, and smoke
```

## Use

The image is meant to be driven by a devcontainer config.
On Ryan's machines the config template and the `claude-box` launcher live in the `devcontainer` skill
(`~/.agents/skills/devcontainer/`):

```bash
cd ~/git/some-repo
~/.agents/skills/devcontainer/scripts/claude-box            # start the container, run claude
~/.agents/skills/devcontainer/scripts/claude-box shell      # open a shell instead
~/.agents/skills/devcontainer/scripts/claude-box firewall   # refresh the allowed addresses
~/.agents/skills/devcontainer/scripts/claude-box down       # remove the container
```

A config needs these parts to get the isolation:

```jsonc
{
  "image": "ghcr.io/ryanspletzer/claude-devcontainer:latest",
  "remoteUser": "node",
  "runArgs": ["--cap-add=NET_ADMIN", "--cap-add=NET_RAW"],
  "postStartCommand": "sudo /usr/local/bin/init-firewall.sh",
  "waitFor": "postStartCommand"
}
```

Do not add a feature that grants passwordless `sudo` (`common-utils` does):
the agent could then switch the firewall off.

## Firewall

The script drops everything first, then allows tcp/443 to:

- GitHub's published web, API, and git address ranges.
- Every domain listed in a `*.txt` file under `/etc/claude-firewall`.
  The image ships [`allowed-domains.txt`](image/allowed-domains.txt): Anthropic, npm, PyPI, and GitHub downloads.

To allow more domains for one repo, bind-mount a read-only file into that directory:

```jsonc
"mounts": [
  "source=${localWorkspaceFolder}/.devcontainer/extra-domains.txt,target=/etc/claude-firewall/extra-domains.txt,type=bind,readonly"
]
```

DNS is limited to the container's configured resolvers, and IPv6 is blocked.
A failure part-way leaves the container closed, not open.

## Limits

This narrows what an agent can reach; it does not make untrusted code safe.

- The allowlist is by address.
  npm and PyPI sit behind shared CDNs, so other sites on the same addresses are reachable too.
- Addresses are resolved when the firewall starts.
  If a registry starts failing after hours of uptime, re-run the firewall.
- DNS queries still reach the resolver, which is a slow channel out.
- Claude's own credentials live in the container, and anything in the container can be sent to an allowed host.
- A bind-mounted repo is shared with the host.
  The default config mounts `.git/hooks` and `.git/config` read-only,
  but a changed `Makefile`, test, or script still runs on the host when you run it there.
  Read the diff first.
- Virtual environments and `node_modules` built in the container are Linux builds.
  The host's uv rebuilds `.venv` on its next run; reinstall `node_modules` when switching sides.

## Contributing

This is a personal image.
Bug reports are welcome as issues; pull requests from outside are not accepted.
