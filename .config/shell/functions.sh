# Functions shared by bash and zsh. Keep them POSIX-compatible, or move
# shell-specific ones into ~/.bashrc / ~/.zshrc.
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }

# use_shtuff: load the shtuff framework into this shell on demand (bash or zsh). It defines
# functions such as install, update, upgrade, remove, clean, copy, move, delete and create,
# which shadow system commands of the same name, so it isn't loaded by default. The dot-*
# commands don't need this. shtuff writes its messages to a log file ($SHTUFF_LOG_PATH); run
# `SHTUFF_LOG_TERMINAL=on` to see them in the terminal as well.
use_shtuff() {
    [ -r "$HOME/.local/share/shtuff/shtuff" ] || { echo "shtuff not found; run: git submodule update --init" >&2; return 1; }
    SHTUFF_HOME="$HOME/.local/share/shtuff"
    . "$SHTUFF_HOME/shtuff"
}
