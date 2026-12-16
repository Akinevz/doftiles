# dots

> **Coming from an older deployment?** If you have been running an older
> checkout of `akinevz2/doftiles` with local modifications and don't have
> the current `make update`/`make rebuild` machinery, the manual rebase
> procedure below brings your checkout up to date while preserving every
> local change. Run these steps from `~/dots` (or wherever your clone
> lives):
>
> ```bash
> # 1. Record your current position — this is the commit your
> #    modifications sit on top of.
> git log --oneline -1          # note the hash; you'll see it again after the rebase
>
> # 2. Stash any uncommitted work (tracked files only — stow packages
> #    should have no untracked content; if they do, stage or gitignore
> #    it first).
> git stash push -m "local changes before rebase"
>
> # 3. Fetch the current tip of main.
> git fetch origin
>
> # 4. If you are on main, create a working branch so the rebase has
> #    somewhere to land.  Skip this if you already have a user branch.
> git checkout -b "$(id -un)" main    # creates e.g. `kine` from main
>
> # 5. Rebase your branch onto the current origin/main.  Every commit
> #    you made since your last common ancestor is replayed on top of
> #    the latest published state.
> git rebase origin/main
> #    → if a conflict appears: resolve it, `git add <files>`,
> #      `git rebase --continue`.  Repeat until clean.
>
> # 6. Move every submodule to its latest published commit and reattach
> #    the branches.
> git submodule update --init --remote
> git submodule foreach 'b=$(git config -f .gitmodules --get submodule."$displaypath".branch 2>/dev/null); [ -n "$b" ] || b=main; git checkout -q -B "$b" 2>/dev/null; true'
>
> # 7. Inside each submodule that carries your own modifications, replay
> #    them the same way.
> git submodule foreach '
>   if [ -n "$(git stash list)" ] || [ -n "$(git log --branches --not --remotes --oneline | head -1)" ]; then
>     b=$(git config -f .gitmodules --get submodule."$displaypath".branch 2>/dev/null);
>     [ -n "$b" ] || b=main;
>     git fetch origin;
>     git rebase "origin/$b" || {
>       echo "CONFLICT in $sm_path — resolve, git rebase --continue, then re-run"; exit 1; };
>   fi; true'
>
> # 8. Pop the stash.
> git stash pop                 # skip if step 2 stashed nothing
>
> # 9. Bootstrap the deployment machinery from the fresh checkout.
> make depends                  # sync + build on-deploy
> make rebuild                  # full pipeline: build + install + stow
> ```
>
> After step 9 the system is at the current tip of every repo with your
> modifications replayed on top.  From here, `make update` syncs,
> `make rebuild` builds and deploys, and `make ff-to-development`
> commits + pushes your staged changes through the user-branch workflow.

## Maintaining your own dots

The day-to-day workflow is three commands: `update` pulls,
`ff-to-development` publishes, and `rebuild` does everything.

### Publishing changes — `make ff-to-development`

Stage the files you want to publish with `git add`, then run:

```bash
cd ~/dots
git add -u                    # or targeted: git add Makefile herbctl/...
make ff-to-development        # commit, sync, rebase, push, merge to main
```

The flow, step by step:

1. **Preflight** — refuses if any files are untracked or unstaged.  Stage
   everything or gitignore it first.
2. **Branch** — on `main`, creates/switches to the user branch (`id -un`,
   e.g. `kine`), tracking `origin/main`.
3. **Commit submodules** — for each submodule with staged changes, generates
   a commit message via `make describe` (opencode) and commits.  A describe
   failure **aborts** — there is no automatic fallback message.
4. **Commit dots** — same describe + commit for the dots repo.  The
   submodule gitlinks ride this commit.
5. **Sync** — runs `make update` (fetch + fast-forward + submodules to
   latest).  The working tree is clean because we just committed.
6. **Rebase** — each submodule onto its `origin/<branch>`, then the user
   branch onto `origin/main`.
7. **If NOT clean** — bail.  Stage the remaining changes and re-run.
8. **If clean** — push submodules, push dots, checkout `main`, fast-forward
   merge the user branch, delete it, leave clean on `main`.

`DEPLOY=0` skips the closing stow.  A rebase conflict is the only
hand-intervention point: resolve it, `git rebase --continue`, re-run.

### Syncing — `make update`

Sync-only: fetch the repo, fast-forward/rebase the working branch onto
`origin/main`, move every configured submodule to its branch tip.  No
build, no deploy.  A checkout with uncommitted changes is left as it is
and the flow stops on it — commit, push or stash inside the submodule.

```bash
make update                   # sync only
make rebuild                  # then build + install + stow
```

### Building and deploying — `make rebuild`

The full pipeline in one command: `make update` + build every adapter
from source + install system dependencies + restow all stow.depends
packages.  Replaces the old `make update FORCE=1`.

```bash
make rebuild                  # sync + build (freshness-guarded) + deploy
make rebuild FORCE=1          # sync + forced full recompile + deploy
```

### Offline operations — `make stow` / `make install`

Work on whatever is already on disk, with no network access:

```bash
make stow                     # relink stow.depends packages from disk
make install                  # configure + binary walk + packages install
make build                    # compile adapter packages from local checkouts
```

Their syncing counterparts pull first:

```bash
make restow                   # pull + build + restow
make reinstall                # pull + on-deploy rebuild + full install
```

### The verbs

| Recipe           | Effect                                                                                       |
| ---------------- | -------------------------------------------------------------------------------------------- |
| `depends`        | all dependency assurance in one pass: toolchain metapackages (bun via npm, rustup via apt), manifest-scoped submodule sync, on-deploy build, trust sweep (every adapter with a `trust:` target), adapter install |
| `bootstrap`      | alias for `depends` |
| `on-deploy`      | sync the on-deploy sources, rebuild the binary when stale, deploy it via stow |
| `stow` / `all` / `wm` | **OFFLINE** — stow from disk (no build, no sync): relinks the `stow.depends` packages from whatever is currently on disk |
| `install`        | **OFFLINE** — configure + wm.depends binary walk + preserve + per-package install rules (no sync) |
| `build`          | **OFFLINE** — compile every `stow.depends` adapter package from the local checkouts |
| `restow`         | **SYNCING** — pull + build + restow: syncs the repo and submodules, rebuilds, then restows |
| `reinstall`      | **SYNCING** — pull + on-deploy rebuild + full install flow |
| `update`         | **SYNC-ONLY** — fetch, rebase/ff the user branch onto `origin/main`, move every configured submodule to its branch tip — no build, no deploy |
| `rebuild`        | **FULL PIPELINE** — update + build + install + stow: the single command that syncs everything to latest, compiles from source, and redeploys (`FORCE=1` bypasses all freshness guards) |
| `ff-to-development` | the developer publish flow: preflight (refuse untracked/unstaged) → commit staged changes in submodules then dots (describe via opencode; no fallback) → `make update` → rebase onto origin → push + ff-merge to main if clean, bail if not (`DEPLOY=0` skips the stow) |
| `services-*`     | `services.depends` unit control via `on-deploy services` (`check`/`start`/`stop`/`restart`; non-interactive runs require `YES=1`) |
| `status`         | the `check` + `services status` + credentials reminder                                       |

---

## About

dots is a GNU Stow–based dotfiles repository for a
[herbstluftwm](https://herbstluftwm.org)–centered Linux environment. The
system deploy — the `on-deploy` binary — is implemented in the
[on-deploy repository](https://github.com/akinevz2/on-deploy) (the deploy
tool's source and releases, checked out here as a submodule); this
repository is its **procedural specialiser**: the manifests, the
per-package Makefiles and the recorded configuration that turn the general
deployer into *this* system's deployment. The `Makefile` here is
delegation-only — every target is a short sequence of `on-deploy` commands,
except the bootstrap build of the binary itself, which cannot delegate to
anything before it exists.

- every top-level directory is a **stow package**: its contents mirror `$HOME`
  and are linked with `stow -R -t $HOME <package>` (similar to a plain stow
  repository, but nothing is run by hand — always through the Make recipes,
  which wrap restowing with hooks, conflict resolution and service reloads)
- repo-level files (`Makefile`, `README.md`, `AGENTS.md`, `docs/`, `scripts/`,
  `stow.depends`, `wm.depends`, `system.depends`) are **not** stowed
- the secrets produced at deploy time (`shell/.cache/*.env`) are gitignored;
  `~/.my-credentials` (name + email only) is tracked on purpose
- the primary consumers are a WSL2 host (herbstluftwm + compton against
  VcXsrv/X11; the `DISPLAY=localhost:0.0` convention holds everywhere) and
  devcontainers

## First-time deployment

The deployment is an explicit chain; each step is idempotent and safe to
re-run:

```bash
cd ~/dots
make depends                  # toolchains, submodule sync, on-deploy, trust, adapters
make rebuild                  # full pipeline: update + build + install + stow
```

### Windows 11 Pro WSL2: VcXsrv prerequisite

For a Windows 11 Pro WSL2 deployment that uses VcXsrv/X11, disable the
**WSLg** advanced feature in **WSL Settings** before starting the WM. WSLg
provides its own Wayland/X11 integration and can install a hidden `Weston WM`
on the X11 root window. That claims the WM redirect and causes
`herbstluftwm` to fail with:

```text
herbstluftwm: another window manager is already running
```

After disabling WSLg, restart the VcXsrv virtual X server and deploy/reload
the stack through the Makefile:

```bash
cd ~/dots
make restart wm livereload YES=1
```

The `check-x-server.service` probe should then select the local VcXsrv display
(`DISPLAY=:0` or `localhost:0.0`), enable the service chain, and allow
herbstluftwm to own the X11 root window. Do not disable
`check-x-server.service`; it is the display readiness and environment
propagation step, not the source of the WM conflict.

### The `make on-deploy` rule — the binary refresh

`make on-deploy` is the belt-and-braces step that guarantees the deployer
servicing the deployment is the freshest build of its own sources. It runs
three things in order:

```bash
make on-deploy
# 1. git submodule update --init --remote   ← syncs the on-deploy sources
# 2. make -C depends -f .local/share/depends/on-deploy/Makefile install
#      ├─ bun-ensure       (the bun toolchain, npm-bootstrapped when missing)
#      ├─ deps-install     (STALE-guarded: bun install)
#      ├─ compile          (STALE-guarded: bunli build → dist/on-deploy)
#      └─ stow -R on-deploy                    ← THE deploy step
# 3. re-ensures the package link pre-exists
```

The deployed command is a **live-by-reference symlink chain**:

```
~/.local/bin/on-deploy
  → ~/dots/on-deploy/.local/bin/on-deploy     (stow-owned link)
  → ../share/on-deploy/dist/on-deploy         (committed link)
  → the built binary itself
```

Because the chain resolves directly into `dist/`, the moment `bunli build`
writes a fresh binary the deployed command *is* that binary — the stow step
guarantees the link exists and is owned by the package. Freshness is the
`STALE` predicate: `src/` + `package.json` + `bunli.config.ts` vs
`dist/on-deploy` mtimes; the build is skipped when up to date:

```bash
make on-deploy          # rebuilds ONLY when sources are newer than dist
make on-deploy FORCE=1  # ignore mtimes, always rebuild (~1 min, 121M bundle)
make on-deploy DRY=1    # print what would run
```

`make restow`, `make reinstall` and `make rebuild` all declare `on-deploy`
as a prerequisite, so the "latest on-deploy services the deployment"
property holds for syncing operations. The offline `make stow` and
`make install` require the binary to already exist (`make on-deploy` to
bootstrap it).

### Configuration — the user branch

Manifests (`stow.depends`, `wm.depends`, `system.depends`, `services.depends`)
and the deployment-method record (`depends/.config/doftiles.conf`) are
**tracked on a branch named after your unix username**. `main` carries the
generic content; a machine that personalizes lives on its own branch:

```bash
cd ~/dots
on-deploy configure          # edit the manifests (TUI or flags); every save is
                             # committed to the branch `kine` (id -un) automatically
git branch --show-current    # → kine (after the first personalization)
git push origin kine         # the user branch is pushed like any other
```

## The per-package depends scheme

`on-deploy depends` drives every stow package that ships
`dots/<pkg>/.local/share/depends/<pkg>/Makefile`; the package owns ALL of its
build / link / install recipes there, so no package behavior is hardcoded into
on-deploy (`depends` discovers and delegates only):

- `toolchain` — `on-deploy toolchain --<lang>` (missing toolchains install
  through the platform package manager; `--check` fail-fasts with the
  "toolchain missing" message instead)
- `build` — compile from the submodule checkouts, placing nothing
- `link` — place the built binaries into `dots/<pkg>/.local/bin/` (the
  package owns its artifacts; a subsequent `stow -R` ships them into
  `~/.local/bin` and swaps legacy regular files for the package links)
- `install` — source by default; `pkg` routes through the package managers
  (the platform package manager for distro artifacts, the bun/npm registry
  for JS artifacts). The method is recorded per package in
  `~/.config/doftiles.conf` (`M=` overrides for one run); knobs: `FORCE=1`,
  `DRY=1`, `M=`

## Packages

| Package        | Stows into `$HOME`                    | Contents                                                                                                          |
| -------------- | ------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `agents`       | `~/.local/bin` | OpenCode helper tools (`github-mcp-wrapper`, `opencode-remote(-add)`) |
| `opencode`     | `~/.config/opencode` | OpenCode configuration + the vendored `opencode-screencast` plugin; the CLI itself is the bun global `@opencode/cli` (registry metapackage) |
| `bat`          | —                                     | pkg-only adapter: bat deploys through the system package manager (apt package `bat`, binary `batcat`, carried in `wm.depends`) — no sources, no toolchain |
| `compton`      | `~/.config/compton`, units            | compositor configuration and its user service                                                                     |
| `depends`      | `~/.local/bin/install/`, `~/.config/doftiles.conf` | the deployment machinery remnants: the four bun submodules (`on-deploy`, `herbstutil`, `herbctl`, `polyframes`) at `.local/share/`, the per-package depends Makefile and the `<target>.deploy` scripts |
| `dunst`        | `~/.config/dunst`, `~/.config/systemd` | notification daemon configuration and its user service                                          |
| `herbstluftwm` | `~/.config/{herbstluftwm,alacritty,rofi}`, `~/.local/bin` | the WM stack: the autostart, the theme (`reload_theme`, `winbarctl`), the whole `hc_*`/`hlwm_*` float + focus machinery, and its user services |
| `polybar`      | `~/.config/polybar`, `~/.local/bin`, `~/.local/share/polybar` | the bar (`config.ini`, `polybar.sh`, `polywins.sh`), the control scripts (`polyctl`, `ewmh_labels`) and the bar-control Makefile |
| `shell`        | `$HOME`                               | `.bashrcx` (sourced by the preserved `~/.bashrc`), `.profile`, `.aliases`, `.exports`, `.zshrc`, `.zprofile`, `.taskrc`, `~/.my-credentials`; the `firefox` wrapper (+ `.desktop` and `mimeapps.list`), `check-wsl`, and the `install/` hook scripts |
| `clipboard`    | `$HOME`                               | clipboard integration utilities and history management scripts |
| `blitch`       | `$HOME`                               | blitch: the forked forked forked fork forked forked forked forked fork of herbstluftwm with experimental features |
| `herbctl`      | `$HOME`                               | the herbctl command-line tool for herbstluftwm operations |
| `herbstutil`   | `$HOME`                               | herbstutil: a robust command-line tool for reading and setting herbstluftwm attributes |
| `on-deploy`    | `$HOME`                               | the on-deploy deployment tool, bun runtime, and submodule checkouts; the deploy script that drives per-package manifests |
| `himalaya`     | `$HOME`                               | himalaya: the CLI email client configuration (mailboxes, addresses, messages) |
| `oama`         | `$HOME`                               | oama: a command-line tool for the oama config system (configuration management and secrets) |
| `mutt`         | `$HOME`                               | mutt: the email client configuration, address books, and mail scripts |
| `polyframes`   | `$HOME`                               | polyframes: a polybar layout module that adds extra frame decorations |
| `wsl`          | `$HOME`                               | WSL integration scripts for checking and configuring the Windows Subsystem for Linux environment |
| `polytags`     | `$HOME`                               | polytags: a polybar tag bar module for displaying window tags with customizable styling |
| `polkit`       | `$HOME`                               | polkit policy configuration for privileged operations |
| `system-theme` | `$HOME`                               | system-wide theme configuration for applications and the desktop environment |
| `xrdp`, `xvfb`, `x11vnc`, `novnc` | user units         | individually deployable headless / VNC / RDP stacks (not in `stow.depends`; `systemctl --user` face only)          |

`stow.depends` lists the stow set of bulk targets; `wm.depends` the required
binaries plus the deploy target; `services.depends` the unit start order.

## Requirements

Building/deploying the repository needs `git`, `make`, GNU `stow`, `bash` and
systemd (user session). The WM stack binaries are manifested in `wm.depends`
(herbstluftwm, herbstclient, compton, polybar, rofi, hsetroot, xset, dunst,
notify-send, jq, rg, fzf, gh, batcat, btop): `on-deploy install` verifies
each and installs the missing ones through the `<target>.deploy` scripts
(binary name → package resolved via the platform's package-manager search —
e.g. `batcat` resolves to the apt package `bat`). The language toolchains
are installed as metapackages through `make depends` — bun via npm and
rustup via the system package manager.

For contributing, see [AGENTS.md](AGENTS.md). It is a guide for coding agents, not a deployment guide. To deploy, follow the First-time deployment section above; for the design notes, start at [docs/README.md](docs/README.md).
