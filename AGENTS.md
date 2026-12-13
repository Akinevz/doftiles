# AGENTS.md — dots repository guidance

`Hi guys, how's it going? :)`

Guidance for AI coding agents working in this dotfiles repository.

**Baseline: do not commit without a direct request to do so.**

## What this repo is

A GNU Stow-based dotfiles repo (`github.com/akinevz2/doftiles`). Each
top-level directory is a **stow package**: its contents mirror `$HOME`
and get symlinked into place with `stow -R -t $HOME <package>`.

Consumer machines: WSL2 hosts running herbstluftwm + compton against
VcXsrv/X11 on Windows; `ws-rarebox` (Ollama host); and the
devcontainer (`~/development`).

## How stow linking works

- `stow -R -t $HOME <pkg>` restows. It does not delete real files.
- **Resolution rule**: a `$HOME` file comes from the package holding
  the same relative path. Edit the repo file, never the link.
- Conflict: a real file at the target makes stow fail. Stow owns
  its links — never hand-create them.

## Critical agent rules

1. **Never `rm -rf` a stow-folded path** — resolve symlinks FIRST
   (`readlink -f`). Destructive ops land in the repo. Use
   `make unstow-<pkg>` / `make stow-<pkg>` instead.
2. **Close windows ONLY through `herbctl remove`** — never raw
   `herbstclient close`/`remove`. The verb refuses when the focused
   window IS the orchestrator.
3. **Origin-sync is plain git** — `git add`/`commit`/`push`/`pull`
   against each repo's `main`, lockstep/partwise. The `make commit` /
   on-deploy contribute walk is DEPRECATED.
4. **Submodule sources**: after changes, run `make update` then
   `make stow` — stowed binaries are only as fresh as the last stow.
5. **After submodule bugfix/feature**: open a terminal in the
   submodule dir on the `npm` tagspace (`launch_alacritty --urgent
   -t npm -d <dir>`) — never bump or publish on the user's behalf.
6. **Credentials**: `make configure` is the ONLY interaction point.
   `~/.my-credentials` is tracked ON PURPOSE. No standalone credential
   bins or `make credentials` recipe exist — never re-create them.
7. **Never restart user services casually** — kills the WM session.
8. **Files end with a trailing newline.**
9. **No Python in this repo.**
10. **Avoid `awk`** — use `cut`, `grep -F`, `printf`; prototype
    complex string manipulation in Node.
11. **New packages must be committed the moment they deploy.**
12. **Interactive sudo from the agent**: spawn a terminal
    (`launch_alacritty --urgent --bind -d ~/dots`) and ask the user
    to run the MAKE RECIPE — never the raw system command.
13. **Gitlink drift heals on pull** — `make update` self-heals
    checkouts sitting off their recorded pins when gitlink drift is
    the only dirt; real work keeps the skip + the `make re-anchor`
    escape hatch (re-anchor refuses checkouts carrying dirty files or
    unpushed commits — commit/push or record the pins first). A
    checkout left on a rewritten-away pin reads as "uncommitted work"
    and blocks every pull flow — never hand-commit it.
14. **Version bumps ride the feature commit** — bump the submodule's
    version manifest as part of the feature work; a squash/clobber
    rewrite strips a follow-up bump and the deployed binary's
    `--version` stops matching its content. After any history
    rewrite, check the manifest survived. `update` /
    `ff-to-development` touch moved checkouts' tracked sources so the
    mtime freshness guards see plumbing moves (identical content
    keeps mtimes; the guards cannot see a rewritten sha otherwise).
15. **Builds anchor to the recorded dots checkout** (`doftiles.conf`
    `DOTS`): from a mirror/worktree checkout, `make update` snapshots
    and points at the anchor — the build+stow belong there. `make
    stow-<pkg>` only relinks; `FORCE=1` builds through the package
    adapter first (stow alone never rebuilds).

## Key Makefile targets (quick reference)

- `make install YES=1` — full non-interactive deploy
- `make stow` / `make restow` — restow all WM_PACKAGES
- `make stow-<pkg>` / `make unstow-<pkg>` — single package
  (`stow-<pkg> FORCE=1` builds through the adapter before relinking)
- `make update` — fetch + ff + submodule snapshot + rebuild
  (self-heals gitlink drift; the build+stow run in the anchor
  checkout — a mirror/worktree checkout snapshots and points there)
- `make re-anchor` — move drifted submodule checkouts onto their
  recorded pins (refuses dirty/unpushed submodule work)
- `make livereload` — restow units + daemon-reload + herbstclient reload
- `make status` — check + services + credentials reminder
- `make help` — full recipe listing
- Knobs: `FORCE=1`, `YES=1`, `DRY=1`, `SYNC=0`, `TIMEOUT=<s>`

For the full Makefile reference, package table, manifests, deployment
doctrine, services model, mail accounts, development repo layout,
quirks, and verification workflows: load `@dots-reference`.

## Revisit: deploy profiles as discrete specification files

TODO (2026-12-13): the configurable deployment profiles that
`on-deploy configure` owns today (see `on-deploy configure --show`: the
deploy target, the session, the stows selection, the submodules
selection — plus the git identity and the display DPI) are recorded as
one flat state. Revisit making each profile a DISCRETE specification
file inside the `depends` package (`~/dots/depends`), so a profile is
versioned, diffable and selectable on its own instead of being folded
into the combined recorded configuration. The opt-in `podman` package
(not in `stows.depends`; `make stow-podman` per machine) is the first
case that would benefit.

## herbctl declarative arguments

Every verb declares its parameters as data at the top of its source
(ARGS specs — single source of truth); resolution is `lib/args.ts`.
Omitted REQUIRED arguments prompt via rofi then terminal; both
refused → exit 2 with `argument <a> is required for <verb subverb>`.
The orchestrator sets `HERBCTL_NO_PROMPT=1` and parses that reason.
Never hand-parse optional inputs in a verb body.

## herbstutil vs herbstclient

LIST/SUBTREE reads → herbstutil's typed attr tree. SINGLE-VALUE reads
→ herbstclient directly. Never hardcode WM-reported values as
literals — read at runtime, fail-soft to 0.
