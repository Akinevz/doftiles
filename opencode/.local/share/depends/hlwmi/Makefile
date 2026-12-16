# hlwmi — PACKAGE ADAPTER (the router-Makefile pattern): the source-
# based deploy of the hlwm binary into dots/opencode/.local/bin/hlwm.
#
# Layout (the on-deploy bootstrap convention):
#   sources : dots/opencode/.local/share/hlwmi            (submodule)
#   artifact: dots/opencode/.local/bin/hlwm               — a TRACKED
#             RELATIVE SYMLINK into the build output
#             (../share/hlwmi/dist/hlwm) — committed repo content,
#             created once, NEVER by a recipe: the build writes only
#             the checkout's dist/; the deployment to $HOME is
#             stow-managed exclusively.
#   bash completion: dots/opencode/.local/share/bash-completion/
#             completions/hlwm — adapter-owned generated output.
#
# on-deploy consumes the `metadata` contract below (one bare-value
# recipe per item, chained) and runs ALL routing/branching itself.
# The make verbs stay the interface (the depends walk calls them).
#
# The build: bun install → the compile-time completion WITNESS check
# (FAILS if a witnessed utility changed or is missing) → bunli build
# (freshness-guarded; FORCE=1 forces).

DOTS     ?= $(HOME)/dots
PKG_ROOT ?= $(DOTS)/opencode
SUB_DIR  := $(abspath $(PKG_ROOT)/.local/share/hlwmi)
LINK     := $(abspath $(PKG_ROOT)/.local/bin)
ARTIFACT := $(LINK)/hlwm
COMPLETION := $(abspath $(PKG_ROOT)/.local/share/bash-completion/completions/hlwm)
SYSBIN   := $(HOME)/.local/bin
ONDEPLOY := $(SYSBIN)/on-deploy

TOOLCHAIN_BINDIR := $(HOME)/.bun/bin
export PATH := $(TOOLCHAIN_BINDIR):$(SYSBIN):$(PATH)

FORCE ?=
DRY   ?=
M     ?=
export FORCE DRY M

.DEFAULT_GOAL := all
.PHONY: all toolchain build deps-dir deps-install witness compile link \
        completion shims check-shims install-source install uninstall status

# ── the default: build + link ("make; make install" cadence) ───────────
all: build link shims

# ── install/uninstall/status: deferrals (no branching here) ────────────
install:
	@$(ONDEPLOY) managed hlwmi install --method=$(M) --force=$(FORCE) --dry-run=$(DRY)

status:
	@$(ONDEPLOY) managed hlwmi status

uninstall:
	@rm -f "$(ARTIFACT)" "$(COMPLETION)"

# ── the source route composed through steps ────────────────────────────
install-source: build link completion

build: deps-install witness compile link

deps-dir:
	@mkdir -p "$(SUB_DIR)/node_modules/.tmp"

deps-install: deps-dir
	@env TMPDIR="$(SUB_DIR)/node_modules/.tmp" bun install --cwd "$(SUB_DIR)"

# witness — the compile-time completion enrollment check (build FAILS
# if a witnessed utility changed or is missing; `make completions` in
# the checkout re-enrolls: bun scripts/witness.ts write)
witness:
	@cd "$(SUB_DIR)" && bun scripts/witness.ts check

# compile — freshness guard (src/ + package.json + bunli.config.ts;
# bun.lock excluded — bun install touches its mtime). FORCE=1 forces.
# THE SYNC RULE (learned the hard way): the compile ALWAYS pulls the
# submodule's master first — a stale checkout silently built stale
# binaries (the authedCall/class-scan failures were all this).
compile:
	@git -C "$(SUB_DIR)" pull --ff-only origin master 2>/dev/null | tail -1 || true
	@if [ "$(FORCE)" = "1" ] || [ ! -x "$(SUB_DIR)/dist/hlwm" ] || \
	   find "$(SUB_DIR)/src" "$(SUB_DIR)/scripts" "$(SUB_DIR)/tests" \
	        "$(SUB_DIR)/package.json" "$(SUB_DIR)/bunli.config.ts" \
	        "$(SUB_DIR)/tsconfig.json" \
	        -newer "$(SUB_DIR)/dist/hlwm" 2>/dev/null | grep -q .; then \
		cd "$(SUB_DIR)" && bun run build; \
	else \
		echo "hlwmi: up to date (FORCE=1 to rebuild)"; \
	fi

# link — defer to on-deploy (the artifact symlink is committed content;
# the link step only verifies it resolves once dist/ exists)
link:
	@if [ -L "$(ARTIFACT)" ]; then \
		echo "hlwmi: artifact symlink ok → $$(readlink "$(ARTIFACT)")"; \
	else \
		echo "hlwmi: MISSING artifact symlink $(ARTIFACT) — restore the committed link" >&2; exit 1; \
	fi

# shims — the agentic-session-aware .local/bin shims (docs/SHIMS.md):
# emitted from the checkout's generator into the package's shims dir
# (stow ships them onto PATH ahead of the real binaries). DEPLOYED
# NAMES: herbstclient + herbstutil ONLY — the herbctl shim waits for
# the herbctl .real rename (the stowed herbctl binary owns that name;
# resolveUtility refuses to resolve INTO a shim, so a premature
# herbctl shim would break the hlwm herbctl wrap rather than loop it).
# The check FAILS when a deployed shim differs from the generator.
shims: compile
	@cd "$(SUB_DIR)" && bun src/scripts/shim.ts write "$(PKG_ROOT)/.local/share/hlwmi/shims"
	@rm -f "$(PKG_ROOT)/.local/share/hlwmi/shims/herbctl"
	@cd "$(SUB_DIR)" && bun src/scripts/shim.ts check "$(PKG_ROOT)/.local/share/hlwmi/shims" || true
	@cd "$(SUB_DIR)" && bun -e 'import {SHIM_NAMES} from "./src/scripts/shim.ts"; const {readdirSync}=await import("node:fs"); const got=readdirSync("$(PKG_ROOT)/.local/share/hlwmi/shims").filter(n=>!n.startsWith("hlwm-shim")); const want=SHIM_NAMES.filter(n=>n!=="herbctl"); const missing=want.filter(n=>!got.includes(n)); const extra=got.filter(n=>!want.includes(n)); if(missing.length||extra.length){console.error("hlwmi: shim names wrong — missing: "+missing.join(",")+"; unexpected: "+extra.join(",")+" (herbctl waits for the .real rename)"); process.exit(1);} console.log("hlwmi: shim names ok ("+got.join(", ")+")");'
	@# the ~/.local/bin name links: the package ships them (committed
	@# relative links into the shims dir) so stow puts the shims on
	@# PATH ahead of the real binaries — WITHOUT touching the herbctl
	@# name (that belongs to the herbctl package until the .real rename)
	@for name in herbstclient herbstutil; do \
		link="$(PKG_ROOT)/.local/bin/$$name"; \
		[ -L "$$link" ] || { ln -s ../share/hlwmi/shims/hlwm-shim "$$link"; echo "hlwmi: shim link created $$link"; }; \
	done
	@ls -la $(PKG_ROOT)/.local/bin/ | grep -E "herbstclient|herbstutil|hlwm"

check-shims:
	@cd "$(SUB_DIR)" && bun src/scripts/shim.ts check "$(PKG_ROOT)/.local/share/hlwmi/shims"

# completion — the bash completion wiring (delegates to 'hlwm complete')
completion:
	@mkdir -p "$(dir $(COMPLETION))"
	@printf '%s\n' \
	  '# hlwm bash completion — delegates to the enrolled surface (hlwm complete).' \
	  '_hlwm_completions() {' \
	  '    local cur candidates' \
	  '    cur="$$2"' \
	  '    candidates="$$(hlwm complete "$$cur" 2>/dev/null | tr "\n" " ")"' \
	  '    COMPREPLY=( $$(compgen -W "$$candidates" -- "$$cur") )' \
	  '}' \
	  'complete -F _hlwm_completions hlwm' > $(COMPLETION)
	@echo "hlwmi: bash completion wired → $(COMPLETION)"

# ── toolchain (defer) ──────────────────────────────────────────────────
toolchain:
	@$(ONDEPLOY) toolchain --bun

# ── the package metadata: one config item per recipe (value only!), ────
# ── chained; the ORDER is the contract (see lib/adapters.ts) ──────────
metadata: git_repo pkg_name methods_supported repos_pkg repos_pkg_name build_output

# NOTE: the submodule url is the LOCAL checkout until the repo is
# published — update .gitmodules to the github url on publish
# (github.com/akinevz2/opencode-hlwmi).
git_repo:
	@echo https://github.com/akinevz2/opencode-hlwmi

pkg_name:
	@echo hlwmi

methods_supported:
	@echo source

repos_pkg:
	@echo none

repos_pkg_name:
	@echo hlwm

build_output:
	@echo dist/hlwm
