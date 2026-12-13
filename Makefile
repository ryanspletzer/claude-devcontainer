IMAGE ?= ghcr.io/ryanspletzer/claude-devcontainer
TAG ?= latest

.PHONY: build smoke lint lint-shell lint-yaml lint-md check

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
	npx --yes markdownlint-cli2@0.24.2 "**/*.md"

lint: lint-shell lint-yaml lint-md

check: lint smoke
