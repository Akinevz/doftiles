#!/bin/bash
# Proves the seven checks of the rigor guard (depends/.local/bin/rigor) on
# failing and passing samples. Run it after changing the guard:
#   sh depends/.local/share/rigor/proof.sh
set -uo pipefail
DOTS="$(cd "$(dirname "$0")/../../../.." && pwd)"
RIGOR="$DOTS/depends/.local/bin/rigor"
T=$(mktemp -d /tmp/opencode/rigor-sample.XXXXXX)
G="git -C $T -c user.name=sample -c user.email=sample@example.invalid"
# A sample home directory, assembled from two halves so that this file does
# not itself contain one written out (the fifth check would flag it).
SAMPLE_HOME="/ho""me/alice"
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got [$2] want [$3]"; fail=1; fi; }

new_repo() {
    rm -rf "$T"/* "$T"/.git
    git -C "$T" init -q
    # the generic line: never the name of the current user (see the last section)
    git -C "$T" checkout -q -b main
    cp "$DOTS/Makefile" "$DOTS/README.md" "$T/"
    $G add -A
    $G commit -q -m base
}
out() { sh "$RIGOR" "$T" 2>&1; }
count() { out | grep -cE "$1"; }

# ---- the clean sample: everything passes ----
new_repo
check "clean sample: eight checks pass" "$(count '^ok ')" 8
check "clean sample: nothing fails" "$(count '^FAIL ')" 0
check "clean sample exits 0" "$(out >/dev/null; echo $?)" 0

# ---- checks 1, 2 and 5: a tracked credentials file, a unit and a config
# with a home directory written out ----
mkdir -p "$T/a" "$T/units"
printf '{"token":"x"}\n' > "$T/a/credentials.json"
printf 'ExecStart=%s/bin/x\n' "$SAMPLE_HOME" > "$T/units/one.service"
printf 'path = "%s/x"\n' "$SAMPLE_HOME" > "$T/config.ini"
$G add -A && $G commit -q -m bad
check "credentials: a tracked credentials.json fails" "$(count '^FAIL tracked-credentials:')" 1
check "credentials: the file is named" "$(count 'a/credentials.json')" 1
check "unit home path: a written-out home directory fails" "$(count '^FAIL unit-home-paths:')" 1
check "unit home path: file and line are named" "$(count '^FAIL unit-home-paths:.*units/one.service:1:')" 1
check "home paths: a written-out home directory anywhere fails" "$(count '^FAIL home-paths:.*config.ini')" 1
check "the three failures leave the other checks alone" "$(count '^ok ')" 5
check "the sample exits 1" "$(out >/dev/null; echo $?)" 1

# ---- the user's own branch: personal checks report in green and pass ----
USER_BRANCH=$(id -un)
if [ "$USER_BRANCH" = main ]; then
    echo "skip  the current user is called 'main'; the user-branch case cannot be told apart here"
else
    git -C "$T" checkout -q -b "$USER_BRANCH"
    res=$(out); rc=$?
    check "user branch: the two personal findings are reported as allowed" "$(printf '%s\n' "$res" | grep -c 'user  ')" 2
    check "user branch: the report is coloured green" "$(printf '%s\n' "$res" | grep -c $'\033\[32muser ')" 2
    check "user branch: credentials still fail" "$(printf '%s\n' "$res" | grep -c '^FAIL tracked-credentials:')" 1
    check "user branch: a tracked credentials file still exits 1" "$rc" 1
    rm "$T/a/credentials.json"
    $G add -A && $G commit -q -m no-credentials
    check "user branch: with no credentials file the guard passes" "$(out >/dev/null; echo $?)" 0
    git -C "$T" checkout -q main
fi

rm "$T/a/credentials.json"
printf 'ExecStart=%%h/.local/bin/x\n' > "$T/units/one.service"
printf 'path = "$HOME/x"\n' > "$T/config.ini"
printf 'past finding: %s/x\n' "$SAMPLE_HOME" > "$T/RIGOR.md"
$G add -A && $G commit -q -m good
check "unit home path: the %h form passes" "$(count '^ok   unit-home-paths')" 1
check "home paths: a variable passes and RIGOR.md is exempt" "$(count '^ok   home-paths')" 1
mkdir -p "$T/b"
printf '{"token":"x"}\n' > "$T/b/credentials.json"
check "credentials: an untracked copy does not trip the guard" "$(count '^ok   tracked-credentials')" 1
rm -rf "$T/b"

# ---- checks 6 and 7: a personal package and a tracked git identity ----
mkdir -p "$T/poolside/a"
printf 'x\n' > "$T/poolside/a/settings.yaml"
printf 'poolside\n' > "$T/stow.depends"
printf 'A User\nuser@example.invalid\n' > "$T/shell.my-credentials.tmp"
mkdir -p "$T/shell" && mv "$T/shell.my-credentials.tmp" "$T/shell/.my-credentials"
$G add -A -f && $G commit -q -m personal
check "personal packages: a tracked poolside file fails" "$(count '^FAIL personal-packages:.*poolside/a/settings.yaml')" 1
check "personal packages: a stow list entry for it fails" "$(count '^FAIL personal-packages:.*stow.depends:poolside')" 1
check "git identity: a tracked identity file fails" "$(count '^FAIL git-identity-untracked:')" 1
$G rm -q -r --cached poolside stow.depends shell/.my-credentials >/dev/null 2>&1
rm -rf "$T/poolside" "$T/stow.depends" "$T/shell"
$G commit -q -m generic
check "personal packages: an absent poolside passes" "$(count '^ok   personal-packages')" 1
check "git identity: an untracked identity file passes" "$(count '^ok   git-identity-untracked')" 1

# ---- check 3: a make command in the README that is not a target ----
cp "$DOTS/README.md" "$T/README.md"
printf '\nmake no-such-target\n' >> "$T/README.md"
check "readme targets: an unknown target fails and is named" "$(count '^FAIL readme-make-targets:.* no-such-target')" 1
cp "$DOTS/README.md" "$T/README.md"
printf 'See `make stow` and `make all`.\n' >> "$T/README.md"
check "readme targets: targets defined together on one line pass" "$(count '^ok   readme-make-targets')" 1

# ---- check 4: a reload recipe that no longer skips the X server ----
sed -i 's/check-x-server|xwayland) :;;/check-x-server) :;;/' "$T/Makefile"
check "livereload: a recipe that restarts xwayland fails" "$(count '^FAIL livereload-keeps-x-server')" 1
cp "$DOTS/Makefile" "$T/Makefile"
check "livereload: the real recipe passes" "$(count '^ok   livereload-keeps-x-server')" 1

# ---- check 8: a malformed override comment in system.depends ----
printf '#notify-send @@\n#notify-send @libnotify-bin\n# a prose note that mentions @work\n' > "$T/system.depends"
$G add -f system.depends >/dev/null 2>&1
check "overrides: a line with the sigil shape and no package fails" "$(count '^FAIL manifest-overrides:.*notify-send @@')" 1
printf '#notify-send @libnotify-bin\n#notify-send@manjaro @libnotify\n# herbctl herbctl/.local/share/herbctl\n# a prose note that mentions @work\n' > "$T/system.depends"
check "overrides: the plain, the target-qualified and prose comments pass" "$(count '^ok   manifest-overrides')" 1

rm -rf "$T"
exit $fail
