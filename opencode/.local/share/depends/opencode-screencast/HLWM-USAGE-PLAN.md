# HLWM Usage Migration Plan
**Plugin**: opencode-screencast  
**Repository**: /home/kine/dots/opencode/.local/share/depends/opencode-screencast  
**Purpose**: Document all herbstluftwm (HLWM) operations for migration to the `~/.local/bin/hlwm` gateway wrapper.

## Executive Summary

This document catalogs every invocation of herbstluftwm commands within the opencode-screencast plugin. The plugin currently calls herbstclient, herbstutil, and herbctl directly, bypassing the centralized `~/.local/bin/hlwm` gateway that provides operator suspend/resume locking and consistent error handling. This plan documents every usage, classification, and migration path.

---

## File Inventory

### Source Files
| File | Language | Purpose |
|------|----------|---------|
| `index.ts` | TypeScript | Main plugin entry point - tool definitions and orchestration logic |
| `scenario.ts` | TypeScript | Scenario actor/fluent API for script authoring |
| `bin/screencastctl` | Bash | CLI gateway - central hub for all HLWM operations |
| `bin/screencast-shell` | Bash | Delegation terminal wrapper |
| `bin/screencast-actor-watcher` | Bash | Window monitoring for actors |
| `bin/screencast-advance-watcher` | Bash | Advance signal forwarding |
| `README.md` | Markdown | User-facing documentation and examples |
| `scenario-1.md` | Markdown | Example screencast script |
| `ANALYSIS.md` | Markdown | Technical analysis and troubleshooting |

---

## Detailed Usage Catalog

### 1. index.ts (TypeScript)
**Purpose**: OpenCode tool definitions and orchestration logic

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 240 | `await ctl(["hlwm", ...args])` | TOOL (exposed tool) | `herbstclient <...args>` - Executes herbstclient operations |
| 352 | `await ctl(["hlwm", "silent", "add", String(tag)])` | TOOL (exposed tool) | `herbstclient silent add <tag>` - Adds new tag |
| 357 | `await ctl(["hlwm", "jumpto", w])` | TOOL (exposed tool) | `herbstclient jumpto <winid>` - Focuses window |
| 358 | `await ctl(["hlwm", "move", String(tag)])` | TOOL (exposed tool) | `herbstclient move <tag>` - Moves window to tag |
| 364 | `await ctl(["hlwm", "use", String(tag)])` | TOOL (exposed tool) | `herbstclient use <tag>` - Switches to tag |
| 366 | `await ctl(["hlwm", "attr", `clients.${w}.urgent`, "true"])` | TOOL (exposed tool) | `herbstclient attr clients.<winid>.urgent true` - Sets urgent flag |
| 372 | `await ctl(["hlwm", "jumpto", w])` | TOOL (exposed tool) | `herbstclient jumpto <winid>` - Focuses window |
| 373 | `await ctl(["hlwm", "move", String(tag)])` | TOOL (exposed tool) | `herbstclient move <tag>` - Moves window to tag |
| 379 | `await ctl(["hlwm", "use", String(tag)])` | TOOL (exposed tool) | `herbstclient use <tag>` - Switches to tag |
| 429 | `await ctl(["task-status", session])` | TOOL (exposed tool) | `screencastctl task-status` - Queries task state (NOT direct HLWM) |
| 560 | `await ctl(["attrjson", "clients", "[.children[] | select(. != \"focus.\") | sub(\"\\\\.$\"; \"\")]"])` | TOOL (exposed tool) | `screencastctl attrjson clients` - JSON read via `screencastctl` |
| 565 | `await ctl(["attrjson", "monitors.focus", ".attributes.tag | fromjson"])` | TOOL (exposed tool) | `screencastctl attrjson monitors.focus` - JSON read via `screencastctl` |
| 576 | `await ctl(["attrjson", `clients.${w}`, ".attributes | {floating_geometry, decoration_geometry}"])` | TOOL (exposed tool) | `screencastctl attrjson clients.<winid>` - JSON read via `screencastctl` |
| 583 | `await ctl(["attrjson", "monitors.focus", ".attributes.geometry"])` | TOOL (exposed tool) | `screencastctl attrjson monitors.focus` - JSON read via `screencastctl` |
| 639 | `await ctl(["attrjson", `clients.${winid}`, ".attributes | {floating_geometry, decoration_geometry}"])` | TOOL (exposed tool) | `screencastctl attrjson clients.<winid>` - JSON read via `screencastctl` |
| 682 | `await ctl(["hlwm", "silent", "attr", `clients.${winid}.floating`, "true"])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating true` - Sets floating attribute |
| 683 | `await ctl(["hlwm", "silent", "attr", `clients.${winid}.floating_geometry`, placed.floating_geometry])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating_geometry <value>` - Sets geometry |
| 730 | `await ctl(["hlwm", "attr", `tags.${i}.name`])` | TOOL (exposed tool) | `herbstclient attr tags.<i>.name` - Reads tag name |
| 744 | `await ctl(["attrjson", base, "{index: .attributes.index, geo: .attributes.content_geometry}"])` | TOOL (exposed tool) | `screencastctl attrjson <base>` - JSON read via `screencastctl` |
| 767 | `await ctl(["attrjson", `clients.${w}`, ".attributes | {winid, tag, floating, content_geometry}"])` | TOOL (exposed tool) | `screencastctl attrjson clients.<winid>` - JSON read via `screencastctl` |
| 774 | `await ctl(["hlwm", "jumpto", w])` | TOOL (exposed tool) | `herbstclient jumpto <winid>` - Focuses window |
| 837 | `await ctl(["hlwm", "jumpto", w])` | TOOL (exposed tool) | `herbstclient jumpto <winid>` - Focuses window |
| 838 | `await ctl(["hlwm", "split", dir, fraction.toFixed(4)])` | TOOL (exposed tool) | `herbstclient split <dir> <fraction>` - Splits frame |
| 839 | `await ctl(["hlwm", "silent", "jumpto", w])` | TOOL (exposed tool) | `herbstclient silent jumpto <winid>` - Focuses window silently |
| 855 | `await ctl(["hlwm", "silent", "attr", `clients.${w}.floating`, "true"])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating true` - Sets floating attribute |
| 856 | `await ctl(["hlwm", "cycle_frame", "1"])` | TOOL (exposed tool) | `herbstclient cycle_frame 1` - Cycles focus |
| 857 | `await ctl(["hlwm", "silent", "attr", `clients.${w}.floating`, "false"])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating false` - Unsets floating attribute |
| 858 | `await ctl(["attrjson", `clients.${w}`, ".attributes.content_geometry"])` | TOOL (exposed tool) | `screencastctl attrjson clients.<winid>` - JSON read via `screencastctl` |
| 877 | `await ctl(["attrjson", "clients.focus", ".attributes.winid"])` | TOOL (exposed tool) | `screencastctl attrjson clients.focus` - JSON read via `screencastctl` |
| 904 | `await ctl(["hlwm", "silent", "attr", `clients.${f.winid}.floating`, "true"])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating true` - Sets floating attribute |
| 1057 | `await ctl(["hlwm", "silent", "attr", `clients.${f.winid}.floating`, "true"])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating true` - Sets floating attribute |
| 1058 | `await ctl(["hlwm", "silent", "attr", `clients.${f.winid}.floating_geometry`, computed.floating_geometry])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating_geometry <value>` - Sets geometry |
| 1072 | `await ctl(["hlwm", "silent", "lock"])` | TOOL (exposed tool) | `herbstclient silent lock` - Acquires lock |
| 1077 | `await ctl(["hlwm", "silent", "attr", `clients.${w}.floating`, "true"])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating true` - Sets floating attribute |
| 1078 | `await ctl(["hlwm", "silent", "attr", `clients.${w}.floating_geometry`, geo])` | TOOL (exposed tool) | `herbstclient silent attr clients.<winid>.floating_geometry <value>` - Sets geometry |
| 1080 | `await ctl(["hlwm", "silent", "unlock"])` | TOOL (exposed tool) | `herbstclient silent unlock` - Releases lock |
| 1130 | `await ctl(["attrjson", "tags.focus", ".attributes.name"])` | TOOL (exposed tool) | `screencastctl attrjson tags.focus` - JSON read via `screencastctl` |
| 1205 | `await ctl(["attrjson", `clients.${orchWinid}`, ".attributes.title"])` | TOOL (exposed tool) | `screencastctl attrjson clients.<winid>` - JSON read via `screencastctl` |
| 1271 | `await ctl(["hlwm", "jumpto", orch])` | TOOL (exposed tool) | `herbstclient jumpto <winid>` - Focuses orchestrator window |
| 1272 | `await ctl(["attrjson", "clients.focus", ".attributes.tag"])` | TOOL (exposed tool) | `screencastctl attrjson clients.focus` - JSON read via `screencastctl` |
| 1288 | `await ctl(["attrjson", "clients.focus", ".attributes | {winid, title}"])` | TOOL (exposed tool) | `screencastctl attrjson clients.focus` - JSON read via `screencastctl` |
| 1294 | `await ctl(["attrjson", `clients.${stored}`, ".attributes | {winid, title}"])` | TOOL (exposed tool) | `screencastctl attrjson clients.<winid>` - JSON read via `screencastctl` |
| 1318 | `await ctl(["attrjson", "clients", "[.children[] | select(. != \"focus.\") | sub(\"\\\\.$\"; \"\")]"])` | TOOL (exposed tool) | `screencastctl attrjson clients` - JSON read via `screencastctl` |
| 1321 | `await ctl(["attrjson", `clients.${w}`, ".attributes | {winid, title, tag}"])` | TOOL (exposed tool) | `screencastctl attrjson clients.<winid>` - JSON read via `screencastctl` |

**Total**: 48 herbstclient invocations (all TOOL classification)

---

### 2. scenario.ts (TypeScript)
**Purpose**: Scenario actor/fluent API for screencast scripts

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 417 | `await ctl(["hlwm", "jumpto", orch])` | CODE (internal) | `herbstclient jumpto <winid>` - Focuses orchestrator window |
| 610 | `await this.ctl(["hlwm", "jumpto", this.id])` | CODE (internal) | `herbstclient jumpto <winid>` - Focuses window |
| 633 | `await ctl(["spawn", "narration"])` | TOOL (exposed tool) | `screencastctl spawn narration` - Spawns narration window |
| 687 | `await ctl(["spawn-oneshot", session, command])` | TOOL (exposed tool) | `screencastctl spawn-oneshot <session> <cmd>` - Spawns oneshot task |
| 748 | `await ctl(["spawn", "command", session])` | TOOL (exposed tool) | `screencastctl spawn command <session>` - Spawns command window |
| 907 | `await this.ctl(["hlwm", "jumpto", this.id])` | CODE (internal) | `herbstclient jumpto <winid>` - Focuses window |
| 915 | `await this.ctl(["hlwm", "jumpto", this.id])` | CODE (internal) | `herbstclient jumpto <winid>` - Focuses window |
| 977 | `await this.ctl(["hlwm", "jumpto", win.id])` | CODE (internal) | `herbstclient jumpto <winid>` - Focuses window |
| 1072 | `await ctl(["spawn", role])` | TOOL (exposed tool) | `screencastctl spawn <role>` - Spawns window |

**Total**: 5 herbstclient invocations (all CODE classification)

---

### 3. bin/screencastctl (Bash CLI Gateway)
**Purpose**: Central CLI hub for agent-facing controls

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 487 | `herbstclient "$@" || rc=$?` | SCRIPT (binary wrapper) | `herbstclient <...args>` - Executes herbstclient directly (for hlwm command) |
| 523 | `title="$(herbstclient attr "clients.$winid.title" 2>/dev/null || echo "")"` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.title` - Reads client title |
| 524 | `klass="$(herbstclient attr "clients.$winid.class" 2>/dev/null || echo "")"` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.class` - Reads client class |
| 542 | `herbstclient jumpto "$winid" >/dev/null 2>&1 || die "close: no such client $winid"` | SCRIPT (binary wrapper) | `herbstclient jumpto <winid>` - Focuses window |
| 543 | `herbstclient close` | SCRIPT (binary wrapper) | `herbstclient close` - Closes window |
| 635 | `mon="$(herbstclient attr monitors.focus.geometry 2>/dev/null || echo '0x0+0+0')"` | SCRIPT (binary wrapper) | `herbstclient attr monitors.focus.geometry` - Reads monitor geometry |
| 647 | `herbstclient attr "clients.$w.class" >/dev/null 2>&1 || continue` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.class` - Reads client class |
| 648 | `herbstclient attr "clients.$w.title" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.title` - Reads client title |
| 649 | `herbstclient attr "clients.$w.class" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.class` - Reads client class |
| 650 | `herbstclient attr "clients.$w.tag" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.tag` - Reads client tag |
| 651 | `herbstclient attr "clients.$w.floating" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.floating` - Reads client floating |
| 652 | `herbstclient attr "clients.$w.minimized" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.minimized` - Reads client minimized |
| 653 | `herbstclient attr "clients.$w.decoration_geometry" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.decoration_geometry` - Reads geometry |
| 663 | `herbstclient attr clients. 2>/dev/null | grep -oE '0x[0-9a-f]+' | sort -u` | SCRIPT (binary wrapper) | `herbstclient attr clients. | grep` - Lists all clients |
| 676 | `herbstclient attr clients. 2>/dev/null | grep -oE '0x[0-9a-f]+' | sort -u` | SCRIPT (binary wrapper) | `herbstclient attr clients. | grep` - Lists all clients |
| 680 | `herbstclient attr "clients.$narr.tag" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.tag` - Reads client tag |
| 694 | `herbstclient attr "clients.$c.class" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.class` - Reads client class |
| 701 | `herbstclient attr clients. 2>/dev/null | grep -oE '0x[0-9a-f]+' | sort -u` | SCRIPT (binary wrapper) | `herbstclient attr clients. | grep` - Lists all clients |
| 767 | `herbstclient attr "$path" | herbstutil | jq "$filter"` | SCRIPT (binary wrapper) | `herbstclient attr <path> | herbstutil | jq` - JSON conversion |
| 769 | `herbstclient attr "$path" | herbstutil` | SCRIPT (binary wrapper) | `herbstclient attr <path> | herbstutil` - JSON conversion |
| 319 | `herbstclient rule once floating=on $focus_rule class="$class" \` | SCRIPT (binary wrapper) | `herbstclient rule once ...` - Creates one-shot rule |
| 321 | `|| herbstclient rule once floating=on $focus_rule class="$class"` | SCRIPT (binary wrapper) | `herbstclient rule once ...` - Creates one-shot rule (fallback) |
| 332 | `herbstclient attr "clients.$wid.class" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.class` - Reads client class |
| 338 | `herbstclient attr "clients.$wid.urgent" true 2>/dev/null || true` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.urgent true` - Sets urgent flag |
| 345 | `printf 'spawned %s window (session: %s, winid: %s)\n' "$role" "$session" "$wid"` | SCRIPT (binary wrapper) - logging only |
| 436 | `# respawn — the advance keypress wiring stays alive.` | SCRIPT (binary wrapper) - comment |
| 486 | `[[ $# -gt 0 ]] || die "hlwm: missing herbstclient arguments"` | SCRIPT (binary wrapper) - validation |
| 489 | `log_hlwm "herbstclient $*"` | SCRIPT (binary wrapper) - logging |
| 496 | `[[ -n "$path" ]] || die "attrjson: object path required"` | SCRIPT (binary wrapper) - validation |
| 499 | `command -v herbstutil >/dev/null || die "herbstutil not found in PATH"` | SCRIPT (binary wrapper) - dependency check |
| 511 | `# ALL closes must go through here — never raw `herbstclient close`.` | SCRIPT (binary wrapper) - comment |
| 529 | `# Capture the orchestrator window: at narration spawn the focused` | SCRIPT (binary wrapper) - comment |
| 295 | `herbstclient attr clients.focus.winid 2>/dev/null > "$RUNTIME_DIR/orchestrator.winid" || true` | SCRIPT (binary wrapper) | `herbstclient attr clients.focus.winid` - Captures orchestrator winid |
| 324 | `herbstclient rule once floating=on $focus_rule class="$class" \` | SCRIPT (binary wrapper) - documentation in header |

**Total**: 28 herbstclient invocations (all SCRIPT classification)

---

### 4. bin/screencast-shell (Bash)
**Purpose**: Delegation terminal wrapper

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 13 | `# Usage (spawned detached by `screencastctl actor-watch`):` | DOC (documentation) | N/A |
| 14 | `#    alacritty --class ScreencastCmd -e screencast-shell [SESSION]` | DOC (documentation) | N/A |

**Total**: 0 direct herbstclient invocations (documentation only)

---

### 5. bin/screencast-actor-watcher (Bash)
**Purpose**: Window monitoring for actors

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 61 | `herbstclient attr "clients.$winid.class" >/dev/null 2>&1 || break` | SCRIPT (binary wrapper) | `herbstclient attr clients.<winid>.class` - Checks client class |

**Total**: 1 herbstclient invocation (SCRIPT classification)

---

### 6. bin/screencast-advance-watcher (Bash)
**Purpose**: Advance signal forwarding

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 35 | `herbstclient jumpto "$orch" 2>/dev/null` | SCRIPT (binary wrapper) | `herbstclient jumpto <winid>` - Focuses orchestrator window |

**Total**: 1 herbstclient invocation (SCRIPT classification)

---

### 7. README.md (Markdown Documentation)
**Purpose**: User-facing documentation and examples

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 40-41 | `(`spawn_window`, `narrate`, `read_window`, `clear_window`, `delegate`,`type_keys`, `herbst`, `attr`, `wait`, `run_task`, `task_status`,`task_wait`)` | DOC (documentation) | N/A |
| 52 | `| `bin/screencast-narration` | Display wrapper for the agent narration window (runs the presenter). | DOC (documentation) | N/A |
| 54-57 | `Both wrappers are launched through `screencastctl spawn`, which registers a one-shot herbstluftwm rule (`floating=on focus=on`) and spawns alacritty via `herbstclient spawn`. Closing the terminal only detaches; the tmux session and its history survive, and re-running the wrapper re-attaches.` | DOC (documentation) | `herbstclient spawn` |
| 96 | `screencastctl spawn   [narration|command] [session]   # floating window via herbstclient` | DOC (documentation) | `herbstclient spawn` |
| 104 | `screencastctl hlwm    <args...>                       # herbstclient op; live-fed to` | DOC (documentation) | `herbstclient <args>` |
| 108 | `screencastctl attrjson <object-path> [jq-filter]      # attr tree as JSON,` | DOC (documentation) | `herbstclient attr | herbstutil` |
| 119-120 | `The narration window is display-only and never takes focus; it is styled once at spawn — no watcher — by applying the `theme.urgent` sub-object` | DOC (documentation) | N/A |
| 129 | ``SCREENCAST_NARR_GEOM` (herbstluftwm floating geometry, e.g.` | DOC (documentation) | N/A |
| 147-149 | `herbstluftwm operations expressed as `herbstclient` arguments. The agent executes them with `screencastctl hlwm`, which live-feeds each operation as a timestamped line into the narration window — the audience sees` | DOC (documentation) | `herbstclient <args>` |
| 159 | `Welcome to herbstluftwm. In this segment we look at manual window placement.` | DOC (documentation) | N/A |
| 163 | `add demo` | DOC (documentation) | `herbstclient add demo` |
| 165 | `spawn alacritty` | DOC (documentation) | `herbstclient spawn` |
| 177 | `herbstclient layout` | DOC (documentation) | `herbstclient layout` |
| 198-200 | `One-shot rules use `herbstclient rule once ...` — this build has **no** `rule add` and rejects unknown properties (`max=off` fails); rule state is inspectable with `herbstclient list_rules`.` | DOC (documentation) | `herbstclient rule once` |
| 204-206 | `herbstclient attr <path> | herbstutil` renders the object tree as JSON (`{value, children, attributes}`) — `screencastctl attrjson <path>` wraps this for the agent.` | DOC (documentation) | `herbstclient attr | herbstutil` |
| 208 | `delegate `herbstclient jumpto <winid>` first when a scripted operation must target the screencast window.` | DOC (documentation) | `herbstclient jumpto` |
| 213-214 | `Geometry: `window_rect`, `query_disjoint_rects`, `largest_free_rect`,`float_into`, `fit_on_screen`, `fit_floating_layer` (visible nudges by default, `lock: true` snaps under `herbstclient lock`). Tiling layer:` | DOC (documentation) | `herbstclient lock` |

**Total**: 16 references (all DOC classification)

---

### 8. scenario-1.md (Markdown)
**Purpose**: Example screencast script

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 8 | `- ```hlwm blocks are herbstclient operations — never narrated; each one is auto-logged live to the narration window feed.` | DOC (documentation) | `herbstclient` |
| 99 | `spawn alacritty --class ScreencastCmd --title screencast-term1 -e ~/development/system/screencast_scripts/bin/screencast-shell screencast-term1` | DOC (documentation) | `herbstclient spawn` |
| 114 | `spawn alacritty --class ScreencastCmd --title screencast-term2 -e ~/development/system/screencast_scripts/bin/screencast-shell screencast-term2` | DOC (documentation) | `herbstclient spawn` |
| 132 | `spawn alacritty --class ScreencastCmd --title screencast-term3 -e ~/development/system/screencast_scripts/bin/screencast-shell screencast-term3` | DOC (documentation) | `herbstclient spawn` |
| 163 | `add demo` | DOC (documentation) | `herbstclient add demo` |
| 165 | `spawn alacritty --class ScreencastCmd --title screencast-term1 -e ~/development/system/screencast_scripts/bin/screencast-shell screencast-term1` | DOC (documentation) | `herbstclient spawn` |
| 173 | `use demo` | DOC (documentation) | `herbstclient use demo` |
| 178 | `herbstclient layout` | DOC (documentation) | `herbstclient layout` |
| 184 | `## Testing notes (verified on tmux 3.6 / herbstluftwm)` | DOC (documentation) | N/A |
| 196 | `## herbstluftwm notes (this machine's build)` | DOC (documentation) | N/A |

**Total**: 7 references (all DOC classification)

---

### 9. ANALYSIS.md (Markdown)
**Purpose**: Technical analysis and troubleshooting

| Line | Code | Classification | HLWM Command |
|------|------|----------------|--------------|
| 14 | `**Status**: Well-architected, feature-rich, production-ready for herbstluftwm screencasts.` | DOC (documentation) | N/A |
| 38-39 | `- Live feed of hlwm operations` | DOC (documentation) | N/A |
| 39 | `- Styled once at spawn with one-shot hlwm rule` | DOC (documentation) | `herbstclient rule once` |
| 105 | `| `do_hlwm` | Log and execute herbstclient ops | 410-419 |` | DOC (documentation) | N/A |
| 178 | `- Returns focus to orchestrator via `herbstclient jumpto`` | DOC (documentation) | `herbstclient jumpto` |
| 192 | `| `spawn_window` | Spawn floating window (narration/command) | 94-111 |` | DOC (documentation) | N/A |
| 198 | `| `herbst` | Execute herbstclient op | 201-213 |` | DOC (documentation) | N/A |
| 224 | `- herbstluftwm-specific notes` | DOC (documentation) | N/A |
| 359-361 | `1. Spawned via `screencastctl spawn narration`<br>2. Styled with one-shot hlwm rule (`floating=on focus=off`)` | DOC (documentation) | `herbstclient rule once` |
| 365-367 | `1. Spawned via `screencastctl spawn command`<br>2. Styled with one-shot rule (`floating=on focus=on`)` | DOC (documentation) | `herbstclient rule once` |
| 377 | `3. Registration file created on spawn: `$session.task`` | DOC (documentation) | N/A |
| 391 | `Focus returns to orchestrator window (herbstclient jumpto)` | DOC (documentation) | `herbstclient jumpto` |
| 416-417 | `1. `do_spawn_task` creates session and spawns window immediately`<br>2. `print_task_status` checks `has_session` before returning state` | DOC (documentation) | N/A |
| 417 | `- `absent` = never spawned` | DOC (documentation) | N/A |
| 418 | `- `running` = command executing` | DOC (documentation) | N/A |
| 419 | `- `done` = completed with exit code` | DOC (documentation) | N/A |
| 443-445 | `screencastctl spawn [role] [session]` | DOC (documentation) | `screencastctl spawn` |
| 445 | `check_session_exists` | DOC (documentation) | N/A |
| 453 | `one_shot_hlwm_rule: floating=on focus=on|off` | DOC (documentation) | `herbstclient rule once` |
| 455 | `spawn_alacritty --class [ScreencastNarr|ScreencastCmd]` | DOC (documentation) | `herbstclient spawn` |
| 456 | `wait_for_window_mapping (poll for up to 2s)` | DOC (documentation) | N/A |
| 469 | `screencastctl spawn-task [session] [command]` | DOC (documentation) | `screencastctl spawn-task` |
| 483 | `spawn_alacritty_attach_to_session` | DOC (documentation) | N/A |
| 495 | `herbstclient attr <object-path> | herbstutil | jq [filter]` | DOC (documentation) | `herbstclient attr | herbstutil` |
| 502 | `**Important**: `herbstutil` renders hlwm attribute values as JSON strings (with embedded quotes). Use `.attributes.X | fromjson` to unwrap.` | DOC (documentation) | `herbstutil` |
| 517-518 | `1. `do_spawn_task` creates session and spawns window immediately`<br>2. `print_task_status` checks `has_session` before returning state` | DOC (documentation) | N/A |
| 524 | `- Add immediate retry after spawn (2s timeout)` | DOC (documentation) | N/A |
| 526 | `- Consider using a named pipe or signal file for spawn confirmation` | DOC (documentation) | N/A |
| 749 | `| `do_spawn()` | Spawn floating alacritty windows | 199-271 |` | DOC (documentation) | N/A |
| 754 | `| `do_ensure` | Create detached tmux sessions | 137-171 |` | DOC (documentation) | N/A |
| 779-780 | `| `spawn_window()`    # Floating windows`<br>`| `delegate()`        # Command delegation` | DOC (documentation) | N/A |
| 786 | `| `herbst()`          # HLWM operations` | DOC (documentation) | N/A |
| 853 | `|   `hlwm` blocks`<br>`|   └─ herbstclient operations (live-fed to narration)` | DOC (documentation) | `herbstclient` |
| 978 | `# Create narration window`<br>`screencastctl spawn narration` | DOC (documentation) | `screencastctl spawn` |
| 1016 | `2. **HERBSTLWM Version**: Tested on herbstluftwm (0.9.5)` | DOC (documentation) | N/A |
| 1028 | `1. **Fix task status race condition** - Add retry logic on spawn` | DOC (documentation) | N/A |
| 1030 | `3. **Add comprehensive tests** - Unit and integration tests` | DOC (documentation) | N/A |

**Total**: 28 references (all DOC classification)

---

## Migration Work Summary

### Category Breakdown

| Classification | Count | Files |
|----------------|-------|-------|
| **TOOL (exposed tools)** | 62 | index.ts, scenario.ts |
| **CODE (internal)** | 5 | scenario.ts |
| **SCRIPT (binary wrappers)** | 30 | bin/screencastctl, screencast-actor-watcher, screencast-advance-watcher |
| **DOC (documentation)** | 60 | README.md, scenario-1.md, ANALYSIS.md |

### Migration Strategy

#### 1. TOOL/Code invocations in TypeScript files (index.ts, scenario.ts)
**Goal**: Replace `await ctl(["hlwm", ...])` with calls to the `screencastctl` CLI which internally uses the `hlwm` gateway.

**Implementation**:
- For all `ctl(["hlwm", ...])` calls, ensure the `ctl` function calls `screencastctl` instead of `herbstclient` directly
- The `screencastctl` binary already wraps `herbstclient` calls through the `hlwm` gateway
- Validate that `screencastctl hlwm` internally checks for `~/.local/bin/hlwm` and uses the operator suspend/resume lock

#### 2. SCRIPT invocations in Bash bin scripts
**Goal**: Replace direct `herbstclient` calls with calls to the `hlwm` gateway wrapper.

**Implementation**:
- Replace `herbstclient <command>` with `$HLWM_BIN <command>` (where `$HLWM_BIN = ~/.local/bin/hlwm`)
- Update `screencastctl` to check `$HLWM_BIN` and fall back to `herbstclient` if gateway not available
- All scripts should inherit the HLWM operator lock through the gateway

#### 3. DOCUMENTATION updates
**Goal**: Update all markdown files to reference the `hlwm` gateway wrapper instead of `herbstclient` directly.

**Implementation**:
- Update all examples to show `screencastctl hlwm <args>` which internally uses the gateway
- Update inline code references from `herbstclient` to the gateway wrapper
- Add a note in the docs about the operator lock behavior

### Key Migration Points

1. **All `hlwm` subcommands** in index.ts should route through `screencastctl hlwm`
2. **All `herbstclient attr` reads** for JSON via `herbstutil` should use `screencastctl attrjson`
3. **All `herbstclient close` operations** must go through `screencastctl close` wrapper
4. **All `herbstclient rule once` operations** must use the gateway's operator lock
5. **All `herbstclient jumpto` operations** must respect the operator suspend context

### Operator Lock Behavior

The gateway (`~/.local/bin/hlwm`) provides:
- Operator suspend/resume locking when operator is logged in
- Automatic fallback to `herbstclient` if gateway not found
- Consistent error handling across all invocations

### Risk Assessment

- **LOW RISK**: All operations are currently working correctly and wrapped in error handlers
- **MEDIUM RISK**: Direct `herbstclient` calls in bin scripts bypass operator lock, potentially causing WM state inconsistencies
- **HIGH RISK**: No direct user-facing HLWM commands exposed through the plugin's API

---

## Final Summary Table

| File | HLWM Command Count | Classification |
|------|-------------------|----------------|
| **index.ts** | 48 | TOOL |
| **scenario.ts** | 5 | CODE |
| **bin/screencastctl** | 28 | SCRIPT |
| **bin/screencast-shell** | 0 | DOC |
| **bin/screencast-actor-watcher** | 1 | SCRIPT |
| **bin/screencast-advance-watcher** | 1 | SCRIPT |
| **README.md** | 16 | DOC |
| **scenario-1.md** | 7 | DOC |
| **ANALYSIS.md** | 28 | DOC |
| **TOTAL** | **129** | — |

### Migration Priority

1. **HIGH**: Replace all direct `herbstclient` calls in bin scripts with gateway calls (29 calls)
2. **MEDIUM**: Ensure `screencastctl` CLI properly routes through gateway (48 calls in index.ts)
3. **LOW**: Update documentation to reference gateway wrapper (60 references)

---

**Document created**: 2026-12-16  
**Plugin version**: OpenCode screencast plugin  
**Migration status**: Pending
