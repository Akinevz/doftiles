# AGENTS.md — dots repository guidance

`Hi guys, how's it going? :)`

Guidance for AI coding agents working in this dotfiles repository.

**Baseline: do not commit without a direct request to do so.**

## What this repo is

A GNU Stow-based dotfiles repo (`github.com/akinevz2/doftiles`). Each
top-level directory is a **stow package**: its contents mirror `$HOME`
and get symlinked into place with `stow -R -t $HOME <package>`.

Consumer machines: WSL2 hosts (`WS-MINIFRIDGE`, `WS-VISION`) running
herbstluftwm + compton against VcXsrv/X11 on Windows; `ws-rarebox`
(Ollama host); and the devcontainer (`~/development`), which clones
this repo via the dotfiles feature and runs
`.devcontainer/update-dots.sh` on start/attach.

## Stow package layout

| Package | Contents |
| ------- | -------- |
| `herbstluftwm` | THE single herbst stack package: WM bootstrap (`autostart` — the keybinds call herbctl verbs directly), theme (`theme`, `theme.d/titles.theme`, `reload_theme`, `winbarctl`), the kept `hc_*` toolset (notification/reminder/palette helpers; the geometry shims `hc_center`/`hc_tile` stay for script callers), `dunstify-{callback,input}`, `pause`, `launch_alacritty`, `hc_send-error(-daemon)`, `.config/{alacritty,herbstluftwm,opencode,rofi,systemd}` and `rofi_hc_context` |
| `compton` | `.config/compton` (picom-adjacent compositor config + rofi context menu), unit |
| `dunst` | `.config/{dunst,systemd}` (`dunstrc`, `dunst.service`), legacy `.local/share/dunst/Makefile` hook |
| `polybar` | `.config/polybar` (config.ini + polybar.sh + polywins.sh), `.local/bin/{polyctl,ewmh_labels}`, `.local/share/polybar/Makefile` (bar control) |
| `shell` | `.bashrcx`, `.profile`, `.aliases`, `.exports`, `.zshrc`, `.shellx.rc` (THE shell extension — see credentials doctrine), `.vim`, `.taskrc`, `.my-credentials`, `Makefile`, `.config/{aliases,exports,mimeapps.list,systemd}` (incl. `check-x-server.service`), `.local/bin/` (install/ hooks, `check-wsl`, `got`, `green`, `yellow`), `.local/share/applications/` |
| `wsl` | WSL-interop metapackage: `.local/bin/firefox` — the runtime-conditional browser launcher (Windows Firefox via the interop mount when present, native fallback otherwise; decides at INVOCATION, no stow-time conditionals) — and `.config/exports.d/wsl.sh`, the opt-in WSL env fragment. **NOT in the stows manifest: machines opt in with `make stow-wsl` and configure per machine** (the generic repo auto-installs nothing WSL) |
| `agents` | `.local/bin/{github-mcp-wrapper,opencode-remote,opencode-remote-add}` (manual user tools) |
| `opencode` | `.config/opencode` — OpenCode config (the `opencode-screencast` plugin is vendored as plain files; `opencode.jsonc` loads it via the relative path `./opencode-screencast` — moving it breaks plugin loading. The plugin and its operation are referred to as the **orchestrator**; the repo/dir name stays for URL stability). REGISTRY METApackage: `@opencode/cli` deploys through the bun global (`.local/share/depends/opencode/Makefile`). PROJECT-LEVEL CONFIGS in use (2026-11): the MCP servers migrated OUT of the global `opencode.jsonc` into `~/development/opencode.json` — the adapter's `project-config` rung maintains it (see The development repo) |
| `poolside` | `.config/poolside` — poolside assistant config (connectors, credentials, skills) |
| `depends` | deploy machinery remnants ONLY: `.local/bin/install/{ubuntu.deploy,manjaro.deploy}` — the `<target>.deploy` scripts are LIVE machinery (stow-folds into `~/.local/bin/install/`; on-deploy's check/install/pkg/toolchain resolve every binary through them), `.config/doftiles.conf` (deploy-method state). Hosts the on-deploy bootstrap build |
| `on-deploy` | submodule checkout `.local/share/on-deploy` + the built binary artifact `.local/bin/on-deploy` |
| `herbctl` | submodule checkout + artifact (same shape) |
| `herbstutil` | submodule checkout; deploys through the bun GLOBAL install (registry package) |
| `polyframes` | submodule checkout + artifact (rofi menus, tile/center live as its subcommands) |
| `bat` | pkg-only adapter (`.local/share/depends/bat/Makefile`): deploys bat through the system package manager (apt package `bat`, binary `batcat`; carried in `wm.depends`) — the bat-src submodule was pruned 2026-11 |
| `novnc`, `xvfb`, `x11vnc`, `xrdp` | individually deployable service packages (commented out of the stows manifest; enable deliberately) |
| `himalaya` | the email CLI: prebuilt-release adapter (`.local/share/depends/himalaya/Makefile`, sha256-pinned fetch), TRACKED config `.config/himalaya/config.toml` (the accounts), `.config/opencode/skills/himalaya/SKILL.md` (the agent's usage skill) |
| `oama` | the OAuth credential manager behind himalaya: prebuilt-release adapter, TRACKED `.config/oama/config.yaml` (Thunderbird's public client IDs, GPG backend) |

Repo-level files — `Makefile`, `README.md`, `AGENTS.md`, the manifests
(`*.depends` — tracked via force-add, see Manifests), — are **not
stowed** (never put dotfiles at repo root). `docs/` holds misc
analysis; also not stowed.

## How stow linking works

- `stow -R -t $HOME <pkg>` restows: removes the package's links and
  re-creates them. It does not delete real files in `$HOME`.
- **Resolution rule**: a file seen at `~/.config/...` or
  `~/.local/...` comes from the package holding the same relative
  path. Edit the repo file, never the `$HOME` link; NEW files must be
  added in the repo and restowed.
- Conflict caveat: a real file at the target path makes stow fail.
  Never create `$HOME` links by hand for package entries — stow owns
  them (an absolute hand-made symlink once blocked `make wm/update`
  with "existing target is not owned by stow").

## Manifests — one file each, tracked via force-add

Every manifest is ONE file (stows, wm, system, services):
`<name>.depends`. The pattern is gitignored; commits carry it:

- **Mainline manifests** (the default since 2026-11-13): a machine
  whose personalization is the generic build (or whose deltas are
  meant for every machine — mutt joining stow.depends + wm.depends)
  edits the manifest and force-add commits it ON `main`
  (`git add -f <name>.depends`). `make update` then does the plain
  mainline fast-forward. The kine user branch was retired — the
  manifests live on mainline.
- **User personalization — the user branch** (OPTIONAL): a machine
  that keeps PRIVATE deltas (or wants manifests off the shared
  mainline) lives on a branch named after its unix username
  (`id -un`, honoring SUDO_USER). `configure` creates the branch on
  the first personalization (from the current HEAD), stages the
  config files (`add -f --sparse` — the pattern is gitignored) and
  COMMITS every config change to it; `managed conf-set` tracks
  doftiles.conf the same way. The working tree stays CLEAN — no
  skip-worktree flags, no stash dances, no phantom dirtiness for the
  reconfigure gate. Push the user branch like any other
  (`git push origin <user>`).
- **Publishing — lockstep/partwise (2026-11-28)**: every repo — dots
  and each submodule — advances its OWN `main` directly: work lands by
  plain merge/fast-forward and `git push`, part by part, repo by repo.
  There is no promote step and no leader machine. Working branches are
  SHORT-LIVED: once their content is merged into main they are deleted.
  The `make promote` recipe is gone (pruned 2026-11-28).
- **The update flow**: `make update` / `force-upgrade` fetch, then —
  on `main` the plain mainline fast-forward; on a leftover working
  branch a rebase onto origin/main (a rebase CONFLICT is the volition
  point: resolve by hand, `git rebase --continue`), or simply switch
  to main and fast-forward — lockstep doctrine keeps machines on main.

Layer contents:
- stows — the stow package list (space-separated lines, `#` comments);
  `WM_PACKAGES` walks it; `make install` and the stow verbs deploy
  exactly this set.
- wm — line 1: required BINARIES (resolved via the `<target>.deploy`
  protocol); line 2: the deployment session; last line: the deploy
  target.
- system — the SUBMODULE manifest: each line `<pkg> <path>…`; the
  configured scope of `on-deploy depends`.
- services — user units, enabled+started IN ORDER by
  `make services-check`.

## Makefile targets (verified 2026-11-06)

- `make help` — the recipe listing. **Formatting doctrine**: ONE
  recipe per line (never bunch aliases like `all/stow/wm/restow`),
  wrapped description continuations indent TWO MORE spaces than the
  command column, ≤80 columns, knobs listed separately.
- `make depends` — manifest-scoped submodule sync + `--init --remote`
  update to each tracked branch tip (system.depends is the source of
  truth: only configured paths are chased) + the on-deploy bootstrap
  build.
- `make bootstrap` — depends + `bun` + `rustup` + `trust` + the FULL
  `on-deploy depends --install` walk (the system manifest's scope). The
  walk IS the deploy of every submodule artifact.
- `make bun` / `make rustup` — ensure a toolchain: `--check` query
  FIRST; the sudo pre-flight (`make sudo`) runs only when an install
  is actually needed (headless runs with both toolchains present pass
  without sudo). Force re-checks: `FORCE=1`.
- `make trust` — bun postinstall policy steps (via the herbstutil
  adapter).
- `make toolchain` — depends + both toolchain verbs (each --check
  first).
- `make configure` — **the ONLY credentials interaction point** and
  the reconfiguration gate: the on-deploy configure TUI on a tty;
  headless requires `FORCE=1` (applies the recorded config) and
  otherwise exits 2 loudly.
- `make on-deploy` — ALWAYS rebuilds the binary from the checkout,
  then stows the `depends` + `on-deploy` packages.
- `make install` — on-deploy + configure gate + `preserve` +
  `packages install $(WM_PACKAGES)` + status. The safe headless
  deploy: `make bootstrap toolchain install YES=1` (there is no
  `make deps` — the walk lives in bootstrap).
- `make add-packages` — the wm-manifest binary walk: verify every
  binary, install the MISSING ones through the `<target>.deploy`
  protocol (`on-deploy install`; `YES=1` = no confirmations; the sudo
  grant still needs a tty). This is the recipe to hand the user when
  a wm-manifest binary is missing.
- `make all` / `stow` / `wm` / `restow` — the same recipe: restow the
  `WM_PACKAGES` stack (one line each in `make help`; no alias
  bunching).
- `make stow-<pkg>` / `unstow-<pkg>` / `depends-<pkg>` — ONE package
  through on-deploy (`depends-<pkg>` honors toolchain checks loudly).
- `make unstow` / `clean` — drop the WM_PACKAGES links.
- `make update` — SYNC-AND-DEPLOY (2026-12): the sync phase is PLAIN
  GIT (fetch + the mainline fast-forward; a leftover working branch
  rebases onto origin/main) — NO contribute, NO pins, NEVER a commit:
  committing is the operator's direct request. The state is ALWAYS
  checked against origin's latest; when anything moved, the submodule
  sync (depends — every configured submodule chases its tracked branch
  tip) + the FULL build+install run automatically (chaining
  `make update install` stays safe; install re-runs idempotently); a
  no-op update still runs the submodule sync and skips install.
- `make commit` — a thin delegate (`depends/.local/bin/dots-commit` →
  `on-deploy contribute`): the workflow is IMPLEMENTED in on-deploy's
  source (`src/commands/contribute.ts` + the presentation adapter
  `src/lib/commitUI.ts`) — the bash file holds NO UI (doctrine: the UI
  is never in a scripting language; adaptor/framework additions go to
  on-deploy's source repo). Flow: fetch + REPORT (local changes,
  ahead/behind divergence, submodule state), commit local work onto
  its own branch, sync with origin (rebase) — BRANCHING IS EXCEPTIONAL:
  a `contribute/<timestamp>` side branch is created ONLY when the
  rebase would conflict, the branch syncs clean, and the conflicts are
  INDICATED for by-hand resolution — then publish (auto on --yes /
  headless; confirmed on a tty). No park/fold staging branches exist
  in the repo structure. `--report` shows the state and changes
  nothing.
- **AGENTS rule — origin-sync routing (2026-11-28)**: synchronisation
  with origin is PLAIN GIT everywhere — `git add`/`git commit`/`git
  push`/`git pull` against each repo's `main`, dots and submodules
  alike, in lockstep/partwise. The `make commit` / on-deploy
  contribute walk is DEPRECATED (it parked divergent work on
  contribute/<ts> side branches and left repos unreconciled); a
  replacement automatic contributing workflow is planned — until it
  exists, do not route through it.
- **AGENTS rule — declarative arguments (herbctl)**: every verb declares
  its parameters as data at the top of its source file (the ARGS specs —
  the single source of truth); resolution is the shared layer
  `lib/args.ts` (pure, string-level, tested). Tail positionals name
  things, switches select exclusive behavior. An omitted REQUIRED
  argument prompts — themed rofi input query first (input.rasi), then an
  urgent focus-stealing terminal; both refused → the command FAILS with
  `argument <a> is required for <verb subverb>` on stderr and exit 2 —
  the detectable shape for automation: the orchestrator sets
  `HERBCTL_NO_PROMPT=1` (or `--no-prompt`) and parses that reason to
  display the quick documentation. Never hand-parse optional inputs in
  a verb body.
- **AGENTS rule — submodule sources**: whenever working with the
  sources of a dots submodule, run `make update` (to update to the
  latest) and `make stow` (to deploy the latest) after the changes —
  the stowed binaries are only as fresh as the last `make stow`.
- `make force-upgrade` — fetch + ff + submodule re-anchor + healing
  clean + rebuild + configure gate + stow.
- `make livereload` — check gate (LOUD on missing wm-manifest
  binaries) + restow the unit packages + daemon-reload + per-unit
  reload (`herbstclient reload` keeps the WM binary).
- `make status` — on-deploy check + services status + the
  credentials reminder.
- `make services-check` — daemon-reload + `enable --now --no-block`
  in the services manifest's order. `services-start`/`services-stop`/
  `restart` — interactive-confirm; non-interactive requires `YES=1`.
  **Never restart user services casually** (kills the WM session).
- Knobs: `FORCE=1` (redeploy / non-interactive fail-safe), `YES=1`
  (bypass confirmations), `DRY=1`, `M=` (explicit method),
  `TIMEOUT=<s>` (caps EACH on-deploy sub-invocation — the agentic-run
  knob; never the overall recipe).

## The per-package depends Makefile scheme

`on-deploy depends` drives every stow package shipping
`.local/share/depends/<pkg>/Makefile` (the uniform layout, the
2026-11 resplit). Standard
rules: `toolchain`, `build`, `link`, `install`, `uninstall`,
`status`; a `metadata` contract (five bare `key=value` echoes) is
consumed by `on-deploy managed <pkg>` — the router owns ALL
method/branching logic. Artifacts land in `dots/<pkg>/.local/bin/`
(gitignored build products; stow ships them). Knobs: `FORCE=1`,
`DRY=1`, `M=`.

**Freshness guards** (2026-11): the expensive package steps skip when
up to date — `herbctl`/`polyframes` `compile` (standalone recompiles,
~120–133 MB) compare `dist/<artifact>` against `src/` + `package.json`
+ `bunli.config.ts`; `polyframes` `bun-hooks` skips when
`node_modules/bun/bin/bun.exe` already exists; `herbstutil` `link-src`
skips the global `bun add -g` when the globally installed version
matches the checkout's; the `depends` bootstrap build skips when the
on-deploy artifact is fresher than the checkout (a pull updates source
mtimes, so pulled changes still land a fresh binary). `FORCE=1` forces
every one of them. bun.lock is deliberately excluded from the
freshness sets (bun install touches its mtime on no-change runs).
Wall-clock effect: `make install` 35.7 s → 10.3 s, `make status`
13.3 s → 3.1 s.

## Deployment doctrine

- **Every deployed artifact is deployed from inside the repo via
  stowing of one package — never raw into the user's profile.**
  Generated artifacts live INSIDE their package (gitignored, like the
  `.local/bin` builds) and stow publishes the link. Example:
  `~/.my-credentials-env` → `dots/shell/.my-credentials-env`.
- **`.local/bin` membership**: a deployed script must be WIRED
  (referenced by a config, unit, autostart, or another script) or an
  actively used manual tool. Orphans get removed (2026-11-06 purge:
  `dekineify`, the `check-msi-dirs` machinery — script, maintenance
  script, and its service file — the `check-mail` flow: `check-mail.sh`,
  `read-mail.sh`, `show-mail`, `test-stack-notify`,
  `test-urgent-notification`, `hlwm_launch`/`hlwm_cwds_dump`, and the
  deploy helpers `on.deploy` + `deploy-menu` — zero callers; the
  firefox wrapper became runtime-conditional in `dots/wsl`, so the
  stow-time prune/relink hook died with deploy-menu). **Keep** all
  remaining `hc_*` (the `$Mod-c` menu lists every PATH `hc_*`; the
  geometry shims `hc_center`/`hc_fit_to`/`hc_resize`/`hc_tile` and
  the migrated machines `hc_focus`/`hc_floatx`/`hc_zoom`/
  `hc_minimize`/`hc_split-launch`/`hc_dispose` were REMOVED
  2026-11-13 — their single implementations live in herbctl; the
  kept `hc_*` are either distinct machines (`hc_show`, `hc_move`,
  `hc_bounce`, the maximize/unmaximize family) or live consumers'
  plumbing (the `hc_get-*` introspection family behind polybar's
  `polywins.sh`)) and `green`/`yellow`
  (used liberally in user scripting).
- **Credentials** (2026-11, final): `make configure` is the ONLY
  point credentials may be interacted with. `~/.my-credentials` (name
  line 1, email line 2) is tracked ON PURPOSE — never re-add it to
  `.gitignore`. The env artifact `dots/shell/.my-credentials-env` is
  gitignored, written by the configure flow, stow-deployed to
  `$HOME`. git config is applied INLINE by that flow. There are NO
  standalone credential bins (`configure-credentials`,
  `load-credentials` were deleted) and NO `make credentials` recipe —
  never re-create either. **Loading happens ONLY in the shell
  extensions at shell start**: `~/.shellx.rc` (sourced by
  `.bashrcx`→bash and `.zshrc`→zsh) reads `~/.my-credentials`
  directly and exports `GIT_AUTHOR_*`/`GIT_COMMITTER_*`.

## Mail accounts (himalaya + oama)

The mail stack is `himalaya` (CLI) + `oama` (OAuth credential
manager). NO passwords exist anywhere in the mail configuration:
every account authenticates through OAuth2 and himalaya resolves its
tokens at runtime via oama's `access <email>` command (oama renews
them automatically in the background).

- **Accounts** (in `.config/himalaya/config.toml`): `akinevz-gmail`
  (default), `kirilos-gmail` — both the `gmail` backend; and
  `akinevz-outlook` — the `msgraph` backend.
- **Secrets**: oama stores the OAuth grants GPG-encrypted in
  `~/.local/state/oama/<email>.oama` (0600). The GPG key is a
  dedicated passphrase-less key (`oama-store <oama@localhost>`) so
  the background renewal stays non-interactive; it is runtime
  exposure equivalent to what the running himalaya could read.
  NEVER track, print, or log token material.
- **Client IDs**: oama's `.config/oama/config.yaml` uses Thunderbird's
  PUBLIC built-in application registrations (from comm-central
  `mailnews/base/src/OAuth2Providers.sys.mjs`) — safe to track.
- **Logging an account in** (the interactive part, the only browser
  step): `oama authorize google <email>` (localhost redirect flow) or
  `oama authorize microsoft <email> --device` (device code flow).
  The user signs in and approves the "Thunderbird" application in
  their browser; oama saves the encrypted grant. Token renewal is
  then fully automatic.
- **Adding an account**: authorize it through oama (above), add an
  `[accounts.<name>]` block (with the matching `gmail`/`msgraph`
  backend table and `auth.token.command = ["oama", "access",
  "<email>"]`) to the himalaya config, restow the `himalaya` package.
- The per-package method records (HIMALAYA=source, OAMA=source in
  `doftiles.conf`) deploy through `on-deploy managed <pkg> install`.

## Services / WM runtime model

- `check-x-server.service` (`shell` package) runs FIRST and is the
  only place that resolves the X server: `on-deploy detect-server
  --persist-to-systemd` sets `DISPLAY` in the systemd user manager
  environment. Every WM unit is `After=`/`Requires=` it (not
  transitive — each names it).
- Provided names: providers declare `[Install] Alias=` (check-x-server
  and xvfb both `Alias=x-server.service`; herbst
  `Alias=x-window-manager.service`). Enable exactly ONE provider;
  consumers require the symbolic name. Never `systemctl --user
  reenable` stow-linked units (disable deletes a linked unit file
  symlink — that destroyed stow links once already).
- `compton.service` is `After=`/`BindsTo=` herbst.
- After changing anything under a unit: restow the package +
  `systemctl --user daemon-reload`.
- The xrdp FEATURE (provisioner-managed, no stow package) attaches
  RDP to the x11vnc framebuffer on port 3390.

## Headless / non-interactive mode

- The deploy chain is headless with `YES=1`:
  `make bootstrap toolchain install YES=1` (or
  `make update install YES=1`).
- Toolchain recipes query `--check` first — an installed toolchain is
  a cheap no-op, no sudo consulted.
- Anything shelling through sudo (system packages) needs passwordless
  sudo or an interactive TTY — inherent, fails loudly, never hangs.
- **Interactive sudo from the agent**: when a step needs root and the
  session is headless, spawn an interactive terminal in the repo
  (`launch_alacritty --urgent --bind -d ~/dots`;
  see the spawn-directory skill — `--bind` chains an `hc bring` so
  the user's focus lands in the terminal immediately) and ask the
  user to run the MAKE RECIPE that implements the step — `sudo make
  <recipe>` (e.g. `sudo make bootstrap` for missing toolchains, `make
  add-packages` for missing wm-manifest binaries) — NEVER the raw
  system-level command. The recipe owns the flow (pre-flight grant,
  package resolution through the `<target>.deploy` protocol,
  verification);
  asking for the raw command bypasses the machinery the repo
  documents.
- TUI/session gates: `make configure` is tty-only without `FORCE=1`.

## The development repo — ~/development (NOT a dots package)

The personal/workspace repo `~/development` (its own git remote,
`github.com/akinevz2/development`, synced independently) is reachable
from dots scope via the gitignored `dots/development` symlink. It is
NOT stowed, NOT tracked by dots git, and never enters any deploy flow
— its 3.9 GB tree stays out of every dots update/stow walk by design.

- **`system/{herbctl,polyframes,herbstutil,on-deploy,polytags}` are
  SYMLINKS into the dots submodules**
  (`~/development/system/<pkg>` → `~/dots/<pkg>/.local/share/<pkg>` —
  gitignored in depot, whose own submodule gitlinks were retired
  2026-11). ONE working tree per project: the dots checkout IS the
  development checkout — edits land in exactly what `make stow`
  deploys, and `publish-dots.sh`'s review/publish sessions open in it
  (the npm-tagspace convention). No second checkout exists to diverge.

- **Project-level opencode config** (2026-11): the MCP servers live in
  `~/development/opencode.json` — PROJECT scope, migrated OUT of the
  global `~/.config/opencode/opencode.jsonc` (which now holds NO `mcp`
  section). The servers reference dots-deployed wrapper binaries
  (`~/.local/bin/{github,notion,job-search}-mcp-wrapper`), so the DOTS
  side owns the wiring: the canonical copy is tracked at
  `dots/opencode/.local/share/depends/opencode/opencode-project.json`,
  and the opencode adapter's `project-config` rung (a prerequisite of
  `install`) stamps it idempotently into the dev repo — one-way
  (dots → development), fail-soft when `~/development` is absent.
  NEVER hand-edit `~/development/opencode.json` expecting it to stick:
  edit the canonical copy and re-run the rule (or `make install`). The
  dev repo tracks the file in ITS own history — dots only stamps it.

- When a dots-scope task points into `~/development`, edit there
  directly (the opencode permission config allows `~/development/**`)
  and follow that repo's OWN AGENTS.md for its conventions.
- The dots submodule sources live under `dots/<pkg>/.local/share/…`,
  NOT under `~/development/system/…` — never confuse the two checkouts.
- Working branch: `main` (2026-11-28, lockstep doctrine — machines
  commit to main directly and push; no promote step, no leader
  machine, no per-machine working branches).

## Quirks and conventions

0. **opencode-pty daemon leaks zombies** (2026-11-22): the pty daemon
   behind an opencode session never reaps the children it spawns, so
   every agent tool call leaves one `[defunct]` process (bash/git/sed
   … — PPID = the `opencode-pty daemon` PID). Nothing in this repo
   spawns them (the recurring spawners — `hc_maximize-daemon`,
   `polywins.sh`, the rofi applet loops — all reap correctly). MONITOR
   the count across sessions: `ps -eo stat,ppid | awk '$2==<pty-pid>
   && $1 ~ /Z/' | wc -l`. Harmless but unbounded; a restart of the
   daemon clears them (it is respawned by `opencode serve`). If the
   count balloons, file it upstream to opencode.

1. **DISPLAY comes from the manager env** (check-x-server persists
   it). Never hardcode `Environment=DISPLAY=` in a unit. Fallback
   convention when unavoidable: `localhost:0.0` — never
   `127.0.0.1:0`.
2. **Software GL is WSL-only**: `LIBGL_ALWAYS_*` live inside the
   `WS*` block of `exports`.
3. **`BROWSER="firefox"` is intentionally unqualified** — it resolves
   to the `wsl` package's runtime-conditional wrapper: Windows Firefox
   via the interop mount when present, native fallback otherwise.
   `$BROWSER` alone is not enough: `xdg-mime default firefox.desktop
   x-scheme-handler/http x-scheme-handler/https text/html` wires the
   associations. `xdg-settings` refuses to run while `$BROWSER` is
   exported.
4. **Files end with a trailing newline** (normalized 2026-10). Keep
   it in new files.
5. **`herbstluftwm/.config/opencode/opencode.jsonc`-style local
   provider configs**: no `temperature`/`top_p` keys for the local
   Ollama provider. Where `opencode.json` is a symlink to
   `opencode.jsonc`, edit the `.jsonc` only.
6. **herbst autostart uses `hsetroot`** (not `xsetroot`) for the
   background.
7. **Avoid `awk` in shell scripts** (three past bugs). Prototype
   complex string manipulation in Node first; in scripts use only
   `cut`, `grep -F`, `printf`, and remember `read` strips
   IFS-whitespace (normalize empty first fields or use `\x01`
   separators).
8. **Rofi dmenu gotchas**: icon placeholders need `element-icon {
   size: 0; }`; pango markup is unreliable in dmenu mode (use plain
   prefixes like `->`).
9. **herbstutil is a real global npm package** (used by polyframes
   and the screencast plugin). bun's trust policy may block
   postinstalls: `bun pm trust -g herbstutil bun`.
10. **Submodules track their upstream branches** (.gitmodules, 2026-11):
    each submodule declares `branch = main`, so
    `git submodule update --remote` follows the upstream branch rather
    than a frozen SHA. `make update` still fast-forwards only when
    upstream advanced; nested assets stay untouched by routine
    flows unless deliberately bumped.
11. **polyframes owns the rofi menus** (`tags`, `hidden`, `windows`,
    `launch`, `switcher-menu`, `window-menu` subcommands — the WM
    geometry verbs migrated to herbctl in 2026-11). `hc_tile`/
    `hc_center` remain two-line shims — dots-side SCRIPTS still call
    them (`hc_unmaximize` → `hc_tile`; herbctl's zoom delegates the
    maximize/restore record-keeping to `hc_maximize`/`hc_unmaximize`);
    no KEYBIND does — the autostart calls herbctl verbs directly.
12. **`herbctl once` = typed one-shot `hc rule once`**; at least
    one criterion required. bunli parses flag-like tokens even after
    `--` — commands with flags go through `--cmd '<string>'` or a
    wrapper file.
13. **No Python in this repo** (the last one was deleted 2026-10).
14. **Submodule versioning — don't burn the minor on small patches**
    (herbctl, polyframes, herbstutil, on-deploy; 2026-11): semver with
    segments read as `0.x.0` = minor, `0.0.x` = patch. Minor bumps
    (`v1.5.0`) are for real features/new verbs; small patches and
    behavior tweaks bump the PATCH segment (`v1.4.1` style). Burning a
    minor per patch churns releases for nothing (v1.5.0 + v1.6.0 both
    went out on same-day tweaks — kept, not reverted; the doctrine
    applies going forward).
    **After ANY bugfix/feature in a submodule source** (terminal.ts,
    verbs, …): open the user a terminal in the submodule directory on
    the `npm` tagspace — `launch_alacritty --urgent -t npm -d
    <submodule dir>` (see the spawn-directory skill) — so they can
    decide the revision/minor bump and run `npm publish` when ready.
    Never bump or publish on the user's behalf, the decision is
    theirs.
15. **`make update` is headless out of the box**; the TUI/session
    gates are the only real tty assumptions. The pull fast-forwards
    mainline (a user branch, when one exists, is rebased onto
    origin/main — see Manifests; with manifests on mainline no branch
    is involved).
16. **herbstutil vs herbstclient — pick by read SHAPE** (2026-11-25):
    LIST/SUBTREE reads (`attr clients.`, `attr theme.floating.`,
    dump-style walks where several values come from one node) go
    through HERBSTUTIL's typed attr tree (herbctl `lib/hc.ts`:
    `attrTree`/`listClients` — herbstutil's `parseAttr` does the
    parsing; polyframes `lib/hlwmJson.ts` is the same doctrine).
    SINGLE-VALUE reads (`attr tags.focus.name`, one leaf) call
    HERBSTCLIENT directly (`hc("attr", path)` / `attrValue`) — no
    tree/dump round trips for one number. Never hardcode WM-reported
    values (theme sizes, geometries) as literals: read the leaf at
    runtime, fail-soft to 0.
17. **Live (real-session) tests — the probe-tag pattern** (2026-11-25):
    tests that exercise real WM positioning/spawning (herbctl
    `tests/live.test.ts`) are OPTIONAL — skipped unless
    `HERBCTL_LIVE_TESTS=1`, and never run in the default `bun test`.
    The doctrine when you add more:
    - Do the work on a throwaway PROBE TAG (`add` → `use` →
      `merge_tag` away in afterAll ONLY — on this hlwm build the
      verb is `merge_tag`, not `merge`, and it REFUSES to merge the
      VIEWED tag; a merge in an afterEach was the bug that dragged
      the orchestrator back onto the user's tag every test), with
      the starting tag name captured first and RESTORED once.
    - The orchestrator is BROUGHT OVER and FLOATS over the
      experiment (lib/orchestrate.ts `floatOrchestrator`): no tiling
      slot → no layout jitter, and clicking it takes the float layer
      — the user's pause affordance. This hlwm's `jumpto` FOLLOWS a
      window to its own tag; bringing a window OVER is focus →
      `move <tag>` → `use` (the `bringToTag` procedure).
    - LOSS of the orchestrator has FOUR STATES, asserted
      EVENT-DRIVEN ONLY (the `herbstclient -i` daemon; NO polling,
      NO periodic staleness checks): STALENESS (the recorded wid's
      title no longer matches the session's — every tool call
      REFUSES until a fresh grab), DEATH (window closed → the
      daemon exits, no lock held past the turn), ABANDONMENT (alive,
      not on the focused tag), DROP (alive, on tag, unfocused).
      Each loss opens the TRANSIENT notification (session-keyed
      replace-id — parallel sessions don't fight); regain dismisses
      it; the click re-focuses + interrupts (orchestrate reset);
      the emergency's action respawns the session ONCE via `herbctl
      terminal` in the directory OPENCODE's API reports. The daemon
      ARMS ON EVERY USER MESSAGE (the plugin's event hook) — the
      wid is re-validated every turn; focus is authoritative only
      on the first tool call of a turn.
    - MEASURE, don't assume: read back hlwm attrs AND X ground truth
      (xwininfo) and assert on the numbers (containment, size
      deltas, rule-fired checks).
18. **Never `rm -rf` a stow-folded path — resolve the symlink FIRST**
    (2026-11-28): before deleting or overwriting anything under
    `~/.themes`, `~/.config`, `~/.local`, check whether the path (or
    an ANCESTOR of it) is a stow fold-symlink into the repo
    (`readlink -f` on the path AND on each parent component). A
    `rm -rf` through a fold deletes the REPO-SIDE source, not a
    deployed copy. To "nuke and redeploy" a package: use the stow
    machinery itself — `make unstow-<pkg>` (drops the links), remove
    leftovers IN THE REPO, then `make stow-<pkg>`. Same discipline
    for any destructive verb on a `$HOME` path: the resolution rule
    in "How stow linking works" cuts BOTH ways — edits and deletions
    land in the repo, too.
19. **New packages must be committed the moment they deploy**
    (2026-11-28): a stow package with no git history (e.g.
    `system-theme`, lost and only recoverable via the opencode
    snapshot cache) is a deploy of unversioned data. After creating
    a package's files — and again after any material edit — commit
    them (force-add where the pattern is gitignored, like the
    manifests). Do not consider a package "installed" until `git
    status` is clean with respect to it.

## Quick verification workflow

```sh
cd ~/dots
make install YES=1       # full non-interactive deploy
make sudo update install YES=1  # live re-install: grant first, pull, deploy
make livereload          # optional: restow units + herbstclient reload (the
                         # WM binary is NEVER restarted by this path)
make status              # check + services + credentials reminder
make services-check      # daemon-reload + enable --now (ordered)
journalctl --user -u herbst.service -u compton.service -b --since "2 min ago" --no-pager
```

The LIVE-SYSTEM re-install candidate is `make sudo update install
YES=1`: the `sudo` target collects the root grant UPFRONT (a clean
TTY, before anything runs), `update` pulls (the plain mainline
fast-forward; a user branch, when one exists, is rebased onto
origin/main), and
`install YES=1` deploys headless — the batched binary walk, preserve,
packages, status, with the configure gate applying the recorded
config instead of opening the menu. The upfront grant is what makes
it the most likely candidate to succeed on a live system: the
mid-flight sudo prompts (the requirement walk's system packages, e.g.
batcat→apt bat) are exactly what a headless or busy terminal cannot
answer. Follow with `make livereload` when the units or the herbst
config changed: it restows the unit packages, daemon-reloads, and
`herbstclient reload`s — the WM binary itself is never restarted
(only `make force-upgrade` may do that).

Known journal noise: polybar tray deprecation warnings and arandr
`gdk_atom_intern` assertion failures (upstream GTK quirk).
