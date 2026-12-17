# herbstutil — PACKAGE ADAPTER (the router-Makefile pattern): the
# source-based deploy of the herbstutil binary into
# dots/herbstutil/.local/bin/herbstutil.
#
# 2026-12 PROVIDER CONSOLIDATION: herbstutil used to deploy via the
# bun GLOBAL install (~/.bun/bin/herbstutil — a node_modules symlink
# into a registry checkout, unpinned, shadow-prone). The dots package
# is now the SOLE provider: the submodule sources compile to a
# standalone bunli artifact; stow ships it onto PATH. The bun global
# copy is removed (see the adapter's `purge-bun-global` rung — run it
# once; `command -v herbstutil` must resolve to the stow link).
#
# Layout (the on-deploy bootstrap convention):
#   sources : dots/herbstutil/.local/share/herbstutil      (submodule)
#   artifact: dots/herbstutil/.local/bin/herbstutil        — a TRACKED
#             RELATIVE SYMLINK into the build output
#             (../share/herbstutil/dist/herbstutil)

DOTS     ?= $(HOME)/dots
PKG_ROOT ?= $(DOTS)/herbstutil
SUB_DIR  := $(abspath $(PKG_ROOT)/.local/share/herbstutil)
LINK     := $(abspath $(PKG_ROOT)/.local/bin)
ARTIFACT := $(LINK)/herbstutil
SYSBIN   := $(HOME)/.local/bin
ONDEPLOY := $(SYSBIN)/on-deploy

TOOLCHAIN_BINDIR := $(HOME)/.bun/bin
export PATH := $(TOOLCHAIN_BINDIR):$(SYSBIN):$(PATH)

FORCE ?=
DRY   ?=
M     ?=
export FORCE DRY M

.DEFAULT_GOAL := all
.PHONY: all toolchain build deps-dir deps-install compile link \
        purge-bun-global install-source install uninstall status trust

# ── the default: build + link ("make; make install" cadence) ───────────
all: build link purge-bun-global

# ── install/uninstall/status: deferrals (no branching here) ────────────
install:
	@$(ONDEPLOY) managed herbstutil install --method=$(M) --force=$(FORCE) --dry-run=$(DRY)

status:
	@$(ONDEPLOY) managed herbstutil status

uninstall:
	@rm -f "$(ARTIFACT)"

# ── the source route composed through steps ────────────────────────────
install-source: build link purge-bun-global

build: deps-install compile link

deps-dir:
	@mkdir -p "$(SUB_DIR)/node_modules/.tmp"

deps-install: deps-dir
	@env TMPDIR="$(SUB_DIR)/node_modules/.tmp" bun install --cwd "$(SUB_DIR)"

# compile — freshness guard (src/ + package.json + bunli.config.ts;
# bun.lock excluded — bun install touches its mtime). FORCE=1 forces.
compile:
	@if [ "$(FORCE)" = "1" ] || [ ! -x "$(SUB_DIR)/dist/herbstutil" ] || \
	   find "$(SUB_DIR)/src" "$(SUB_DIR)/scripts" "$(SUB_DIR)/package.json" \
	        "$(SUB_DIR)/bunli.config.ts" "$(SUB_DIR)/tsconfig.json" \
	        -newer "$(SUB_DIR)/dist/herbstutil" 2>/dev/null | grep -q .; then \
		cd "$(SUB_DIR)" && bun run build && \
		{ [ -f dist/index ] && mv dist/index dist/herbstutil; }; \
		{ [ -f dist/index.map ] && mv dist/index.map dist/herbstutil.map; }; \
	else \
		echo "herbstutil: up to date (FORCE=1 to rebuild)"; \
	fi

link:
	@mkdir -p "$(LINK)"
	@if [ -L "$(ARTIFACT)" ]; then \
		echo "herbstutil: artifact symlink ok → $$(readlink "$(ARTIFACT)")"; \
	elif [ -f "$(ARTIFACT)" ]; then \
		echo "herbstutil: artifact is a REAL FILE — replacing with symlink"; \
		rm -f "$(ARTIFACT)"; \
		ln -s ../share/herbstutil/dist/herbstutil "$(ARTIFACT)"; \
	else \
		ln -s ../share/herbstutil/dist/herbstutil "$(ARTIFACT)"; \
		echo "herbstutil: artifact symlink created → $$(readlink "$(ARTIFACT)")"; \
	fi

# purge-bun-global — the shadow's off switch: the bun GLOBAL herbstutil
# must go so `command -v herbstutil` resolves to the dots artifact
# (the stow link). Idempotent; skips when the global copy is absent or
# already points at the dots artifact.
purge-bun-global:
	@if [ -e "$(SYSBIN)/herbstutil" ] && [ -L "$(SYSBIN)/herbstutil" ] && \
	   readlink "$(SYSBIN)/herbstutil" | grep -q "dots/herbstutil"; then \
		echo "herbstutil: PATH already resolves to the dots artifact"; \
	elif [ -d "$(HOME)/.bun/install/global/node_modules/herbstutil" ]; then \
		bun remove --global herbstutil 2>/dev/null || bun remove -g herbstutil; \
		echo "herbstutil: bun global copy removed (the dots artifact is the sole provider)"; \
	else \
		echo "herbstutil: no bun global copy present"; \
	fi

# ── trust — the bun global trust grant for herbstutil's postinstall ────
# (bunli generate runs as the postinstall; bun blocks it until trusted)
trust:
	@bun pm trust -g herbstutil >/dev/null 2>&1 \
		&& echo "herbstutil: trusted -g herbstutil" \
		|| echo "herbstutil: -g trust nothing to grant"

# ── toolchain (defer) ──────────────────────────────────────────────────
toolchain:
	@$(ONDEPLOY) toolchain --bun

# ── the package metadata: one config item per recipe (value only!) ─────
metadata: git_repo pkg_name methods_supported repos_pkg repos_pkg_name build_output

git_repo:
	@echo https://github.com/akinevz2/herbstutil

pkg_name:
	@echo herbstutil

methods_supported:
	@echo source

repos_pkg:
	@echo none

repos_pkg_name:
	@echo herbstutil

build_output:
	@echo dist/herbstutil
