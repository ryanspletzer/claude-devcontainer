# Container session

This session runs inside the `claude-devcontainer` sandbox, not on the host.

- Do not commit, tag, or push.
  The signing key stays on the host;
  leave changes in the working tree for Ryan to review and commit there.
- Outbound network access is limited to an allowlist (Anthropic, GitHub, npm, PyPI) on port 443.
  A blocked request is deliberate: report it and do not work around it.
- `.git/hooks` and `.git/config` are read-only.
- There is no `sudo` beyond the firewall script, so system packages cannot be installed.
  Say what is missing instead.
