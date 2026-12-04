# wsl — the WSL env fragment (dots/wsl metapackage; OPT-IN: the wsl
# package is deliberately NOT in stows.required — machines opt in with
# `make stow-wsl` and configure further per machine).
# Sourced by ~/.config/exports's exports.d loader in every shell on
# machines that stowed the package; guarded by check-wsl so a non-WSL
# host that opted in anyway stays clean.
if [ -x "$HOME/.local/bin/check-wsl" ] && "$HOME/.local/bin/check-wsl"; then
    # DISPLAY FALLBACK ONLY: localhost:0.0 when the shell has none.
    # An ALREADY-SET DISPLAY wins — the authoritative value is the one
    # check-x-server persisted to the user manager (it probes and finds
    # the live server, e.g. localhost:1.0 when :0 is bind-ghosted).
    # Overriding it here poisoned shells AND hlwm's autostart: every
    # herbstclient hung in SYN-SENT on a dead :0 (2026-12-01 outage).
    : "${DISPLAY:=localhost:0.0}"
    export DISPLAY
    # VcXsrv/X11 through WSL: force software GL rendering.
    # LIBGL_ALWAYS_INDIRECT deliberately NOT set: indirect GLX through
    # VcXsrv segfaults wgpu/glutin and WebKit GL paths (alacritty and
    # luakit die with SIGSEGV at startup). LIBGL_ALWAYS_SOFTWARE alone
    # routes through llvmpipe and works.
    export LIBGL_ALWAYS_SOFTWARE=true
    # Firefox GPU path: WebRender over X11 EGL — verified alive with
    # software GL (WebRender falls back to SWGL when EGL has no GPU).
    export MOZ_WEBRENDER=1
    export MOZ_X11_EGL=1
    # Gecko X11 input: use the XInput2 extension (touchpad smooth
    # scrolling / touch events). Standard dotfiles convention; pairs
    # with dom.w3c_touch.events.enabled in the profile prefs.js.
    export MOZ_USE_XINPUT2=1
    # BROWSER -> the runtime-conditional wrapper (dots/wsl)
    export BROWSER="firefox"
    # Allows VS Code usage within the X11
    export DONT_PROMPT_WSL_INSTALL=true
    # X-Generic: keep xdg-open OFF its WSL branch. With
    # XDG_CURRENT_DESKTOP empty, xdg-open (xdg-utils >= 1.2) detects
    # the WSL kernel (/proc/version microsoft) + explorer.exe on PATH
    # and routes EVERY open through `explorer.exe <wslpath>` — the
    # Windows side, which knows nothing of the FreeDesktop mime
    # associations (a .deb opened by sff/xdg-open never reached
    # gdebi). X-Generic is the menu-spec-recognized value that maps
    # to xdg-open's `generic` DE — the mimeapps.list-correct path
    # (verified live: sff -> xdg-open -> gdebi.desktop -> gdebi-gtk).
    # This is a REAL Linux GUI session (herbstluftwm on VcXsrv); the
    # Windows interop stays available through BROWSER's wrapper.
    export XDG_CURRENT_DESKTOP=X-Generic
fi
