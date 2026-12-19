#!/bin/sh
# Background half of the once-a-day update check (see shell/update-check.sh, which starts it).
# Asks the framework's remote for its release tags and writes a one-line notice to
# ${XDG_CACHE_HOME:-~/.cache}/gityourshtuff/available when a newer release is out, or removes
# the notice when there is none. It changes nothing in your repo or the framework.
#
# POSIX sh on purpose: it runs from every shell's startup, before shtuff is loaded. It never
# prompts (GIT_TERMINAL_PROMPT=0), so a remote that wants a password just ends the check.

fw="${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}"
state="${XDG_CACHE_HOME:-$HOME/.cache}/gityourshtuff"
mkdir -p "$state" || exit 0

current="$(git -C "$fw" describe --tags --exact-match 2>/dev/null)" || current=""
tags="$(GIT_TERMINAL_PROMPT=0 git -C "$fw" ls-remote --tags --refs --sort=-v:refname origin 'v*' 2>/dev/null \
    | sed 's#.*refs/tags/##' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$')" || tags=""
[ -n "$tags" ] || exit 0          # offline, or no releases: say nothing, keep any old notice

newest="$(printf '%s\n' "$tags" | head -n 1)"
msg=""
case "$current" in
    v[0-9]*.[0-9]*.[0-9]*)
        series="${current#v}"; series="${series%.*}"
        patch="$(printf '%s\n' "$tags" | grep -F "v$series." | head -n 1)"
        if [ -n "$patch" ] && [ "$patch" != "$current" ]; then
            msg="$patch is out (fixes for $current); update with: dot-update"
        elif [ "$newest" != "$current" ] && printf '%s\n' "$tags" | grep -qxF "$current"; then
            msg="$newest is out (you have $current); read its MIGRATION.md notes, then: dot-update --upgrade"
        fi
        ;;
    *)
        msg="the framework isn't pinned to a release; pin it with: dot-update --upgrade $newest"
        ;;
esac

if [ -n "$msg" ]; then
    printf '%s\n' "$msg" >"$state/available.tmp" && mv "$state/available.tmp" "$state/available"
else
    rm -f "$state/available"
fi
