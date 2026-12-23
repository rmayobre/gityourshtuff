# gityourshtuff's interactive shell defaults, for bash and zsh. Your ~/.bashrc and ~/.zshrc
# source this file first. It loads, in order: the system's bashrc (bash only), env.sh, the
# framework's functions (use_shtuff), your ~/.config/shell/aliases.sh and functions.sh, and
# then the once-a-day update check.
#
# shtuff is not loaded here: it adds startup time and defines functions (install, update,
# delete, ...) that shadow system commands. Each dot-* command loads it itself, and
# `use_shtuff` loads it into a shell on demand.

GITYOURSHTUFF_HOME="${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}"

# System-wide settings first. Fedora, RHEL and macOS keep them in /etc/bashrc, which bash
# doesn't read by itself: without this, terminal windows (non-login shells) start with a bare
# `bash-5.2$` prompt, no tab completion and none of /etc/profile.d. Debian, Ubuntu and Arch
# use /etc/bash.bashrc, which bash already reads, so this is a no-op there. zsh reads
# /etc/zshrc by itself.
if [ -n "${BASH_VERSION:-}" ] && [ -r /etc/bashrc ]; then . /etc/bashrc; fi

. "$GITYOURSHTUFF_HOME/shell/env.sh"
. "$GITYOURSHTUFF_HOME/shell/functions.sh"

for _gys_f in aliases functions; do
    # shellcheck disable=SC1090 # the user's own files
    if [ -r "$HOME/.config/shell/$_gys_f.sh" ]; then . "$HOME/.config/shell/$_gys_f.sh"; fi
done
unset _gys_f

. "$GITYOURSHTUFF_HOME/shell/update-check.sh"
