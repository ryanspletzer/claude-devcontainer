# claude-devcontainer

The base container image for running Claude Code in isolation; see `README.md`.
Everything that goes into the image is under `image/`.
The config template and the `claude-box` launcher that use it live in the `devcontainer` skill
(`~/.agents/skills/devcontainer/`, in the home-folder repo), not here.

## Commands

| Job | Command |
| --- | ------- |
| Build | `make build` |
| Lint (shell, YAML, Markdown) | `make lint` |
| Test | `make smoke` |
| Workflow audit (zizmor) | `make audit` |
| Spelling (typos) | `make spell` |
| Secret scan of the git history (betterleaks) | `make secrets` |
| Everything | `make check` |

There is no formatter or type-check step.
`make smoke` needs a running Docker daemon.

## Releases

A signed, annotated `vMAJOR.MINOR.PATCH` tag on `main` triggers `release.yml`,
which builds, smoke-tests, and publishes the image to GHCR for amd64 and arm64.
Update `CHANGELOG.md` in the pull request that precedes the tag.
Never push an image from a laptop.

## Rules for changes

- The firewall must fail closed.
  Lock down before fetching anything, and never leave a window where the container user has open egress.
- The container user gets no `sudo` beyond `init-firewall.sh`.
  Anything that script reads must be writable by root only,
  because the user can re-run it.
- No credentials, keys, or tokens in the image.
- Anything installed at build time honours the three-day dependency cool-down.
- After changing `init-firewall.sh` or the Dockerfile, run `make smoke`.
