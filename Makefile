# dots — delegation-only Makefile.
#
# Every target here is a SHORT sequence of on-deploy commands (the
# exception builds the on-deploy binary itself — it cannot exist before
# it runs: the depends PACKAGE hosts the bootstrap deployable
# (dots/depends/.local/share/depends/on-deploy/Makefile; the adapter's
# bun-ensure goes through npm and the source route runs entirely
# locally). All procedural deployment logic lives in the on-deploy
# binary (built from depends/.local/share/on-deploy, installed to
# ~/.local/bin/on-deploy); installing the SUBMODULES is a package
# concern: each stow package owns its recipes in
# dots/<pkg>/.local/share/depends/<pkg>/Makefile, driven by
# `on-deploy depends --build|--install` (the `depends` target).
#
# The verbs (on-deploy --help):
#   check search install pkg configure packages
#   stow unstow enable disable archive unarchive preserve services
#   toolchain depends
#
# submodule map 2026-11 (GITMODULES.git + system.depends are in step):
#   dots/on-deploy/.local/share/on-deploy | dots/herbctl/.local/share/herbctl
#   dots/herbstutil/.local/share/herbstutil | dots/polyframes/.local/share/polyframes
#   (bat's bat-src submodule was pruned 2026-11: bat deploys via the
#   system package manager — pkg route, no sources)
#
# Exit codes: 2 env/precondition, 1 operational failure, 0 ok/no-op.

SHELL  := /bin/bash
MAKE   := make
SELF   := $(MAKE) --no-print-directory

ONDEPLOY_BIN    := $(HOME)/.local/bin/on-deploy
# the toolchains may live OUTSIDE the invoking shell's PATH (a
# non-login make run carries no ~/.profile): the checks + builds in
# this Makefile and the on-deploy verbs it drives resolve bun/rustup
# through the standard user toolchain dirs FIRST
export PATH := $(HOME)/.bun/bin:$(HOME)/.cargo/bin:$(PATH)
# the stow-deployed user bins belong on PATH for the checks: `missing()`
# in on-deploy resolves on PATH only — ~/.local/bin must come first, or
# every stow-deployed artifact (polyframes... the WM helper scripts)
# reports MISSING and the platform resolver dead-ends (a SOURCE package
# never resolves through <target>.deploy)
export PATH := $(HOME)/.local/bin:$(PATH)
ONDEPLOY_SUBMOD := $(CURDIR)/depends/.local/share/on-deploy# manifests (read by on-deploy, not by this Makefile)
WM_PACKAGES_FILE := stow.depends
WM_PACKAGES      := $(shell grep -vi '^#' $(WM_PACKAGES_FILE))

# deployment knobs: FORCE=1 -> on-deploy runs without confirmations (--force -f) and
# recovers from stow conflicts (repo unstow, then retry)
F := $(if $(filter 1,$(FORCE)),-f,)

# TIMEOUT=<seconds> — the agentic-run knob: caps EACH on-deploy
# sub-invocation (never the overall recipe) so a stalled/never-
# terminating deploy step (a hung package walk, a wedged configure)
# fails loudly instead of eating the session. The describe model call
# (make describe + the ff-to-development sweep messages) rides the
# same cap. Unset/empty = no cap. Usage: make install YES=1 TIMEOUT=300
TIMEOUT ?=
TIMEOUT_CMD := $(if $(TIMEOUT),timeout $(TIMEOUT),)

# SYNC=0 — build from the checkouts AS THEY ARE: the depends / on-deploy
# submodule dances (sync + update --remote + reattach) are SKIPPED, so
# a checkout carrying rebased local work is neither moved nor reset.
# ff-to-development ends with SYNC=0 builds; the default (SYNC=1) is
# the plain depends/on-deploy behaviour.
SYNC ?= 1

# WHEN CONFIGURE RUNS (the install target): only on a CLEAN-INSTALL (no
# recorded doftiles.conf yet), when a required manifest/recorded-conf
# file is modified or conflicting (post-rebase UU/DD noise included),
# or when a rebase is still mid-flight. Otherwise the recorded
# configuration suffices and configure is SKIPPED (the wizard would
# otherwise re-open on every install).
RECONFIGURE_REASON := $(shell cd "$(CURDIR)" && \
	if [ ! -f "$$HOME/.config/doftiles.conf" ]; then \
		echo clean-install; \
	elif [ -n "$$(git status --porcelain -- stow.depends wm.depends system.depends services.depends depends/.config/doftiles.conf)" ]; then \
		echo required-files-modified-or-conflicting; \
	elif [ -d .git/rebase-merge ] || [ -d .git/rebase-apply ]; then \
		echo rebase-in-progress; \
	fi)

# the per-package depends Makefile of a stow package (make -f; the
# 2026-11 scheme) — run from the package directory
DEPS_MAKEFILE = -C $(CURDIR)/$(1) --no-print-directory -f \
	.local/share/depends/$(1)/Makefile

# No target given: show the help instead of running the first target
# (`depends` syncs submodules — a surprising result for a bare `make`).
.DEFAULT_GOAL := help

.PHONY: depends bootstrap trust toolchain submodules bun rustup force-upgrade configure livereload \
	depends-% sources-% \
	on-deploy \
	install all stow wm bashrc \
	restow unstow clean status services-check services-start \
	services-stop services-headless services-headless-drop \
	restart update ff-to-development describe help add-packages

# ── depends ────────────────────────────────────────────────────────────
# PHASE 1 of the bootstrap: submodules at their tracked-branch tips
# (branch = main/master in .gitmodules), then the
# bootstrap deployable (the Makefile: bun-ensure through npm when
# even bun is missing + build + link:: the router swaps + stows the
# depends package). ONLY on-deploy — nothing else: it cannot start the
# platform toolchains yet.
# depends — named after the *.depends manifests it services: restore
# any pull-pending personal manifests (pop + re-skip — the stash half
# runs inline in the pull targets, update / force-upgrade), then the
# submodule sync + update to each tracked-branch tip + the on-deploy
# bootstrap build.
depends:
	# MANIFEST-SCOPED: system.depends is the source of truth — only the
	# configured submodule paths are synced/updated; a package dropped
	# from the manifests is not chased here (its checkout stays local
	# and untouched). ALWAYS LATEST, ONE LEVEL ONLY: --remote pulls
	# each submodule's branch tip; the bare (non-recursive) update
	# stops at the first level — nested submodules are skipped (they
	# take a very long time to update every time).
	@if [ "$(SYNC)" = "0" ]; then \
		echo "depends: SYNC=0 — the submodule update is SKIPPED (building from the local checkouts)"; \
	elif [ -n "$(SUB_DIRTY)" ]; then \
		echo "depends: UNCOMMITTED changes — the submodule update is SKIPPED (the local checkouts are the testable state)"; \
	elif [ -n "$(DEPS_SUBMODULES)" ]; then \
		git submodule sync -- $(DEPS_SUBMODULES); \
		git submodule update --init --remote -- $(DEPS_SUBMODULES); \
	else \
		echo "depends: no submodules configured (system.depends is empty)"; \
	fi
	# REATTACH TO the tracked branch: --remote leaves detached HEADs (the
	# checkout is at the branch tip, but the submodule HEAD is not a branch) —
	# attach each MANIFEST-SCOPED submodule's HEAD to its tracked branch
	# (the tracked branch of this repo's own submodules; the upstream's
	# branch is the default branch of the remote — resolved via the
	# remote HEAD) so the next commit/push inside the checkout lands on
	# the branch, not a detached HEAD. Only the FIRST-level submodules are
	# touched (the deep nested ones stay detached — upstream's asset
	# submodules). NOTE the $$ escapes: unescaped $(...) was eaten by
	# make and every checkout silently fell back to main.
	git submodule foreach --quiet 'case " $(DEPS_SUBMODULES) " in *" $$sm_path "*) b=$$(git config -f .gitmodules --get submodule."$$displaypath".branch 2>/dev/null); [ -n "$$b" ] || b=main; git checkout -q -B "$$b" 2>/dev/null; true;; esac'
	@$(SELF) on-deploy

# sudo — the pre-flight grant: the root-check lives here (recipes that
# need root depend on this target). As root we just proceed; otherwise
# the grant is collected UPFRONT (a clean TTY, before anything else
# runs — the mid-flight sudo prompt inside the TUI flows broke the
# terminal echo). With the grant missing (non-tty or declined) the
# make ERRORS OUT and asks for the sudo rerun.
sudo:
	@if [ "$$(id -u)" = 0 ]; then \
		echo "sudo: running as root already"; \
	elif sudo -n true 2>/dev/null; then \
		echo "sudo: cached grant present"; \
	elif [ -t 0 ]; then \
		echo "sudo: collecting root grant; no mid-run prompts"; \
		sudo -v || { echo "sudo: declined — rerun with: sudo make bootstrap" >&2; exit 2; }; \
	else \
		echo "sudo: this recipe needs root — rerun with: sudo make bootstrap" >&2; \
		exit 2; \
	fi

# bootstrap — PHASE 2: the toolchain recipes (bun + rustup; each
# queries through on-deploy and installs via the system package
# manager only when absent), then the bun postinstall trust steps, and
# the configured system.depends walk (sync + build + install per
# package Makefile). Explicit chain: make depends bootstrap install
bootstrap: depends bun rustup
	@$(SELF) trust
	$(TIMEOUT_CMD) $(ONDEPLOY_BIN) depends --install $(F)

# bun / rustup — the toolchain recipes (DISPENSABLE in-name file-style
# targets: deliberately NOT in .PHONY, though no file `bun`/`rustup`
# exists at the repo root — they re-run every make, and the --check
# query makes an installed toolchain a cheap no-op). The install goes
# through the system package manager (on-deploy's `<target>.deploy`
# walk), which needs root: the sudo prerequisite collects the grant
# UPFRONT (a clean TTY before anything runs) and ERRORS OUT (never
# hangs) when it cannot be obtained — sudo-via-make fails on purpose.
bun:
	@if $(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --bun --check; then \
		echo "bun: present (skip)"; \
	else \
		$(SELF) sudo || exit 1; \
		$(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --bun --yes $(F); \
	fi

rustup:
	@if $(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --rustup --check; then \
		echo "rustup: present (skip)"; \
	else \
		$(SELF) sudo || exit 1; \
		$(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --rustup --yes $(F); \
	fi

# trust — the bun postinstall policy steps for every checked-out bun
# submodule: per-checkout local trust + the global untrusted set. The
# logic lives in the herbstutil adapter (it owns the artifact).
trust:
	@$(MAKE) $(call DEPS_MAKEFILE,herbstutil) trust-local trust-global

# toolchain — the language toolchains alone (the migrated flow: run
# after make depends): composed of the per-toolchain verbs, BOTH
# checked (each verb: the --check query first, the system install only
# when absent — the FORCE knob feeds --yes/-f).
toolchain: depends
	$(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --bun --check || $(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --bun --yes $(F)
	$(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --rustup --check || $(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --rustup --yes $(F)

# configure — the reconfiguration gate for force-upgrade (before stow):
# on an upgrade the deployment knobs may have changed — offer the TUI
# reconfiguration menu to the human on an INTERACTIVE terminal. A
# non-interactive shell may only proceed with FORCE=1 (the recorded
# config is applied as-is — what the remote/CI upgrades want); anything
# else errors out instead of hanging on the TUI.
configure:
	@if [ -t 0 ] || [ -n "$(F)" ]; then \
		$(TIMEOUT_CMD) $(ONDEPLOY_BIN) configure $(F); \
	else \
		echo "configure: non-tty, no FORCE=1" >&2; \
		echo "  rerun: FORCE=1 make configure" >&2; \
		exit 2; \
	fi

# help — the recipe listing
help:
	@echo "recipes:"
	@echo "  depends    manifest-scoped submodule sync + on-deploy deploy"
	@echo "  bootstrap  depends + bun + rustup (+ the trust steps)"
	@echo "  bun        ensure the bun toolchain: --check query first, sudo-gated"
	@echo "      install when absent"
	@echo "  rustup     ensure the rustup toolchain: --check query first, sudo-gated"
	@echo "      install when absent"
	@echo "  trust      the bun postinstall policy steps (herbstutil package)"
	@echo "  toolchain  depends + both toolchain recipes (each --check first)"
	@echo "  configure  the reconfiguration gate: TUI menu on a tty, else"
	@echo "      FORCE=1 or error"
	@echo "  on-deploy  rebuild the binary from its checkout + stow the package"
	@echo "  submodules  submodule update --init --recursive --remote"
	@echo "  install    configure + the wm.depends binary walk + preserve +"
	@echo "      packages install (wm.depends)"
	@echo "  live re-install recipe: make sudo update install YES=1 (the"
	@echo "      root grant collected UPFRONT, then pull + full deploy;"
	@echo "      follow with 'make livereload' to reload hlwm in place)"
	@echo "  all        stow the wm.depends stack"
	@echo "  stow       stow the wm.depends stack (the submodule build first)"
	@echo "  wm         stow the wm.depends stack"
	@echo "  restow     stow the wm.depends stack (the same recipe, restowed)"
	@echo "  bashrc     idempotent append: ~/.bashrc sources ~/.bashrcx"
	@echo "  build      compile the binary-deployed submodules from source"
	@echo "  stow-<pkg>  ONE package: on-deploy stow --only (FORCE=1:"
	@echo "      the adapter build first — stow alone only relinks)"
	@echo "  unstow-<pkg>  ONE package: on-deploy unstow --only"
	@echo "  depends-<pkg>  ONE submodule: toolchain check + scoped walk"
	@echo "  sources-<pkg>  open a focused terminal in the package's sources:"
	@echo "      <pkg>/.local/share/<pkg> (errors when absent/unreadable)"
	@echo "  unstow     drop the wm.depends stack's links"
	@echo "  clean      drop the wm.depends stack's links"
	@echo "  update     sync-and-deploy: fetch + fast-forward to the"
	@echo "      origin tip, every submodule to the latest published commit"
	@echo "      of its branch, build+install — never commits (the build+stow"
	@echo "      run only in the anchor checkout, doftiles.conf DOTS)"
	@echo "  ff-to-development  developer flow: commit the local changes"
	@echo "      (dots + submodules), rebase onto origin/main + each"
	@echo "      submodule's tip — never pushes; the moved submodule"
	@echo "      references ride inside the described sweep commit;"
	@echo "      the user branch tracks origin/main (DEPLOY=0: no build)"
	@echo "  describe   propose a commit message for the STAGED changes"
	@echo "      (opencode run; read-only — commit and push yourself;"
	@echo "      MODEL=<provider/model>, DESCRIBE_BYTES=<n>)"
	@echo "  commit     on-deploy contribute: report + sync + publish"
	@echo "      dots + submodules (branching only on conflicts)"
	@echo "  force-upgrade  pull + healing clean + the depends rebuild"
	@echo "      + stow"
	@echo "  livereload  restow unit pkgs, daemon-reload, per-unit reload"
	@echo "  status     on-deploy check + services status + the credentials"
	@echo "      reminder"
	@echo "  services-check  on-deploy services check"
	@echo "  services-start  on-deploy services start"
	@echo "  services-stop  on-deploy services stop"
	@echo "  services-headless  enable+start the nested-X stack (xvfb +"
	@echo "      x11vnc, on demand — conflicts with the display provider)"
	@echo "  services-headless-drop  stop it + remove the boot symlinks"
	@echo "  restart    deploy + enable/start the service chain, then restart it"
	@echo "  add-packages  the wm.depends binary walk: verify + install the"
	@echo "      missing (YES=1 headless; sudo grant on a tty)"
	@echo "  rigor  maintenance guard: sweep checks, package versioning,"
	@echo "      stow-fold drift, automation-commit advisories"
	@echo "      (binary: depends/.local/bin/rigor, PATH-deployed)"
	@echo "knobs:"
	@echo "  FORCE=1    the non-interactive + fail-safe knob (retry after unstow)"
	@echo "  YES=1      bypass confirmations (headless)"
	@echo "  TIMEOUT=<s>  cap EACH on-deploy sub-invocation (agentic deploys)"

# rigor — the maintenance guard: scripts/rigor is NOT used; the guard
# lives in depends/.local/bin/rigor (PATH-deployed through the depends
# stow package — maintenance scripts are deployed first, then used).
# Sweep (C1), package-versioning (R19), stow-fold drift (R18) FAILs
# plus advisory WARNs on generic automation commits (C3/C4). Exits
# non-zero on FAIL. Depends on the depends package being stowed.
rigor:
	@$(if $(wildcard depends/.local/bin/rigor),,echo "rigor: depends/.local/bin/rigor missing — run 'make stow-depends' first" >&2; exit 1)
	@sh depends/.local/bin/rigor

# add-packages — the wm.depends requirement walk: verify every binary,
# install the MISSING ones through the <target>.deploy protocol (the
# package resolution is the deploy script's; sudo prompts on a tty).
# Headless: YES=1 installs without confirmations (still needs the sudo
# grant); without it the walk fails fast listing the missing binaries.
add-packages:
	@$(TIMEOUT_CMD) $(ONDEPLOY_BIN) install $(if $(YES),--yes)

# ── on-deploy itself ──────────────────────────────────────────────────
# on-deploy — rebuilds dots/on-deploy/.local/bin/on-deploy from the
# submodule checkout WHEN THE CHECKOUT IS FRESHER than the artifact
# (a pull updates the source mtimes, so pulled changes always land a
# fresh binary; FORCE=1 forces). The depends package hosts the
# bootstrap build; the adapter build + stow ride on every invocation.
on-deploy:
	@# the checkout update is BOOTSTRAP-OWNED: on-deploy is deliberately
	@# OUTSIDE the configured system.depends scope (the manifest-scoped
	@# submodule flows never chase it), so the bootstrap syncs+updates
	@# JUST its own checkout here — at the tracked branch tip, like
	@# every other submodule, then attaches the branch (see depends).
	@# DIRTY guard: with uncommitted changes or unpushed commits in the
	@# checkout the dance is SKIPPED (update --remote would drag the
	@# checkout backward onto its origin tip) — the local checkout is
	@# what gets built and deployed, testable without committing.
	@if [ "$(SYNC)" = "0" ]; then \
		echo "on-deploy: SYNC=0 — the checkout dance is SKIPPED (building from the local checkout)"; \
	elif [ -n "$(SUB_DIRTY)" ]; then \
		echo "on-deploy: UNCOMMITTED changes — the checkout dance is SKIPPED (building from the local checkout)"; \
	else \
		git submodule sync -- on-deploy/.local/share/on-deploy && \
			git submodule update --init --remote -- on-deploy/.local/share/on-deploy && \
			b=$$(git config -f .gitmodules --get submodule.on-deploy/.local/share/on-deploy.branch 2>/dev/null); \
			[ -n "$$b" ] || b=main; \
			git -C on-deploy/.local/share/on-deploy checkout -q -B "$$b" 2>/dev/null || true; \
	fi
	@$(MAKE) -C depends --no-print-directory -f .local/share/depends/on-deploy/Makefile install FORCE=$(FORCE)
	@# the omitted recipe was stow-on-deploy: on a fresh clone (the
	@# force-upgrade flow) nothing is stowed yet — the fresh binary sits
	@# at dots/on-deploy/.local/bin/on-deploy with NO ~/.local/bin link;
	@# stow the package FIRST so the link pre-exists the binary's first
	@# routing use (ONDEPLOY_RUN in the pattern verbs also falls back to
	@# the package artifact for the same reason)
	@$(SELF) stow-on-deploy
	@$(SELF) stow-depends

# submodules — every submodule to the latest published commit of its
# branch (the same move `make update` runs; no checkout, no build).
submodules:
	git submodule update --init --remote

# ── stowing ───────────────────────────────────────────────────────────
# install — configure FIRST (same apply; prompts for the git identity
# when ~/.my-credentials is absent), then the wm.depends BINARY WALK
# (on-deploy install — the system packages for every required binary,
# the same walk `make add-packages` runs; failure is loud but does not
# abort the deploy — status re-reports what is still missing), then
# resolve conflicts per package (preserve), then run each package's
# OLD-pattern dependency Makefile —
# ONLY the packages manifested in wm.depends. The SUBMODULES are
# deployed by the bootstrap chain (make depends bootstrap) — target order:
#   make depends bootstrap install
install: on-deploy
	@set -e; \
	reason='$(RECONFIGURE_REASON)'; \
	if [ -n "$$reason" ]; then \
		echo "install: configure ($$reason)"; \
		if [ -n "$(YES)" ]; then \
			ONDEPLOY_INSTALL_CHAIN=1 $(TIMEOUT_CMD) $(ONDEPLOY_BIN) configure </dev/null; \
		else \
			ONDEPLOY_INSTALL_CHAIN=1 $(TIMEOUT_CMD) $(ONDEPLOY_BIN) configure; \
		fi; \
	else \
		echo "install: configure skipped (config recorded; manifests clean — 'on-deploy configure' to edit)"; \
	fi; \
	rc=$$?; \
	if [ $$rc -eq 130 ]; then exit 130; elif [ $$rc -ne 0 ]; then echo "install: configure FAILED — continuing (recorded config kept)"; fi; \
	if $(TIMEOUT_CMD) $(ONDEPLOY_BIN) install $(if $(YES),--yes); then \
		echo "install: requirement walk ok"; \
	else \
		echo "install: requirement walk FAILED — wm.depends binaries remain missing" >&2; \
		echo "  (headless: no tty for the sudo grant — re-run 'make add-packages' on a tty, or install YES=1 with credentials granted)" >&2; \
	fi; \
	$(TIMEOUT_CMD) $(ONDEPLOY_BIN) preserve --only "$(WM_PACKAGES)"; \
	$(TIMEOUT_CMD) $(ONDEPLOY_BIN) packages install $(WM_PACKAGES); \
	$(SELF) bashrc; \
	$(SELF) status

# all / stow / wm — restow the wm.depends stack (stow -R per package)
# WITH the submodule build first: the binary-deployed submodules (herbctl)
# ship their compiled artifact as the package bin — a fresh checkout
# (make update / depends) only reaches the system when the build runs
# and re-folds the binary into the package's .local/bin. stow therefore
# depends on the build step, so `make stow` deploys the latest source.
all stow wm restow: on-deploy build
	@$(TIMEOUT_CMD) $(ONDEPLOY_BIN) stow --only "$(WM_PACKAGES)"
	@$(SELF) bashrc

# bashrc — the shell package's post-stow hook: ensure ~/.bashrc sources
# the stowed ~/.bashrcx. ~/.bashrc itself is the user's preserved file
# (deliberately never stowed) — the idempotent append in
# shell/.local/bin/install/bashrc is the one sanctioned exception.
bashrc:
	@if [ -f "$(CURDIR)/shell/.local/bin/install/bashrc" ]; then \
		bash "$(CURDIR)/shell/.local/bin/install/bashrc"; \
	fi

# build — compile each binary-deployed submodule from its checkout into
# the package bin (the committed artifact is the deployable): a fresh
# checkout (make update / depends) only reaches the system when the
# build runs and re-folds the binary into the package's .local/bin.
# The per-package router-Makefiles (.local/share/depends/<pkg>/Makefile)
# own the concrete steps (deps-install, compile, rename-artifact, link);
# this target just walks them — on-deploy's own build lives in the
# on-deploy target (the bootstrap). OFFLINE-SAFE: NO pull here — update
# is an explicit flow (`make update install`); stow/restow work with
# whatever is on disk (the freshness guards compile local changes).
build: on-deploy
	@for m in $(wildcard */.local/share/depends/*/Makefile); do \
		[ -f "$$m" ] || continue; \
		grep -q "^build:" "$$m" || continue; \
		pkg=$${m%%/.local/share/depends/*}; \
		# MANIFEST-SCOPED: system.depends is the submodule source of \
		# truth — a package dropped from it is not built here \
		grep -Eq "^$$pkg[[:space:]]" system.depends || continue; \
		mf=$${m#$$pkg/}; \
		echo "==$$pkg build"; \
		$(MAKE) -C "$$pkg" --no-print-directory -f "$$mf" build || exit 1; \
	done

# stow-<dots-package> / unstow-<dots-package> — the per-package pattern
# spelling of the stow/unstow flows (make stow-depends, make
# unstow-herbctl...): each routes the package through on-deploy. NOTE
# the pattern verbs do NOT pull in the on-deploy build — composition
# with a fresh binary is explicit (the on-deploy target = adapter
# build + stow-depends). EXCEPT FORCE=1: the adapters advertise
# "FORCE=1 to rebuild" in their freshness guards, but the stow verb
# never builds — a stale artifact was relinked under a SUCCESS banner
# (polyframes v2.6.0 over v2.6.1 content, 2026-12-13). With FORCE=1 a
# package owning an adapter Makefile (.local/share/depends/<pkg>) is
# built through it first; adapter-less stow packages just stow. The
# binary is resolved THROUGH the home link first, ELSE the package
# artifact directly: on a fresh clone (the force-upgrade flow) the
# ~/.local/bin link does not exist yet because the on-deploy package
# was never stowed — the chicken-and-egg break.
ONDEPLOY_RUN := $(shell if [ -x "$(ONDEPLOY_BIN)" ]; then echo $(ONDEPLOY_BIN); else echo $(CURDIR)/on-deploy/.local/bin/on-deploy; fi)

stow-%:
	@if [ "$(FORCE)" = "1" ] && [ -f "$(CURDIR)/$*/.local/share/depends/$*/Makefile" ]; then \
		if [ -z "$(DOTS_ANCHOR)" ] || [ "$(abspath $(DOTS_ANCHOR))" = "$(CURDIR)" ]; then \
			echo "stow-$*: FORCE=1 — the adapter build first (stow alone only relinks)"; \
			$(MAKE) -C "$(CURDIR)/$*" --no-print-directory -f ".local/share/depends/$*/Makefile" build FORCE=1 || exit 1; \
		else \
			echo "stow-$*: FORCE=1 skipped — this checkout is not the deployment anchor (recorded: $(DOTS_ANCHOR)); the adapter build+link belong there"; \
		fi; \
	fi; \
	$(TIMEOUT_CMD) $(ONDEPLOY_RUN) stow --only "$*"

unstow-%:
	@$(TIMEOUT_CMD) $(ONDEPLOY_RUN) unstow --only "$*"

# ── sources navigation ────────────────────────────────────────────────
# sources-<dots-package> — open a terminal FOCUSED on the package's
# sources checkout: dots/<pkg>/.local/share/<pkg> (the layout the
# submodule packages follow: polyframes -> polyframes/.local/share/
# polyframes, herbctl -> herbctl/.local/share/herbctl, ...). `herbctl
# new terminal` allocates a terminal and brings focus to it; herbctl
# starts the terminal itself, so the child INHERITS this recipe's cwd —
# hence the `cd` (the `new` verb takes no -d; verified against the
# deployed binary). A package absent from the repo, or a sources dir
# that is missing/unsearchable, fails LOUDLY (exit 2 — the precondition
# code) instead of opening a terminal somewhere useless. The explicit
# `sources-` rule stops make's built-in `%: %.o` chain from re-matching
# the empty stem (bare `make sources-` would report as `sources-.o`).
sources-:
	@echo "sources-: a package name is required — make sources-<package>" >&2; \
	exit 2

sources-%:
	@set -eu; \
	pkg='$*'; \
	if [ -z "$$pkg" ]; then \
		echo "sources-: a package name is required — make sources-<package>" >&2; \
		exit 2; \
	fi; \
	if [ ! -d "$(CURDIR)/$$pkg" ]; then \
		echo "sources-$$pkg: no such package in $(CURDIR)" >&2; \
		exit 2; \
	fi; \
	dir="$(CURDIR)/$$pkg/.local/share/$$pkg"; \
	if [ ! -d "$$dir" ] || [ ! -x "$$dir" ]; then \
		echo "sources-$$pkg: sources directory missing or not accessible: $$dir" >&2; \
		exit 2; \
	fi; \
	if ! command -v herbctl >/dev/null 2>&1; then \
		echo "sources-$$pkg: herbctl not on PATH — run 'make stow-herbctl' first" >&2; \
		exit 2; \
	fi; \
	echo "sources-$$pkg: $$dir"; \
	cd "$$dir" && herbctl new terminal

# unstow / clean — remove the links (the user's real files stay)
unstow clean: on-deploy
	@$(TIMEOUT_CMD) $(ONDEPLOY_BIN) unstow --only "$(WM_PACKAGES)"

# ── services (the services.depends manifest, driven by on-deploy) ────────
services-check: on-deploy
	@$(TIMEOUT_CMD) $(ONDEPLOY_BIN) services check

services-start: on-deploy
	@$(TIMEOUT_CMD) $(ONDEPLOY_BIN) services start

services-stop: on-deploy
	@$(TIMEOUT_CMD) $(ONDEPLOY_BIN) services stop

# services-headless — the nested-X stack (xvfb + x11vnc + novnc) on
# DEMAND. Deliberately NOT in services.depends: the mainline profile is
# the real display (VcXsrv provider); a stray enablement of this stack
# bind-ghosts :0 across mirrored networking and shadows the real X
# server (the 2026-12-01 outage). Enabling it CONFLICTS with the
# check-x-server provider on the x-server.service alias (enable exactly
# ONE provider — systemd fails loudly; that is the guard).
services-headless:
	@systemctl --user enable --now x11vnc.service

# NOTE: tear-down must NOT use `systemctl --user disable` — for
# stow-linked units disable deletes the unit-file symlink and destroys
# the stow fold (it happened before). Stop + remove the boot symlinks.
services-headless-drop:
	@systemctl --user stop x11vnc.service xvfb.service novnc.service 2>/dev/null; \
	rm -f "$(HOME)/.config/systemd/user/default.target.wants/x11vnc.service" \
		"$(HOME)/.config/systemd/user/default.target.wants/xvfb.service" \
		"$(HOME)/.config/systemd/user/default.target.wants/novnc.service"; \
	systemctl --user daemon-reload

restart: wm services-check
	@# the display is RE-RESOLVED first (check-x-server persists it for
	@# every session unit), then the units that read it are relaunched:
	@# the X server, the WM + its error notifier, and the units that
	@# INHERIT the manager DISPLAY (dunst, compton render on the
	@# resolved server — a stale manager value leaves them on another
	@# display, e.g. WSLg's own :0)
	@systemctl --user daemon-reload
	@systemctl --user restart check-x-server.service
	@systemctl --user restart xwayland.service herbst.service hc_send-error-daemon.service
	@systemctl --user restart dunst.service compton.service

# ── reporting / maintenance ───────────────────────────────────────────
# status — a READ verb: no submodule fetch, no build, no restow. The
# binary resolves through the home link first, else the package
# artifact (ONDEPLOY_RUN) — the on-deploy REBUILD target is deploy
# machinery and does not belong on a status path (it cost ~15s per
# status: network submodule update + bun install + a 121M compile).
status:
	@if [ ! -x "$(ONDEPLOY_RUN)" ]; then \
		echo "status: on-deploy binary missing — run 'make on-deploy' first" >&2; \
		exit 1; \
	fi
	@-$(TIMEOUT_CMD) $(ONDEPLOY_RUN) check
	@$(TIMEOUT_CMD) $(ONDEPLOY_RUN) services status
	@if [ ! -f "$(HOME)/.my-credentials" ]; then \
		echo "status: reminder — $(HOME)/.my-credentials is not set up; run 'on-deploy configure' on a tty to record your git identity"; \
	fi

# the USER-BRANCH model — manifests (MANIFESTS) are tracked on a branch
# named after the machine's unix username: `configure` commits config
# changes there (lib/userBranch.ts in on-deploy), so the working tree
# is CLEAN and no skip-worktree flags exist. Update completes the
# model: when the user branch exists, the pull REBASES it onto
# origin/main (a rebase conflict is the volition point — resolve by
# hand); when it does not, the machine is mainline and the plain
# fetch + ff-only (fallback rebase --autostash) applies.
MANIFESTS := stow.depends wm.depends system.depends services.depends

# USER_BRANCH_FLOW — the shared pull body of update / force-upgrade:
# fetch, then rebase the CURRENT working branch onto origin/main when
# it is anything but main (a leftover working branch is recognized by
# being checked out, not by name), else fast-forward main (fallback
# rebase --autostash for a dirty mainline tree). DOCTRINE (2026-11-28,
# lockstep/partwise): work lands on each repo's main DIRECTLY — plain
# merge/fast-forward + push, dots and submodules alike; main is not a
# promote-only target and working branches are short-lived.
define USER_BRANCH_FLOW
	git fetch origin; \
	u=$$(git symbolic-ref --quiet --short HEAD 2>/dev/null); \
	if [ -n "$$u" ] && [ "$$u" != "main" ]; then \
		echo "update: working branch '$$u' found — rebasing onto origin/main"; \
		git rebase --autostash origin/main || { echo "update: REBASE CONFLICT — the deploy stops here; resolve by hand (git status, then git rebase --continue) and re-run" >&2; exit 1; }; \
	else \
		echo "update: on main — mainline fast-forward"; \
		git merge --ff-only origin/main 2>/dev/null || git pull --rebase --autostash; \
	fi
endef

# the CONFIGURED submodule scope: system.depends is the submodule
# manifest (`<pkg> <path>...` per line) and the SOURCE OF TRUTH — the
# submodule sync/update/reattach flows never chase a path outside it,
# so a package dropped from the manifests is dropped from every
# machine flow (its checkout stays as-is on disk, untouched)
DEPS_SUBMODULES := $(shell awk '!/^#/ && NF > 1 { for (i = 2; i <= NF; i++) print $$i }' $(CURDIR)/system.depends 2>/dev/null)
# TREE_DIRTY / SUB_DIRTY — the LOCAL state that must stay deployable
# WITHOUT committing. TREE_DIRTY: uncommitted changes in the dots tree
# itself (a rebase cannot proceed over them). SUB_DIRTY: a submodule
# checkout (configured scope + the on-deploy bootstrap) that is dirty
# or carries UNPUSHED commits — the submodule dances (sync + update
# --remote) would drag such a checkout BACKWARD onto its origin tip,
# discarding the local state from the working tree. The flows guard on
# their own variable: with local changes the dances are SKIPPED
# loudly and the build+stow proceeds straight from the checkouts (the
# adapters' freshness guards compile whatever is on disk). Commit or
# stash, then re-run the pull flows to fetch.
TREE_DIRTY := $(shell git status --porcelain --untracked-files=no 2>/dev/null | head -1)
SUB_DIRTY := $(strip $(foreach s,$(DEPS_SUBMODULES) on-deploy/.local/share/on-deploy,$(shell test -d "$(s)" && git -C "$(s)" status --porcelain --untracked-files=no 2>/dev/null | head -1)$(shell test -d "$(s)" && git -C "$(s)" log --branches --not --remotes --oneline 2>/dev/null | head -1)))

# DOTS_ANCHOR — the recorded install location (doftiles.conf DOTS, the
# one special record): the checkout the on-deploy build+stow steps
# belong to. A mirror/worktree checkout (e.g. the main worktree) is NOT
# the anchor: on-deploy refuses it with "must run inside <anchor>", so
# update's build+install there would die mid-flow AFTER doing its
# useful sync work. Parse-time gate below: on the anchor (or with no
# conf record) the build runs as before; elsewhere update syncs and
# points at the anchor. The closing stow FORCE=1 (2026-12-13) is the
# "stowed binaries are only as fresh as the last stow" rule made
# automatic: the adapters' freshness guards re-decide per package, so
# the FORCE costs nothing when nothing moved, and the skipped binary
# walk of a nothing-moved run can no longer hide a missing requirement.
DOTS_ANCHOR := $(shell [ -f "$(HOME)/.config/doftiles.conf" ] && . "$(HOME)/.config/doftiles.conf" 2>/dev/null && echo "$$DOTS")
ifeq ($(CURDIR),$(abspath $(DOTS_ANCHOR)))
UPDATE_BUILD_FULL = $(SELF) depends SYNC=0; $(SELF) install YES=$(YES); $(SELF) stow FORCE=1
UPDATE_BUILD_ONLY = $(SELF) depends SYNC=0; $(SELF) stow FORCE=1
else
UPDATE_BUILD_FULL = echo "update: this checkout is not the deployment anchor (recorded: $(DOTS_ANCHOR)) — the sync ran; the build+stow belongs there: (cd $(DOTS_ANCHOR) && make update)"
UPDATE_BUILD_ONLY = $(UPDATE_BUILD_FULL)
endif

# update — the SYNC-AND-DEPLOY flow: this repository is the public
# image of the project — what is published is what every machine
# builds. The sync phase is PLAIN GIT (the origin-sync routing rule,
# 2026-11-28): USER_BRANCH_FLOW — fetch, then the mainline
# fast-forward (a leftover working branch rebases onto origin/main).
# NO contribute, NEVER a commit — update synchronises and deploys
# only; committing is the operator's direct request. EVERY submodule
# then moves to the LATEST PUBLISHED COMMIT of its tracked branch
# (git submodule update --init --remote: the .gitmodules branch, else
# the remote's default branch) — one level, the same always-latest
# rule `depends` applies. No submodule is pinned: the gitlinks the
# deploy source, so there is no drift to detect, heal or re-record;
# moved references are saved by the operator's own commit only. A checkout
# carrying uncommitted changes is left exactly as it is (git refuses
# to discard it) and the flow stops on it: commit, push or stash
# inside the submodule, then re-run. When the dots HEAD moved the
# FULL build+install runs; otherwise the submodule build only.
# Toolchain assurance only when a check says missing (a headless update
# must not demand a root grant for a no-op).
update:
	@head_before=$$(git rev-parse HEAD); \
	$(USER_BRANCH_FLOW); \
	echo "update: submodules — every checkout to the latest published commit of its branch"; \
	if ! git submodule update --init --remote; then \
		echo "update: a submodule checkout did not move — it carries uncommitted changes; git left it as-is (commit, push or stash inside it, then re-run)" >&2; \
		exit 1; \
	fi; \
	if [ "$$(git rev-parse HEAD)" != "$$head_before" ]; then \
		echo "update: dots moved — rebuild/redeploy"; \
		$(UPDATE_BUILD_FULL); \
	else \
		echo "update: dots unchanged — the submodule build only"; \
		$(UPDATE_BUILD_ONLY); \
	fi; \
	$(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --bun --check || $(SELF) bun FORCE=$(FORCE); \
	$(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --rustup --check || $(SELF) rustup FORCE=$(FORCE)

# ff-to-development — the DEVELOPER flow (the counterpart of update):
# receive the bleeding edge of every repo and leave the tree READY TO
# PUSH as one branch + a merge request. NEVER pushes (publishing is
# the operator's `git push`). DEPLOY=0 skips the closing build+stow.
#   1. dots: on main, create/switch to the USER branch (id -un); set
#      its upstream to origin/main (the merge-request base)
#   2. dots: move every submodule to its published tip (a checkout with
#      uncommitted changes stays and is handled in step 4), then COMMIT
#      the local modifications (tracked changes + the untracked files;
#      ignored paths and embedded repos stay out). The moved submodule
#      references ride INSIDE this described commit — one commit, one
#      message; there is no separate "pins:" commit
#   3. dots: rebase the user branch onto origin/main (a CONFLICT is the
#      volition point: resolve, git rebase --continue, re-run)
#   4. every submodule: COMMIT its local modifications onto a branch,
#      attach the checkout to its tracked branch (the .gitmodules
#      branch, else the upstream default, else main), then rebase that
#      branch onto origin/<branch> — the tip + the local work on top
#   5. build + stow from the rebased checkouts (SYNC=0: nothing is
#      moved or reset under the local work)
# No pin machinery: no drift detection, no re-anchor, no source
# touching, no separate pins commit. Submodule references are saved
# only as part of the operator's own described commit; `make update`
# always moves every submodule to its latest published commit.
# The sweep commit messages (steps 2 + 4) are written by the make
# describe prompt (DESCRIBE_RUN, one opencode call per sweep — dots +
# each dirty submodule): the staged diff decides the wording, so a bare
# bun.lock sibling bump reads as the dependency bump it is and real
# work reads like the operator wrote it. The fixed "dots: local changes
# (ff-to-development)" text is the FALLBACK (opencode missing/failing,
# TIMEOUT=<s> caps the call, DESCRIBE=0 forces the fallback): a
# describe failure never blocks the flow.
ff-to-development:
	@set -e; \
	user=$$(id -un); \
	git fetch origin; \
	cur=$$(git symbolic-ref --quiet --short HEAD 2>/dev/null || true); \
	if [ -z "$$cur" ]; then \
		echo "ff-to-development: detached HEAD — checkout a branch first" >&2; exit 2; \
	fi; \
	if [ "$$cur" = "main" ]; then \
		git checkout -q -B "$$user" main; cur=$$user; \
		echo "ff-to-development: switched main -> the user branch '$$user'"; \
	fi; \
	git branch --set-upstream-to=origin/main "$$cur" >/dev/null; \
	echo "ff-to-development: '$$cur' tracks origin/main"; \
	git submodule update --init --remote || echo "ff-to-development: a submodule with uncommitted changes was not moved (it is handled below)"; \
	git add -u; \
	for f in $$(git ls-files -o --exclude-standard); do \
		[ -e "$$f/.git" ] || git add -- "$$f"; \
	done; \
	if ! git diff --cached --quiet; then \
		msg=; \
		if [ "$(DESCRIBE)" != "0" ]; then \
			msg=$$( { $(DESCRIBE_RUN); } 2>/dev/null | head -c $(DESCRIBE_MSG_BYTES) | git stripspace || true); \
		fi; \
		git commit -q -m "$${msg:-dots: local changes (ff-to-development)}"; \
		if [ -n "$$msg" ]; then \
			echo "ff-to-development: committed the local changes in dots (message via describe)"; \
		else \
			echo "ff-to-development: committed the local changes in dots (fallback message)"; \
		fi; \
	fi; \
	echo "ff-to-development: rebasing $$cur onto origin/main"; \
	git rebase origin/main; \
	git submodule foreach --quiet ' \
		b=$$(git config -f "$(CURDIR)/.gitmodules" --get submodule."$$name".branch 2>/dev/null); \
		[ -n "$$b" ] || { b=$$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null); b=$${b#origin/}; }; \
		[ -n "$$b" ] || b=main; \
		git fetch -q origin || echo "ff-to-development: FETCH FAILED in $$sm_path — using the last-known origin/$$b"; \
		tb=""; \
		if [ -n "$$(git status --porcelain --untracked-files=no | head -1)" ]; then \
			git add -u; \
			tb=$$(git symbolic-ref --quiet --short HEAD 2>/dev/null); \
			if [ -z "$$tb" ]; then tb="local/$$(git rev-parse --short HEAD)"; git checkout -q -b "$$tb"; fi; \
			msg=; \
			if [ "$(DESCRIBE)" != "0" ]; then \
				msg=$$( { $(DESCRIBE_RUN); } 2>/dev/null | head -c $(DESCRIBE_MSG_BYTES) | git stripspace || true); \
			fi; \
			git commit -q -m "$${msg:-dots: local changes (ff-to-development)}" \
				&& { if [ -n "$$msg" ]; then \
					echo "ff-to-development: committed the local changes in $$sm_path (on $$tb; message via describe)"; \
				else \
					echo "ff-to-development: committed the local changes in $$sm_path (on $$tb; fallback message)"; \
				fi; }; \
		fi; \
		git checkout -q -B "$$b" || { echo "ff-to-development: cannot attach $$sm_path to $$b — left as-is" >&2; exit 1; }; \
		case "$$tb" in local/*) git branch -q -D "$$tb" 2>/dev/null || true;; esac; \
		if git rev-parse -q --verify "origin/$$b" >/dev/null; then \
			out=$$(git rebase "origin/$$b" 2>&1) || { \
				echo "$$out" >&2; \
				echo "ff-to-development: REBASE CONFLICT in $$sm_path — resolve there and: git rebase --continue; then re-run make ff-to-development" >&2; \
				exit 1; }; \
			echo "ff-to-development: $$sm_path — $$b at $$(git rev-parse --short HEAD), origin/$$b at $$(git rev-parse --short origin/$$b)"; \
		else \
			echo "ff-to-development: $$sm_path — no origin/$$b on the remote (not rebased)"; \
		fi; true'; \
	echo "ff-to-development: $$cur is ready — review, then: git push -u origin $$cur  (merge request against main)"; \
	if [ "$(DEPLOY)" != "0" ]; then $(SELF) stow SYNC=0; fi

# describe — the commit-message helper: hands the STAGED changes to
# opencode (one non-interactive `opencode run`) and prints a proposed
# commit message. READ-ONLY: stages nothing, commits nothing, pushes
# nothing — the operator reviews, commits and pushes their branch:
#   git add -p ...; make describe; git commit; git push -u origin <branch>
# Nothing staged = exit 2 (the diff is the whole input). The diff is
# capped (DESCRIBE_BYTES, default 60000) so a huge staging set still
# fits one prompt; the reply is capped (DESCRIBE_MSG_BYTES, default
# 4096); the model is the opencode default (MODEL=...).
DESCRIBE_BYTES ?= 60000
DESCRIBE_MSG_BYTES ?= 4096

# DESCRIBE_RUN — the ONE opencode commit-message call, shared by the
# describe verb and ff-to-development: the sweep commits the flow makes
# on the operator's behalf (dots + every submodule) are worded by the
# same prompt, so a flow-generated message and an operator-generated
# one follow the same shape. Prints the proposed message to stdout;
# the caller owns the staging, the capture and the fallback message.
# The reply is fence-stripped (a model that ignores the no-fences
# instruction must not hand the commit a "```" summary line); the
# backtick is BUILT at run time (printf octal) — kept free of single
# quotes, apostrophes and literal backticks: ff-to-development bakes
# the expansion verbatim into the single-quoted `git submodule foreach`
# script, and the dots recipe has no quoted sanctuary for a backtick.
DESCRIBE_RUN = $(TIMEOUT_CMD) opencode run --agent explore $(if $(MODEL),--model $(MODEL),) \
	"You are writing a git commit message. Below is the staged diff of the repository at $$(git rev-parse --show-toplevel). Reply with ONLY the commit message: a summary line of at most 72 characters in the imperative mood, then, only if the change needs it, a blank line and a short body explaining what changed and why. No markdown code fences, no preamble, no explanation of your process. If the diff is truncated, describe what is shown." \
	"STAGED DIFF:" "$$(git diff --cached | head -c $(DESCRIBE_BYTES))" \
	| grep -v "^$$(printf "\140\140\140")"

describe:
	@git diff --cached --quiet && { \
		echo "describe: nothing staged — stage the changes first (git add -p)" >&2; exit 2; }; \
	$(DESCRIBE_RUN) | head -c $(DESCRIBE_MSG_BYTES)

# commit — the push-side delegate: on-deploy contribute (DEPRECATED by
# the origin-sync routing rule — plain git is the routing until its
# replacement automatic contributing workflow exists).
commit:
	@$(CURDIR)/depends/.local/bin/dots-commit $(if $(YES),--auto) $(if $(MESSAGE),--message="$(MESSAGE)")

# force-upgrade — the LAYOUT-HEAL upgrade (2026-11): the full sequence for
# a machine whose on-disk deployment predates the CURRENT layout (the
# resplit doctrine: each bun submodule hosts its own stow package; depends
# is the special meta-package — no submodule config, no artifacts, build/
# link delegate into dots/on-deploy). Exactly what a resplit half-landed
# system needs, in order:
#   1. the pull (fetch + ff-only, fallback rebase --autostash) so the new
#      .gitmodules + Makefiles + package files ARE here
#   2. submodule sync + re-init: both WORKING COPIES and the absorbed
#      module gitdirs get re-anchored at the new paths (git rm --cached +
#      moved worktrees leave the gitlinks at the old paths; a stale
#      core.worktree silently serves the dead checkout)
#   3. the healing clean (Makefile): unstow the depends package,
#      sweep the stale residue plain stow -D cannot match (folded/per-file
#      links into dots/depends/.local/share/<pkg> and dangling
#      ~/.local/{bin,share} links for the moved artifacts), drop the
#      legacy artifact copies from dots/depends/.local/bin (it refuses on
#      any file without an owner artifact), restow depends (remnants) +
#      every owning package
#   4. the binary: rebuild + redeploy dots/on-deploy/.local/bin/on-deploy
#      from the freshly anchored checkout (master `on-deploy` target)
#   5. make stow: the full stack restows with NO conflicts — the whole
#      point of steps 3-4 (a conflict here means a non-owned real file
#      sits at a link target; stow's message names it, inspect by hand)
force-upgrade:
	$(USER_BRANCH_FLOW)
	@$(MAKE) -C depends --no-print-directory -f .local/share/depends/on-deploy/Makefile clean
	@$(SELF) depends
	@$(SELF) configure
	@$(SELF) stow

# depends-% — ONE submodule package install (make depends-bat,
# depends-herbctl, depends-herbstutil, depends-polyframes — any
# package in system.depends or the pkg-only adapters; an unknown name
# fails inside the walk with the misconfiguration report). The bulk
# walk (depends --install)
# silently assumes its prerequisites; the explicit verb honors them:
#   1. the on-deploy binary exists (a fresh clone: `make depends` first)
#   2. the package's toolchain REALLY works — the --check query fails
#      LOUDLY pointing at `make bun`/`make rustup` (their sudo grant is
#      inherent to the system install) instead of a cryptic mid-build
#      "could not choose a version of cargo" error
#   3. only then the scoped walk (synced, --only <pkg>, FORCE-threaded)
depends-%:
	@if [ ! -x "$(ONDEPLOY_BIN)" ]; then $(SELF) depends; fi
	@tool=bun; \
	if ! $(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --$$tool --check; then \
		echo "depends-$*: $$tool missing — run make $$tool" >&2; \
		exit 2; \
	fi
	$(TIMEOUT_CMD) $(ONDEPLOY_BIN) depends --install --only "$*" $(F)

# herbst (Alias=x-window-manager) is a bulletproof reload: the WM binary
# MUST NOT restart (only force-upgrade may) — the reconfig goes through
# herbstclient reload. dunst has ExecReload (dunstctl); compton and
# hc_send-error-daemon only reload by restart; check-x-server is an
# X-probe — never touched live.
# NOTE systemd re-reads herbst/dunst ExecReload only after a reload of
# the unit files — the restow + daemon-reload below happens BEFORE any
# service reload.
livereload: wm
	@$(TIMEOUT_CMD) $(ONDEPLOY_RUN) check
	@units=$$(sed -e 's/#.*//' -e '/^[[:space:]]*$$/d' $(if $(wildcard services.depends),services.depends,services.required) | tr -s ' \t' '\n' | grep -v '^$$'); \
	pkgs=""; \
	for u in $$units; do \
		p=""; \
		for t in $(CURDIR)/*/.config/systemd/user/$$u.service; do \
			[ -e "$$t" ] || continue; \
			d=$${t#$(CURDIR)/}; p=$${d%%/*}; \
		done; \
		[ -n "$$p" ] && pkgs="$$pkgs $$p" || echo "livereload: no unit $$u"; \
	done; \
	pkgs=$$(tr ' ' '\n' <<< "$$pkgs" | sort -u | tr '\n' ' '); \
	echo "livereload: restow $$pkgs"; \
	$(TIMEOUT_CMD) $(ONDEPLOY_RUN) stow --only "$$pkgs" || exit 1; \
	systemctl --user daemon-reload 2>/dev/null || true; \
	DISP=$$(systemctl --user show-environment 2>/dev/null | sed -n 's/^DISPLAY=//p'); \
	[ -n "$$DISP" ] || DISP=$$($(TIMEOUT_CMD) $(ONDEPLOY_RUN) detect-server --dry-run 2>/dev/null || true); \
	DISP=$${DISP:-localhost:0.0}; \
	export DISPLAY=$$DISP; \
	if ! systemctl --user is-enabled --quiet herbst.service 2>/dev/null || \
	   ! systemctl --user is-active --quiet herbst.service 2>/dev/null; then \
		echo "livereload: herbst.service is not enabled and active — priming services"; \
		$(TIMEOUT_CMD) $(ONDEPLOY_RUN) services check --yes || exit 1; \
	fi; \
	for u in $$units; do \
		case $$u in \
			herbst) \
				herbstclient reload 2>/dev/null \
					&& echo "herbst: reloaded (binary kept)" \
					|| echo "herbst: no WM? reload FAIL" >&2;; \
			check-x-server|xwayland) :;; \
			*) \
				systemctl --user try-reload-or-restart --no-block $$u 2>/dev/null \
					&& echo "$$u: reload" \
					|| echo "$$u: reload FAIL" >&2;; \
		esac; \
	done

# on-deploy housekeeping verbs stay one call away:
#   $(TIMEOUT_CMD) $(ONDEPLOY_BIN) preserve <pkg> ...   conflict-safe restow
#   $(TIMEOUT_CMD) $(ONDEPLOY_BIN) archive <pkg>        record-container backups
#   $(TIMEOUT_CMD) $(ONDEPLOY_BIN) unarchive <pkg>      restore them
#   $(TIMEOUT_CMD) $(ONDEPLOY_BIN) configure --show     current configuration
#   $(TIMEOUT_CMD) $(ONDEPLOY_BIN) toolchain --bun|--rustup   language toolchains
#   $(TIMEOUT_CMD) $(ONDEPLOY_BIN) depends              submodule deploy step
# add them as Makefile targets only when they need a sequence.
