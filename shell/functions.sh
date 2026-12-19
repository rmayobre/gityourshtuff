# Functions gityourshtuff adds to interactive bash and zsh shells (sourced by rc.sh, before
# your own ~/.config/shell/functions.sh, so yours can replace them). POSIX sh.

# use_shtuff: load the shtuff framework into this shell on demand (bash or zsh). It defines
# functions such as install, update, upgrade, remove, clean, copy, move, delete and create,
# which shadow system commands of the same name, so it isn't loaded by default. The dot-*
# commands don't need this. shtuff writes its messages to a log file ($SHTUFF_LOG_PATH); run
# `SHTUFF_LOG_TERMINAL=on` to see them in the terminal as well.
use_shtuff() {
    _gys_shtuff="${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/shtuff"
    if [ ! -r "$_gys_shtuff/shtuff" ]; then
        echo "shtuff not found in $_gys_shtuff; run: git -C ~ submodule update --init --recursive" >&2
        unset _gys_shtuff
        return 1
    fi
    SHTUFF_HOME="$_gys_shtuff"
    unset _gys_shtuff
    . "$SHTUFF_HOME/shtuff"
}
