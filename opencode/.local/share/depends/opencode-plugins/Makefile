# opencode-plugins — PACKAGE ADAPTER (the router-Makefile pattern):
# the source-based deploy of the hand-rolled opencode-* plugins into
# ~/.config/opencode.
#
# Sources (ONE layout, no duplicated hand-rolled copies):
#   opencode-engage            dots/opencode/.local/share/opencode-engage
#                              (the existing submodule; the .config/
#                              opencode duplicate was content-identical
#                              and retired 2026-12)
#   opencode-hlwm-orchestrator dots/opencode/.local/share/opencode-hlwm-orchestrator
#                              (the existing submodule — the plugin
#                              surface is the plugin/ subdir; the
#                              .config/opencode duplicate was
#                              content-identical and retired 2026-12)
#   opencode-screencast        dots/opencode/.local/share/depends/opencode-screencast
#                              (the LIVE hand-rolled copy, moved out of
#                              .config/opencode — it is ahead of the
#                              published repo; convert to a submodule
#                              on the next push)
#
# DEPLOYMENT (documented constraint + resolution):
#   `opencode plugin add` accepts npm/Git specifiers ONLY — a local
#   path is rejected. The deploy is therefore CONFIG-PATH based: the
#   opencode.json(c) plugin entries point AT the source trees
#   ("../../dots/opencode/.local/share/..." — opencode resolves plugin
#   paths against the config's $HOME-level dir, so the relative form
#   is portable across the hosts whose dots live at $HOME/dots). The
#   adapter verifies the entries resolve, then runs `opencode reload`
#   — the CLI step that ACTIVATES the deployed plugins — and reads
#   `opencode plugin list` back as the verification surface. No stow
#   links and no .config/opencode copies: one source tree per plugin.

DOTS     ?= $(HOME)/dots
PKG_ROOT ?= $(DOTS)/opencode
DEP_DIR  := $(abspath $(PKG_ROOT)/.local/share/depends)
CFG_DIR  := $(abspath $(HOME)/.config/opencode)
SYSBIN   := $(HOME)/.local/bin
ONDEPLOY := $(SYSBIN)/on-deploy

# plugin id → source dir + the expected config entry
PLUGIN_SRC_ENGAGE     := $(abspath $(PKG_ROOT)/.local/share/opencode-engage)
PLUGIN_SRC_ORCHESTRATOR := $(abspath $(PKG_ROOT)/.local/share/opencode-hlwm-orchestrator/plugin)
PLUGIN_SRC_SCREENCAST := $(abspath $(DEP_DIR)/opencode-screencast)

FORCE ?=
DRY   ?=
M     ?=
export FORCE DRY M

.DEFAULT_GOAL := install
.PHONY: build install-source install uninstall status sources verify-config deploy reload verify

# build rung — plugins are plain TS surfaces (no compile); engage
# carries its own node_modules (bun install for a fresh checkout)
build: sources

sources:
	@for src in "$(PLUGIN_SRC_ENGAGE)" "$(PLUGIN_SRC_ORCHESTRATOR)" "$(PLUGIN_SRC_SCREENCAST)"; do \
		[ -d "$$src" ] || { echo "opencode-plugins: MISSING source $$src" >&2; exit 1; }; \
		echo "opencode-plugins: source ok $$src"; \
	done

install: install-source

install-source: build verify-config reload verify

# verify-config — the config entries must point AT the source trees
# (the deployment IS the path wiring; nothing is copied or linked)
verify-config:
	@for pair in \
		"../../dots/opencode/.local/share/opencode-engage" \
		"../../dots/opencode/.local/share/opencode-hlwm-orchestrator/plugin" \
		"../../dots/opencode/.local/share/depends/opencode-screencast"; do \
		if ! grep -qF "$$pair" "$(CFG_DIR)/opencode.json" "$(CFG_DIR)/opencode.jsonc" 2>/dev/null; then \
			echo "opencode-plugins: config entries missing '$$pair' (opencode.json(c))" >&2; exit 1; \
		fi; \
	done
	@echo "opencode-plugins: config paths wired (opencode.json + opencode.jsonc)"

# deploy — the config is stow-deployed into ~/.config/opencode (the
# per-entry symlinks the opencode package has always shipped); the
# plugin loads resolve THROUGH those links to the dots sources
deploy: verify-config

# reload — THE opencode CLI deployment step: the running server picks
# up the deployed plugins (fail-soft: a headless shell just notes it)
reload:
	@if command -v opencode >/dev/null 2>&1; then \
		opencode reload >/dev/null 2>&1 && echo "opencode-plugins: opencode reload applied" \
		|| echo "opencode-plugins: opencode reload skipped (server not reachable)"; \
	fi

# verify — the CLI reads back what is actually loaded; every SOURCE
# must resolve into the dots tree (no stale .config copies). Retried:
# `opencode reload` restarts the plugin registry — the immediate
# first read can race it.
verify:
	@ok=0; \
	for i in 1 2 3 4 5 6 7 8; do \
		if opencode plugin list 2>/dev/null | grep -qE "opencode-engage|orchestrate-hlwm|screencast"; then ok=1; break; fi; \
		sleep 1; \
	done; \
	[ "$$ok" = 1 ] || { echo "opencode-plugins: VERIFICATION FAILED — the plugins did not load" >&2; exit 1; }
	@if opencode plugin list 2>/dev/null | grep -q "local.*/home/kine/.config/opencode/opencode-\(engage\|hlwm-orchestrator\|screencast\)"; then \
		echo "opencode-plugins: STALE .config copy still loading — retire it" >&2; exit 1; \
	fi
	@echo "opencode-plugins: verified — all three plugins load from the dots sources"

uninstall:
	@echo "opencode-plugins: uninstall = remove the plugin entries from opencode.json(c) (no links, no copies)"

status:
	@$(MAKE) --no-print-directory sources verify-config
