IMAGE ?= ghcr.io/ryanspletzer/claude-devcontainer
TAG ?= latest
# Exact versions, each installed from PyPI under the dependency cool-down.
ZIZMOR = uvx --exclude-newer "3 days" zizmor@1.33.1
TYPOS = uvx --exclude-newer "3 days" typos@1.53.0
BETTERLEAKS = uvx --exclude-newer "3 days" --from betterleaks-cli@2.0.3 betterleaks

.PHONY: build smoke lint lint-shell lint-yaml lint-md audit spell secrets check

build:
	docker build --tag $(IMAGE):$(TAG) image

# Runs the firewall (which verifies itself), then checks the tools and that
# the container user has no general sudo.
smoke: build
	docker run --rm --cap-add NET_ADMIN --cap-add NET_RAW --user root $(IMAGE):$(TAG) /usr/local/bin/init-firewall.sh
	docker run --rm $(IMAGE):$(TAG) sh -c 'claude --version && uv --version && bun --version && markdownlint-cli2 --version >/dev/null && grep -q "minimumReleaseAge = 259200" ~/.bunfig.toml && ! sudo -n true 2>/dev/null'

lint-shell:
	shellcheck image/init-firewall.sh

lint-yaml:
	uvx --exclude-newer "3 days" yamllint .

lint-md:
	npx --yes markdownlint-cli2@0.25.0 "**/*.md"

lint: lint-shell lint-yaml lint-md

# Config is .github/zizmor.yml.
audit:
	$(ZIZMOR) .github/

# Config is .typos.toml.
spell:
	$(TYPOS)

# Every commit, not the working tree: a tree scan also reads ignored files.
secrets:
	$(BETTERLEAKS) git . --redact --no-banner

check: lint audit spell secrets smoke
