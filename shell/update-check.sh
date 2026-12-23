# Once-a-day update check, sourced by rc.sh in interactive shells. POSIX sh, and it never
# waits on the network:
#
#   - At most once a day, it starts lib/check-update.sh in the background. That asks the
#     framework's remote for its release tags (git ls-remote, which changes nothing locally)
#     and writes a one-line notice to the state folder if a newer release is out.
#   - If a notice is waiting and none was shown today, it prints it, once. Other terminals
#     opened the same day stay quiet.
#
# Nothing is ever updated here; run dot-update for that. Turn the check off with
# GITYOURSHTUFF_UPDATE_CHECK=off in ~/.config/shell/env.sh. State lives in
# ${XDG_CACHE_HOME:-~/.cache}/gityourshtuff: checked and notified (dates) and available (the notice).

if [ "${GITYOURSHTUFF_UPDATE_CHECK:-on}" != off ] && [ -t 2 ] \
    && [ -e "${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/.git" ]; then
    _gys_state="${XDG_CACHE_HOME:-$HOME/.cache}/gityourshtuff"
    _gys_today="$(date +%Y%m%d)"

    _gys_last=""
    if [ -r "$_gys_state/notified" ]; then read -r _gys_last <"$_gys_state/notified" || true; fi
    if [ -s "$_gys_state/available" ] && [ "$_gys_last" != "$_gys_today" ]; then
        _gys_msg=""
        read -r _gys_msg <"$_gys_state/available" || true
        [ -z "$_gys_msg" ] || printf 'gityourshtuff: %s\n' "$_gys_msg" >&2
        printf '%s\n' "$_gys_today" >"$_gys_state/notified" 2>/dev/null || true
    fi

    _gys_last=""
    if [ -r "$_gys_state/checked" ]; then read -r _gys_last <"$_gys_state/checked" || true; fi
    if [ "$_gys_last" != "$_gys_today" ] && mkdir -p "$_gys_state" 2>/dev/null; then
        # Mark the day first, so terminals opened while the check runs don't start another.
        printf '%s\n' "$_gys_today" >"$_gys_state/checked"
        # ( ... & ) detaches it from this shell: no job number, no "Done" line, no waiting.
        # Ignoring HUP keeps it running when the terminal closes before it finishes.
        ( trap '' HUP; sh "${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/lib/check-update.sh" \
            </dev/null >/dev/null 2>&1 & )
    fi
    unset _gys_state _gys_today _gys_last _gys_msg
fi
