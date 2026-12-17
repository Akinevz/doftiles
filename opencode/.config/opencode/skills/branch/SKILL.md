---
name: branch
description: hand the task currently being worked on to a subagent
---

# Skill: branch — delegating the current task

Two delegation modes exist. Choose based on what the user needs:

## 1. Background delegation (no visible window)

Use the `subagent` tool with the `general` agent. The work runs in the
background; the user gets a notification when it completes. Good for
research, analysis, or file edits that don't need live observation.

## 2. Visible TUI delegation (a model in its own terminal)

Use `launch_alacritty` to spawn an `opencode mini` session. The user
gets a live TUI window they can watch and interact with. Good for
maintenance passes, reviews, or any work the user wants to observe.

**Load the `spawn-directory` skill** for the full procedure — it
documents model resolution, command construction, window placement,
and quoting rules. The short version:

```bash
# 1. Resolve the model: tools.opencode.models({ query: "..." })
# 2. Spawn:
launch_alacritty --urgent --bind -d <workdir> \
  "opencode mini --model <provider/model> --agent general -p '<task>'"
# 3. Tile: herbctl tile <winid>, then shift into the target frame
# 4. Jump back to your own window
```

**Never use `delegate-executor`** for visible terminal work — it runs
in the background and cannot spawn WM windows. Never use `opencode
run` when a visible session is wanted — `run` is headless. Always
look up model IDs with `tools.opencode.models`, never guess.
