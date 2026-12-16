# rustup — TOOLCHAIN METAPACKAGE: the rust toolchain (rustup + cargo +
# rustc) is a build prerequisite for rust-based adapters. No submodule,
# no dots-owned artifact: rustup installs through the system package
# manager (apt install rustup). This adapter declares the toolchain as
# a package so `make depends` can assure it alongside every other
# dependency.
#
# Post-install: `rustup default stable` to get rustc + cargo.

SYSBIN   := $(HOME)/.local/bin
DEPLOY   := $(SYSBIN)/install/ubuntu.deploy

FORCE ?=
export FORCE

.DEFAULT_GOAL := build
.PHONY: build install install-source uninstall status toolchain trust

build:
	@if command -v rustup >/dev/null 2>&1; then \
		echo "rustup: present ($$(rustup --version 2>/dev/null | head -1))"; \
		if ! command -v cargo >/dev/null 2>&1; then \
			echo "rustup: cargo missing — running rustup default stable"; \
			rustup default stable || { echo "rustup: default stable FAILED" >&2; exit 1; }; \
		fi; \
	else \
		echo "rustup: MISSING — installing via system package manager"; \
		if [ -x "$(DEPLOY)" ]; then \
			cmd="$$("$(DEPLOY)" install rustup 2>/dev/null)" \
				|| { echo "rustup: package resolution FAILED" >&2; exit 2; }; \
			sh -c "$$cmd" || { echo "rustup: install FAILED ($$cmd)" >&2; exit 2; }; \
		else \
			echo "rustup: no deploy script — install rustup manually" >&2; \
			exit 2; \
		fi; \
		echo "rustup: running rustup default stable"; \
		rustup default stable || { echo "rustup: default stable FAILED" >&2; exit 1; }; \
		echo "rustup: installed ($$(rustup --version 2>/dev/null | head -1))"; \
	fi

install install-source: build

uninstall:
	@echo "rustup: system uninstall is manual (apt remove rustup)"

status:
	@if command -v rustup >/dev/null 2>&1 && command -v cargo >/dev/null 2>&1; then \
		echo "rustup: installed ($$(rustup --version 2>/dev/null | head -1))"; \
	else \
		echo "rustup: MISSING" >&2; exit 1; \
	fi

toolchain:
	@echo "rustup: this IS the toolchain"

trust:
	@echo "rustup: no trust needed"
