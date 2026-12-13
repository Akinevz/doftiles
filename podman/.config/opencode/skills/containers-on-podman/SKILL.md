---
name: containers-on-podman
description: Build and run Linux containers through the dots podman wrapper — on WSL, when the Windows side has podman.exe, a build is opportunistically run on the Windows host and the image copied back, while runs stay local so bind mounts work. Use when asked to build, run, tag, save or load an image or container, when a project Makefile drives docker/podman (e.g. cinnamon-print make png / make pdf), or when docker is missing on a machine.
---

# Containers on podman (dots `podman` package)

`~/.local/bin/podman` and `~/.local/bin/docker` are the dots wrapper
(stowed from the `podman` package; OPT-IN — a machine enables it with
`make stow-podman`, the package is not in `stow.depends`). Both names
run the real `/usr/bin/podman`.

## What the wrapper does

- **Under WSL with `podman.exe` reachable, `build` goes to the Windows
  host** (opportunistic): it runs
  `podman.exe build` (the Windows podman machine), then
  `podman.exe save <tag> | /usr/bin/podman load`, so the image is in the
  local store when the command returns. The host needs Podman installed
  and its machine running (`podman.exe machine list`).
- **Everything else is local**: `run`, `exec`, `images`, `save`,
  `compose`… go to `/usr/bin/podman` unchanged. A local run shares this
  distro's filesystem, so `-v "$PWD":/work` bind mounts work. Do NOT
  point a remote docker/podman at the host machine to run containers:
  it resolves bind-mount paths on its own side and cannot see the repo.
- **Not WSL, or no podman.exe**: the build runs locally.

## Rules for agents

1. Call `podman` (or `docker`) as usual; do not special-case the host.
   `docker`-style flags accepted by podman's CLI work through the
   `docker` name.
2. A forwarded build needs `-t/--tag <name>` — an unnamed image cannot
   be copied back. Without a tag the build is local.
3. The build context is the last argument (default `.`) and must live
   on a path `wslpath -w` can translate. A Dockerfile piped on stdin
   (`-f -`) is not supported on the Windows route.
4. Knobs: `PODMAN_WIN_BUILD=0` forces a local build under WSL.
   Under rootless podman, `run`/`create` get `--userns=keep-id` inserted:
   the container runs AS THE HOST USER, so files it writes into a bind
   mount belong to the host user (a root-in-container write or a chown to
   a fixed uid would otherwise land in the subordinate range, e.g.
   166535, and the host user cannot overwrite them). A container step
   that needs root inside opts out with `PODMAN_WRAPPER_KEEP_ID=0` (or
   its own `--userns=…`) — and must then hand files back as uid 0.
5. Image copies are as large as the image: a multi-GB image adds a
   `save | load` pass to every build. Say so when a build is slow.
6. If `/usr/bin/podman` is missing, the wrapper exits 127: `podman` is a
   `wm.depends` requirement — ask the user to run `make add-packages`
   in `~/dots` (never run raw sudo apt yourself).
7. Images built on Windows live on the Windows machine's store too;
   prune there with `podman.exe image prune` when disk matters.

## Project Makefiles

A Makefile that runs containers through a `DOCKER ?= docker` variable
works unchanged on an opted-in machine: `~/.local/bin/docker` is on PATH
ahead of `/usr/bin`. Prefer setting the variable explicitly where the
Makefile documents it (`DOCKER=podman`).

## Checking it works

```sh
podman info --format '{{.Host.Security.Rootless}}'   # local rootless store
printf 'FROM alpine:3\n' > /tmp/opencode/Containerfile
podman build -t dots-wrapper-smoke /tmp/opencode     # WSL: "building on the Windows host"
podman run --rm dots-wrapper-smoke true
podman rmi dots-wrapper-smoke; podman.exe rmi dots-wrapper-smoke
```
