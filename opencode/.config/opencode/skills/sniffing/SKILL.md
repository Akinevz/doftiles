---
name: sniffing
description: >
  Workspace-focus discipline for agents: whenever an agent uses the hlwm
  `use` instruction to focus a workspace (tag) other than the one its own
  client lives on, it must immediately spawn a notification titled with its
  OpenCode session title — text "sniffing...", or "sniff pending..." when
  another agent already holds the tag focus (the notifications act as a
  mutex) — no timeout, no action handler; and it must return focus to its
  own client's workspace before the turn completes, dismissing the
  notification and releasing the mutex. Load this skill before issuing any
  herbstclient `use` command.
---

# Skill: sniffing — agent workspace-focus discipline

Any agent that switches the hlwm view with `herbstclient use <tag>` while
its own client sits on a different tag is **sniffing** — browsing a
workspace that belongs to the human or to another agent. The human must
see it happening, and the agent must not leave focus behind.

## The discipline (in order)

1. **Record the home tag and the session title** before switching (the
   agent's client holds focus at turn start; its title is
   `OC | <session title>`):

   ```sh
   home=$(herbstclient attr tags.focus.name)
   session_title=$(herbstclient attr clients.focus.title | sed 's/^OC | //')
   ```

2. **Mutex check — multiple agents may sniff concurrently.** The presence
   of another agent currently holding the tag focus acts as a mutex:
   a live sniff-lock means the second agent is *pending*, not sniffing:

   ```sh
   lock=/tmp/opencode/notifications/sniff-lock
   if [ -f "$lock" ] && kill -0 "$(head -1 "$lock")" 2>/dev/null; then
     text="sniff pending..."
   else
     text="sniffing..."
   fi
   ```

3. **Spawn the notification** (no timeout, no action handlers), titled
   with the session title, then register the lock (agent pid + id):

   ```sh
   notif_id=$(dunstify -p -t 0 "$session_title" "$text")
   printf '%s\n%s\n' "$$" "$notif_id" > "$lock"
   ```

   - `-p` prints the notification id (save it in the lock)
   - `-t 0`: **no timeout** — it stays until explicitly dismissed
   - **no action handlers**: it is a presence marker, not a button

4. **Do the work on the visited workspace** — read-only sniffing is the
   point; mutating another workspace from here is out of scope and out
   of manners.

5. **Return focus to the home tag before the turn completes** — work
   finished, a question handed back to the user, or the loop otherwise
   wrapping up:

   ```sh
   herbstclient use "$home"
   ```

6. **Dismiss the notification and release the mutex** after returning
   focus:

   ```sh
   dunstctl close-all
   rm -f "$lock"
   ```

## Mutex semantics

- The lock file (`/tmp/opencode/notifications/sniff-lock`) is the mutex:
  first agent in writes it, agents arriving while it is live announce
  themselves as **pending** instead.
- A dead agent's lock self-heals: step 2 checks the lock's pid — if the
  process is gone, the mutex is treated as free.
- The dismissal step releases the mutex; every sniffing agent runs it
  before its turn completes, even when the turn is interrupted
  (best-effort counts).

## Why

- The notification is the human's only signal that some agent is looking
  around outside the workspace they are looking at — the session title
  tells them WHO, and the pending state tells them somebody is queued.
- The agent that switched is the only party that knows it did; the skill
  makes returning focus part of the turn, not an afterthought.
- Engage's companion TUI has its own presence watcher (show/dismiss on
  project-tag focus) — this skill covers the agent's own client window,
  which no other component watches.

## Notes

- If the agent's client lives on the SAME tag it is switching to, no
  notification is needed (that is not sniffing).
- The dismissal step is shared and closes all notifications — spawn
  late, dismiss early, keep the overlap small.
- The engage monitor routine and the turn-end focus hooks handle the
  companion windows; this skill is about the agent's `use` calls alone.
