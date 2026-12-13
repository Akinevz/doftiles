# dots-reference — full repository reference

Load this skill when you need the complete package table, Makefile
target details, manifest mechanics, deployment doctrine, services
model, mail accounts, development repo layout, quirks, or the
verification workflow.

## Stow package layout

| Package | Contents |
| ------- | -------- |
| `herbstluftwm` | THE single herbst stack package: WM bootstrap (`autostart` — keybinds call herbctl verbs directly), theme (`theme`, `theme.d/titles.theme`, `reload_theme`, `winbarctl`), the kept `hc_*` toolset (notification/reminder/palette helpers; geometry shims `hc_center`/`hc_tile` stay for script callers), `dunstify-{callback,input}`, `pause`, `launch_alacritty`, `hc_send-error(-daemon)`, `.config/{alacritty,herbstluftwm,opencode,rofi,systemd}` and `rofi_hc_context` |
| `compton` | `.config/compton` (picom-adjacent compositor config + rofi context menu), unit |
| `dunst` | `.config/{dunst,systemd}` (`dunstrc`, `dunst.service`), legacy `.local/share/dunst/Makefile` hook |
| `polybar` | `.config/polybar` (config.ini + polybar.sh + polywins.sh), `.local/bin/{polyctl,ewmh_labels}`, `.local/share/polybar/Makefile` (bar control) |
| `shell` | `.bashrcx`, `.profile`, `.aliases`, `.exports`, `.zshrc`, `.shellx.rc` (THE shell extension — see credentials doctrine), `.vim`, `.taskrc`, `.my-credentials`, `Makefile`, `.config/{aliases,exports,mimeapps.list,systemd}` (incl. `check-x-server.service`), `.local/bin/` (install/ hooks, `check-wsl`, `got`, `green`, `yellow`), `.local/share/applications/` |
| `wsl` | WSL-interop metapackage: `.local/bin/firefox` (runtime-conditional browser launcher). **NOT in stows manifest**: machines opt in with `make stow-wsl` |
| `agents` | `.local/bin/{github-mcp-wrapper,opencode-remote,opencode-remote-add}` (manual user tools) |
| `opencode` | `.config/opencode` — OpenCode config (the `opencode-screencast` plugin is vendored as plain files; `opencode.jsonc` loads it via `./opencode-screencast` — moving it breaks plugin loading. The plugin is the **orchestrator**). REGISTRY METApackage: `@opencode/cli` deploys through the bun global. PROJECT-LEVEL CONFIGS: MCP servers migrated OUT of global `opencode.jsonc` into `~/development/opencode.json` — the adapter's `project-config` rung maintains it |
| `poolside` | `.config/poolside` — poolside assistant config |
| `depends` | deploy machinery: `.local/bin/install/{ubuntu.deploy,manjaro.deploy}` (LIVE machinery), `.config/doftiles.conf`. Hosts the on-deploy bootstrap build |
| `on-deploy` | submodule checkout `.local/share/on-deploy` + built binary `.local/bin/on-deploy` |
| `herbctl` | submodule checkout + artifact (same shape) |
| `herbstutil` | submodule checkout; deploys through bun GLOBAL install (registry package) |
| `polyframes` | submodule checkout + artifact (rofi menus, tile/center live as subcommands) |
| `bat` | pkg-only adapter: deploys bat through apt (package `bat`, binary `batcat`) |
| `novnc`, `xvfb`, `x11vnc`, `xrdp` | individually deployable service packages (commented out of stows manifest) |
| `himalaya` | email CLI: prebuilt-release adapter, TRACKED config `.config/himalaya/config.toml`, skill `.config/opencode/skills/himalaya/SKILL.md` |
| `oama` | OAuth credential manager behind himalaya: prebuilt-release adapter, TRACKED `.config/oama/config.yaml` |
| `podman` | OPT-IN container wrapper: `.local/bin/{podman,docker}` (one script, two names). OPPORTUNISTIC Windows-side build: when the machine is WSL and the Windows host's `podman.exe` is reachable, `build` runs there and the image is copied back into the distro (`save \| load`); otherwise the build is local. Runs are always local, so bind mounts work — and under rootless podman they get `--userns=keep-id`, so files a container writes into a mount belong to the host user. Skill `.config/opencode/skills/containers-on-podman/SKILL.md`. **NOT in stows manifest**: the podman BINARY is a `wm.depends` requirement (apt walk, every machine), but the PACKAGE deploys only where it was opted in (`make stow-podman`) and is never re-deployed elsewhere until the deploy profiles exist (see AGENTS.md "Revisit") |

Repo-level files — `Makefile`, `README.md`, `AGENTS.md`, the manifests
(`*.depends` — tracked via force-add) — are **not stowed**. `docs/`
holds misc analysis; also not stowed.

## Manifests — one file each, tracked via force-add

Every manifest is ONE file (stows, wm, system, services):
`<name>.depends`. The pattern is gitignored; commits carry it:

- **Mainline manifests** (default since 2026-11-13): edit and
  force-add commit ON `main` (`git add -f <name>.depends`).
- **User personalization — the user branch** (OPTIONAL): a machine
  with PRIVATE deltas lives on a branch named after its unix username
  (`id -un`). `configure` creates the branch on first personalization.
- **Publishing — lockstep/partwise (2026-11-28)**: every repo advances
  its OWN `main` directly. No promote step, no leader machine. Working
  branches are SHORT-LIVED.
- **The update flow**: `make update` fetches, then mainline
  fast-forward (or rebase on a leftover working branch).
- **Two receive flows (2026-12)**: `make update` = SNAPSHOT (recorded
  gitlinks; self-heals GITLINK DRIFT — checkouts sitting off their
  pins with no local work — and gates its build+stow to the ANCHOR
  checkout, `doftiles.conf` DOTS). `make ff-to-development` =
  BLEEDING EDGE (branch tips, commits local changes, never pushes;
  touches moved submodule sources so the mtime freshness guards see
  plumbing moves).

Layer contents:
- stows — package list; `WM_PACKAGES` walks it
- wm — line 1: required binaries; line 2: deployment session; last: deploy target
- system — submodule manifest: `<pkg> <path>…`; comment lines of the
  form `#<binary>[@<target>] @<package>` override the package installed
  for a binary (on-deploy applies them before the `<target>.deploy`
  search; `make rigor` checks their shape).
- Manifests are handcrafted configuration: `configure` edits content
  lines in place and never drops a comment, a blank line or the
  operator's ordering; an unchanged confirm leaves the file untouched.
- services — user units, enabled+started in order

## Makefile targets (full reference)

- `make help` — recipe listing. ONE recipe per line, ≤80 columns.
- `make depends` — manifest-scoped submodule sync + `--init --remote` + on-deploy bootstrap build.
- `make bootstrap` — depends + `bun` + `rustup` + `trust` + full `on-deploy depends --install` walk.
- `make bun` / `make rustup` — ensure a toolchain (`--check` first; sudo only when needed). `FORCE=1` re-checks.
- `make trust` — bun postinstall policy steps.
- `make toolchain` — depends + both toolchain verbs.
- `make configure` — the ONLY credentials interaction point. tty-only without `FORCE=1`.
- `make on-deploy` — ALWAYS rebuilds the binary, then stows `depends` + `on-deploy`.
- `make install` — on-deploy + configure gate + preserve + packages install + status. Safe headless: `make bootstrap toolchain install YES=1`.
- `make add-packages` — wm-manifest binary walk: verify + install missing (`YES=1` = no confirmations).
- `make all` / `stow` / `wm` / `restow` — same recipe: restow WM_PACKAGES.
- `make stow-<pkg>` / `unstow-<pkg>` / `depends-<pkg>` — single package through on-deploy (`stow-<pkg> FORCE=1` runs the package adapter build first — stow alone only relinks).
- `make unstow` / `clean` — drop WM_PACKAGES links.
- `make update` — SYNC-AND-DEPLOY: plain git (fetch + ff), submodules to recorded gitlinks, full build+install if anything moved. GITLINK DRIFT (checkouts off their pins with no local work) self-heals; real dirt keeps the skip. The build+install run only in the ANCHOR checkout (`doftiles.conf` DOTS) — a mirror/worktree checkout snapshots and points there.
- `make re-anchor` — move every drifted submodule checkout onto its recorded pin; refuses a checkout carrying dirty files or unpushed commits (moving it would strand the work under the detached HEAD).
- `make ff-to-development` — developer receive flow: commits on user's behalf, moves submodules to branch tips, NEVER pushes. Sweep commit messages come from the describe prompt (DESCRIBE_RUN); the fixed "dots: local changes (ff-to-development)" text is the fallback (opencode missing/failing, DESCRIBE=0). `DEPLOY=0` skips build. Touches moved submodule sources (mtime guards cannot see plumbing moves — identical content keeps mtimes).
- `make commit` — DEPRECATED (see origin-sync routing rule).
- `make force-upgrade` — fetch + ff + submodule re-anchor + healing clean + rebuild + configure gate + stow.
- `make livereload` — check gate + restow units + daemon-reload + per-unit reload.
- `make status` — on-deploy check + services status + credentials reminder.
- `make services-check` — daemon-reload + `enable --now --no-block` in order; first it stops every user unit whose file is gone (a package unstowed from under it) — a unit `services.depends` lists is never stopped. `services-start`/`services-stop`/`restart` require `YES=1` non-interactively.
- `make unstow-<pkg>` — unstow, then stop the package's user units and drop their `.wants` links.

## The per-package depends Makefile scheme

`on-deploy depends` drives every package shipping
`.local/share/depends/<pkg>/Makefile`. Standard rules: `toolchain`,
`build`, `link`, `install`, `uninstall`, `status`; a `metadata`
contract consumed by `on-deploy managed <pkg>`. Artifacts land in
`dots/<pkg>/.local/bin/` (gitignored; stow ships them).

**Freshness guards**: expensive steps skip when up to date. `FORCE=1`
forces them all. Wall-clock: `make install` 35.7→10.3s, `make status`
13.3→3.1s. Caveat (2026-12-13): the guards are mtime-based — a
plumbing move (recorded-pin re-anchor, content-identical history
rewrite) keeps mtimes and reads "up to date" over stale content. The
receive flows touch moved checkouts' tracked sources after every
snapshot; a manual rewrite outside those flows needs `FORCE=1`.

## Deployment doctrine

- Every deployed artifact is deployed from inside the repo via stowing
  — never raw into `$HOME`.
- `.local/bin` membership: a script must be WIRED or an actively used
  manual tool. Orphans get removed.
- Credentials: `make configure` only. `~/.my-credentials` tracked ON
  PURPOSE. Loading happens ONLY in shell extensions at shell start.

## Mail accounts (himalaya + oama)

`himalaya` (CLI) + `oama` (OAuth credential manager). NO passwords:
OAuth2 everywhere, tokens via `oama access <email>`.

- Accounts: the identities live in the LIVE configs, which are
  GITIGNORED (the sanitary rule, 2026-12-11 — the repo never ingests
  email login identities); the tracked templates are
  `config.example.toml` / `muttrc.example` / `config.example.yaml`
  with placeholders. Read the live files locally for the account list.
- Secrets: GPG-encrypted in `~/.local/state/oama/`. NEVER track/print/log tokens.
- Client IDs: Thunderbird's PUBLIC registrations — safe to track.
- GPG: the oama store encrypts to the MACHINE'S OWN key fingerprint —
  key fingerprints are cryptography-sensitive configuration and stay
  in the gitignored live config too.
- Login: `oama authorize google <email>` or `oama authorize microsoft <email> --device`.
- Adding: authorize → add config block (live files only) → restow `himalaya`.

## Services / WM runtime model

- `check-x-server.service` runs FIRST, resolves the X server via
  `on-deploy detect-server --persist-to-systemd`. Every WM unit is
  `After=`/`Requires=` it.
- Provided names via `[Install] Alias=`. Enable exactly ONE provider.
  Never `systemctl --user reenable` stow-linked units.
- `compton.service` is `After=`/`BindsTo=` herbst.
- After unit changes: restow + `systemctl --user daemon-reload`.

## Headless / non-interactive mode

- Headless with `YES=1`: `make bootstrap toolchain install YES=1`.
- Toolchain recipes query `--check` first — no sudo if present.
- Interactive sudo from agent: spawn terminal, ask user to run the
  MAKE RECIPE — never the raw command.
- `make configure` is tty-only without `FORCE=1`.

## The development repo — ~/development

The personal/workspace repo (its own git remote, synced independently).
NOT stowed, NOT tracked by dots git, never enters any deploy flow.

- `system/{herbctl,polyframes,herbstutil,on-deploy,polytags}` are
  SYMLINKS into dots submodules. ONE working tree per project.
- Project-level opencode config: MCP servers in
  `~/development/opencode.json` — canonical copy at
  `dots/opencode/.local/share/depends/opencode/opencode-project.json`.
  NEVER hand-edit the dev repo copy.
- Dots submodule sources live under `dots/<pkg>/.local/share/…`, NOT
  under `~/development/system/…`.

## Machine keys (env.d) and how OpenCode gets them

- **Where keys live:** the `env.d` stow package (user branch only) holds this
  machine's dotenv secrets, one `*.env` file per service, deployed to
  `~/.local/share/exports.d/`. Its `README` lists the files. Live `*.env`
  files are NEVER tracked (a dedicated ignore rule); only the README and the
  `*.example` templates are. To add a key: copy the template, fill it in,
  confirm with `env-splat --list` (names only, never values).
- **Who reads them:** `env-splat` (the shell package) and the shell startup
  (`~/.shellx.rc`) load them into interactive shells.
- **How OpenCode gets them:** provider keys are written `{env:NAME}` in
  `opencode.jsonc` and resolved from the SERVER's environment. The background
  service is started without the shell startup files, so it does not inherit
  them; the `opencode-envd` plugin (`opencode/.config/opencode/opencode-envd`)
  reads the same `*.env` files when the server loads its plugins and sets
  every key that is not already set. After adding a key run `opencode reload`.
- **Rules for agents:** never print, copy or commit a key value; list names
  only (`env-splat --list`); never write a key into a tracked file — put it in
  `env.d/.local/share/exports.d/<service>.env`. Keys that a tool stores itself
  (`~/.aws`, `~/.git-credentials`, `~/.ssh`, `~/.gnupg`, the oama and opencode
  login stores) stay where the tool expects them. The git name and email and
  the Bedrock token are written by `make configure` into
  `~/.my-credentials-env`, which is also never tracked.

## Quirks and conventions

0. **opencode-pty daemon leaks zombies**: harmless but unbounded; restart daemon to clear.
1. **DISPLAY comes from the manager env**. Never hardcode `Environment=DISPLAY=`. Fallback: `localhost:0.0`.
2. **Software GL is WSL-only**: `LIBGL_ALWAYS_*` live inside `WS*` block of exports.
3. **`BROWSER="firefox"` is intentionally unqualified** — resolves to wsl package's runtime-conditional wrapper.
4. **Local provider configs**: no `temperature`/`top_p` for Ollama. Edit `.jsonc` only where symlinked.
5. **herbst autostart uses `hsetroot`** (not `xsetroot`).
6. **Rofi dmenu gotchas**: icon placeholders need `element-icon { size: 0; }`; pango markup unreliable in dmenu mode.
7. **herbstutil is a real global npm package**. Trust policy: `bun pm trust -g herbstutil bun`.
8. **Submodules track upstream branches** (.gitmodules `branch = main`). Routine flows use RECORDED commits; only `ff-to-development` follows branch tips. After any history rewrite, check the checkout sits on the pin and the version manifest survived.
9. **polyframes owns the rofi menus** (tags, hidden, windows, launch, switcher-menu, window-menu).
10. **`herbctl once`** = typed one-shot `hc rule once`; at least one criterion required. Use `--cmd '<string>'` for flag-like tokens.
11. **Submodule versioning**: don't burn the minor on small patches. Minor = real features; patch = tweaks. The bump RIDES the feature commit — a follow-up bump is the first thing a squash/clobber rewrite strips (polyframes 2026-12-13: the "dependencies" squash shipped v2.6.1 content under a 2.6.0 manifest).
12. **Live tests — probe-tag pattern**: `HERBCTL_LIVE_TESTS=1`; throwaway probe tag with `merge_tag` in afterAll only; orchestrator brought over and floated; loss has four event-driven states (staleness, death, abandonment, drop).
13. **Notifications go through `hc_notify`** (herbstluftwm package): dunstify while a dunst daemon runs, `/usr/bin/notify-send` otherwise; neither = a stderr note + exit 1. Scripts and the opencode screencast never call notify-send directly — the channel must not depend on one apt package.

## Quick verification workflow

```sh
cd ~/dots
make install YES=1
make sudo update install YES=1
make livereload
make status
make services-check
journalctl --user -u herbst.service -u compton.service -b --since "2 min ago" --no-pager
```

`make sudo update install YES=1` is the live-system re-install
candidate: upfront root grant, pull, headless deploy. Follow with
`make livereload` when units or herbst config changed.
