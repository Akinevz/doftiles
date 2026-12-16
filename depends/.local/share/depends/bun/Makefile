# bun — TOOLCHAIN METAPACKAGE: the bun runtime is a build prerequisite
# for every bun-based submodule adapter (herbctl, polyframes, etc.).
# No submodule, no dots-owned artifact: bun installs globally via npm
# (the npm bootstrap route) or the system package manager. This adapter
# declares the toolchain as a package so `make depends` can assure it
# alongside every other dependency.
#
# Install order: npm -> `npm install --global bun`. When npm is absent
# the platform deploy script installs it first (ubuntu.deploy install
# npm -> sudo apt install npm). The on-deploy toolchain --bun command
# is NOT used here: this adapter runs BEFORE on-deploy exists (the
# bootstrap builder's bun-ensure follows the same route).

SYSBIN   := $(HOME)/.local/bin
DEPLOY   := $(SYSBIN)/install/ubuntu.deploy

FORCE ?=
export FORCE

.DEFAULT_GOAL := build
.PHONY: build install install-source uninstall status toolchain trust

build:
	@if command -v bun >/dev/null 2>&1; then \
		echo "bun: present ($$(bun --version 2>/dev/null))"; \
	else \
		echo "bun: MISSING — installing via npm"; \
		if ! command -v npm >/dev/null 2>&1; then \
			if [ -x "$(DEPLOY)" ]; then \
				echo "bun: npm missing — platform install"; \
				cmd="$$("$(DEPLOY)" install npm 2>/dev/null)" \
					|| { echo "bun: npm install resolution FAILED" >&2; exit 2; }; \
				sh -c "$$cmd" || { echo "bun: npm install FAILED ($$cmd)" >&2; exit 2; }; \
			else \
				echo "bun: npm missing and no deploy script — install nodejs/npm, then: npm i -g bun" >&2; \
				exit 2; \
			fi; \
		fi; \
		npm install --global bun || { echo "bun: npm install --global bun FAILED" >&2; exit 1; }; \
		echo "bun: installed ($$(bun --version 2>/dev/null))"; \
	fi

install install-source: build

uninstall:
	@echo "bun: global uninstall is manual (npm uninstall -g bun)"

status:
	@if command -v bun >/dev/null 2>&1; then \
		echo "bun: installed ($$(bun --version 2>/dev/null))"; \
	else \
		echo "bun: MISSING" >&2; exit 1; \
	fi

toolchain:
	@echo "bun: this IS the toolchain"

trust:
	@bun pm trust -g bun >/dev/null 2>&1 \
		&& echo "bun: trusted -g bun" \
		|| echo "bun: -g trust nothing to grant"
