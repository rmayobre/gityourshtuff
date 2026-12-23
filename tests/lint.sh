#!/bin/sh
# ShellCheck every shell file in the framework, at severity warning, in the dialect it runs in.
# Usage: sh tests/lint.sh   (needs shellcheck; run from anywhere)
# Commands, libraries, the installer and plugin hooks are bash; the files shells source
# (shell/, lib/check-update.sh, plugin env.sh) are POSIX sh, as are the tests. The starter's
# startup files are only templates for the user, so a source of the user's own file (SC1090)
# and mkcd's bare cd (SC2164) are fine there.
set -eu
cd "$(dirname "$0")/.."
command -v shellcheck >/dev/null || { echo "shellcheck isn't installed" >&2; exit 1; }

hooks=""
for f in plugins/*/*; do
    case "${f##*/}" in env.sh) continue ;; esac
    [ -s "$f" ] && hooks="$hooks $f"
done

status=0
# shellcheck disable=SC2086 # $hooks is a list of paths without spaces
shellcheck -S warning -s bash install.sh bin/* lib/common.sh lib/plugins.sh $hooks || status=1
shellcheck -S warning -s sh shell/*.sh lib/check-update.sh plugins/*/env.sh tests/*.sh || status=1
shellcheck -S warning -s bash -e SC1090,SC2164 starter/.bashrc starter/.profile starter/.config/shell/*.sh || status=1
[ "$status" -eq 0 ] && echo "shellcheck: no warnings"
exit "$status"
