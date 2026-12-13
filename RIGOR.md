# rigor

## pairs
- $HOME deployment <-> repo source: scripts/rigor (R18 check)
- stow package content <-> git history: scripts/rigor (R19 checks)
- commit subjects <-> automation scope: scripts/rigor (C3/C4 advisory)
## invariants
- every tracked package file's $HOME deployment must resolve inside the repo.
- every stow package must be fully tracked in git (no version-less deploys).
## findings
- [x] R18 | scripts/rigor | rm through stow folds destroyed tracked source
      (system-theme, 2026-11-28) | guard: script (fold-drift check — failing
      sample: sandbox symlink to /tmp/outside flagged; passing: repo-resolving
      link accepted; untracked-sample file flagged, false positives on
      in-package links eliminated)
- [x] R19 | scripts/rigor | version-less packages (system-theme, polkit,
      desktop-environment, filemanager-sff) deploy unversioned data |
      guard: script (no-tracked-files + untracked-in-package checks; run
      2026-11-28 flagged all four plus genuinely uncommitted work)
- [x] C1-C4 | scripts/rigor | sweep/automation-commit classes from the
      20-commit audit | guard: script (node_modules sweep check FAIL +
      generic-contribute-subject WARN advisories)
## waived

# scope: deployment user-friendliness and least surprise (2026-12-06)
# note: the guard named above as scripts/rigor runs as `make rigor`
# (depends/.local/bin/rigor); scripts/ does not exist in this repo.
## pairs
- README commands <-> Makefile targets and on-deploy commands
- README display setup <-> session units (xwayland, check-x-server, herbst)
- doftiles.conf records <-> the components that read them (X_DPI -> autostart)
- routine reload recipes <-> systemd unit relationships
- first session on a new machine <-> defaults (DPI, font size) and hints
- deploy output ("reloaded", "SUCCESS") <-> actual session state
## invariants
- every command the README tells a user to run exists and does as described.
- a routine reload never stops the X server or the window manager.
- a recorded setting is read by the component it configures.
- a first session on an unconfigured machine is readable without an agent.
- docs name only files, targets and services that exist.
- success is announced only after the effect is verified.
## findings
- [ ] U1 | Makefile livereload | a routine reload restarted xwayland and so
      stopped herbst and every unit bound to it; fixed in da4ff1e5, not yet
      run on the live session | guard: none
- [ ] U2 | README.md:1-150 | describes a branch model, a VcXsrv display setup
      and a scripts/ directory that no longer match the repo; one heading is
      empty and its text sits under another section | guard: none
- [ ] U3 | README.md Packages table | 11 top-level directories are never
      mentioned, so a new user cannot tell what they deploy | guard: none
- [ ] U4 | */.config/systemd/user/*.service | four unit descriptions say
      "inside VcXsrv" while the session runs nested in WSLg | guard: none
- [ ] U5 | compton/.config/compton/README_IMPLEMENTATION.md | tells the
      reader to copy files by hand from a hardcoded /home/kine path, and
      names helper scripts that are not in the package | guard: none
- [ ] U6 | docs/ | six documents, no index, and DEPOT.md still carries
      unfilled [prose: ...] placeholders | guard: none
- [ ] U7 | get/.local/share/depends/get/Makefile:70 | the deployed got is a
      hard link into the submodule checkout, so a submodule update that
      replaces the file leaves the old content until link runs again; not
      checked whether a routine deploy re-runs link | guard: none
- [ ] U8 | */.local/share/depends/*/Makefile (blitch, herbctl) | build does not
      depend on toolchain, and it depends on link, which needs on-deploy: on a
      fresh machine bun or on-deploy is missing and the failure is cryptic |
      guard: none
- [ ] U9 | herbstutil/.local/share/depends/herbstutil/Makefile:103-121 | the
      trust step run by make bootstrap approves every blocked install script
      in every submodule without asking, and reports it only afterwards |
      guard: none
- [ ] U10 | himalaya/.config/himalaya/config.toml:10,26,40 | the tracked mail
      config names the maintainer's three accounts (one default), so a new
      user deploys someone else's mail identity; no secrets are included |
      guard: none
## notes (appended while the co-study run was in progress; the ten slots above
## are full - these extend existing findings and are candidates for the next
## round)
- U10 also covers mutt/.config/mutt/muttrc (name and sender address) and
      oama/.config/oama/config.yaml (the GPG key id that encrypts tokens).
- U3 also covers job-search-mcp: a third-party submodule with no adapter
      makefile, not in the stow list, absent from the README.
- U2 also covers AGENTS.md: it places the *-mcp-wrapper scripts in an `agents`
      package; they are in the opencode package.
- opencode/.config/opencode/opencode.jsonc: three MCP server commands hardcode
      /home/kine; the aws-mcp entry sits beside `servers` instead of inside it;
      the same three servers are also defined in ~/development/opencode.json.
- opencode/.config/opencode/cli.json sets session permissions to autoaccept.
- herbstutil and herbctl adapter makefiles carry an orphan "deploy contract"
      echo block attached to .PHONY, which never runs.
- novnc/.config/systemd/user/novnc.service: install exits 1 when the unit is
      not linked, and the unit has Restart=on-failure. Package is opt-in only.
- three session units hardcode /home/kine in their Exec lines: herbst.service
      (ExecStartPost nested-display-init), wslg-clipboard-bridge.service,
      polkit-agent.service. Seventeen tracked files contain the path in all.
- polybar/.config/polybar/config.ini:56-60 names five fonts (Fira Code,
      FontAwesome, Siji, unifont, Noto Sans Symbols); none is installed here,
      all fall back to DejaVu Sans, and no manifest names a font package.
- polybar/.local/bin/polyctl:12-13: reload kills every polybar process and
      starts the bar without silencing its output.
- SECURITY, first to fix: poolside/.config/poolside/credentials.json is
      tracked, holds a 45-character `token`, was pushed to origin/main, and
      the repository is PUBLIC. The token was not printed or tested. Rotate
      it, stop tracking the file, then scrub the history (needs approval).
- shell/.config/exports:9,11,15 sets GIT_EDITOR, VIEW and VISUAL to VS Code
      unconditionally, while shell/.shellx.rc:19-24 picks EDITOR by detection.
- Makefile has no default goal: bare `make` runs `depends` (a submodule sync)
      instead of showing help.
- README.md:174 gives the package-makefile location as .local/state/depends/;
      all 21 live under .local/share/depends/<pkg>/Makefile.
- README.md:223 sends readers to AGENTS.md as the detailed guide; AGENTS.md
      now defers to the dots-reference skill, which only OpenCode loads.
- AGENTS.md deprecates the make commit route; Makefile:693 and
      depends/.local/bin/dots-commit still provide it.
- stow.depends lists `get` twice; stow.depends and wm.depends carry no header
      comment (wm.depends is positional: binaries, session, target).
- wsl/.local/bin/firefox:38 prints $FFEXE, which the script never sets.
- opt-in service packages novnc, x11vnc, xrdp, xvfb (not in any manifest):
      install exits 1 when the unit is not linked, Restart=on-failure, and
      dependencies on each other are undeclared. x11vnc runs without a
      password (localhost only); xrdp sets crypt_level=low and prompts for
      credentials the VNC backend does not check; xvfb listens on TCP without
      authentication.
- pipewire is in no manifest since a40fc811, yet ~/.config/pipewire is still
      linked on this machine: dropping a package leaves its links behind.
## progress outside this file (recorded 2026-12-06, before any merge)
- ux-fresh-deployer (7 commits, not on main): README heading, makefile path
      and package table; docs/README.md index; Makefile default goal; three
      units without /home/kine, four descriptions without VcXsrv; shell
      exports guard the VS Code editor settings. Addresses part of U2, U3,
      U4 and the notes on units and editors. Not merged, not deployed.
- context-snapshot (8 commits incl. this one, not on main): hc_save-context
      full snapshot, hc_context-recall, hc_session-logoff, the /logoff
      command and skill note, letsgo. Exercised live on 2026-12-06 (snapshot,
      a throwaway-tag recall, a real recall after a WSL restart, logoff dry
      run and real run). No automated test ships with these scripts.
- main carries da4ff1e5 (livereload skips xwayland, U1); livereload has not
      been run since that fix.
- Unchanged on every branch: U5, U6, U7, U8, U9, U10 and the SECURITY note
      on the tracked credentials file.
- No guard exists for any finding: stage 3 has not started.
## guards (stage 3, started 2026-12-07 on branch rigor-guards)
- depends/.local/bin/rigor created (9e38bc78); `make rigor` runs again. It was
      missing from the repository and from its history under that path.
- guard: script | tracked-credentials | fails when a credentials.json is
      tracked. Proven: a sample with a/credentials.json fails and names it;
      a sample without it passes; an untracked copy does not trip it.
- guard: script | unit-home-paths | fails when a *.service holds a written-out
      /home/<name>/ path. Proven: /home/alice/ fails with file and line;
      %h/ passes. Currently FAILING on purpose: three units on main still
      carry /home/kine; the fix sits on ux-fresh-deployer.
- Written by a local GLM session under an exact brief, interrupted before
      its commit; the script was reviewed and committed by the main agent.
- guard: script | readme-make-targets | fails when a make command named in
      README.md (at the start of a line, or in backticks) is not a Makefile
      target; targets defined together on one line count. Proven: an unknown
      target fails and is named; `make stow` (defined as "all stow wm
      restow:") passes.
- guard: script | livereload-keeps-x-server | fails when the livereload recipe
      no longer skips xwayland before its per-unit reload loop (U1). Proven: a
      copy of the recipe without the skip fails; the real recipe passes.
- The proof for all four checks ships as depends/.local/share/rigor/proof.sh
      (15 assertions, failing and passing samples in a throwaway repository).
- `make rigor` today: 3 pass, unit-home-paths fails on purpose (see above).
## layout (2026-12-07): main is generic, the user branch is personal
- ~/dots is checked out to the branch kine and is the LIVE configuration
      (every stow link points into it); it must never be switched to main
      while a session runs.
- ~/development/system is a git worktree of the same repository checked out
      to main. Generic changes are made there; the guard passes there today
      (4 of 4, after merging rigor-guards and ux-fresh-deployer).
- kine is main plus nothing yet. Next: move the personal details from main
      to kine, one kind per commit, leaving templates on main. Candidates:
      mail accounts and GPG key (himalaya, mutt, oama), the git name and
      email, /home/kine in 15 tracked files (opencode 6, shell 2, docs 2,
      compton 2, herbstluftwm 1, depends 1), the rarebox and vision hosts in
      the opencode config, the poolside package.
- ~/development tracks `system` as a stale submodule pointer; it now shows
      as modified because the worktree lives there. Not changed here.
- 2026-12-07: no tracked file names a home directory in writing any more
      (815af906); guard 5 `home-paths` holds it (eb38cdef). Still personal on
      main: the mail accounts and GPG key, the git name and email, the
      rarebox and vision hosts in the opencode config, the poolside package.
      Found on the way: shell/.local/share/applications/start-herbst.desktop
      starts start-herbst.sh, which is not in the repository.
- 2026-12-07: personal items moved off main. poolside is on kine only (b65ce012),
      the rarebox provider likewise (fa5362b3); guards 6 `personal-packages`
      and 7 `git-identity-untracked` hold it (1ec20e19; proof: 22 assertions).
      The git identity file was already untracked and ignored on every branch.
      kine carries them again in one commit on top of main (2077770b), so the
      guard on kine fails `personal-packages` by design: it describes main.
      Work flows main -> kine only. Still personal on main: the mail identity
      (himalaya, mutt, oama) - needs templates filled by make configure.

## scope: submodule pin / freshness / version flow (2026-12-13)
## pairs
- recorded pins <-> submodule checkouts (gitlink drift after a pulled
  main records rewritten commits)
- adapter freshness guards (mtime) <-> plumbing history rewrites
  (identical content keeps mtimes; the guards read "up to date" over
  stale content)
- deployed artifact --version <-> the version manifest at the pin
## invariants
- a pull landing new pins re-anchors the checkouts; drift never
  masquerades as uncommitted work blocking update
- a moved checkout's tracked sources are touched, so the mtime guards
  see moves that keep file content identical
- stow-<pkg> FORCE=1 rebuilds through the adapter before relinking
- a submodule version bump is part of the feature commit it marks
## findings
- [x] P1 | Makefile update | gitlink-only dirt made update skip the
      snapshot that heals it (chicken-and-egg: three submodules sat on
      rewritten-away pins after the 2026-12-13 squash and every pull
      flow reported "uncommitted work") | guard: make (update
      self-heals drift-only dirt; make re-anchor for the rest)
- [x] P2 | Makefile stow-% | FORCE=1 advertised by the adapters did
      nothing through the pattern verbs (stow never builds): a stale
      polyframes artifact was relinked under a SUCCESS banner |
      guard: make (stow-% FORCE=1 runs the package adapter build first)
- [x] P3 | adapter freshness guards | a content-identical pin move
      (plumbing rewrite) leaves src mtimes older than dist — "up to
      date" over stale content; the deployed polyframes binary
      predated its pin by two days | guard: make (update /
      ff-to-development touch moved checkouts' tracked sources)
- [x] P4 | polyframes package.json | the v2.6.1 bump was clobbered
      away in the "dependencies" squash — the deployed binary reported
      v2.6.0 over v2.6.1 content | guard: doctrine (the bump rides the
      feature commit; the marker re-recorded on top as c3213c9,
      history extended not rewritten)
## notes
- make update from a mirror/worktree checkout (~/development/system)
  used to die mid-flow at the on-deploy anchor check AFTER its useful
  snapshot work; the build+stow now gate to the anchor (doftiles.conf
  DOTS) and point there. Recorded as doctrine, not a finding: the
  anchor split is by design (RIGOR.md layout, 2026-12-07).
- 2026-12-13: the pin scope above is RETIRED by operator decision. No
  submodule is pinned any more — every flow moves each submodule to
  the latest published commit of its branch (`git submodule update
  --init --remote`), and the recorded-gitlink snapshot, re-anchor,
  gitlink-drift detection and the source-touching were removed from
  the Makefile. P1 and P3 describe machinery that no longer exists;
  the guards named there were removed with it.
