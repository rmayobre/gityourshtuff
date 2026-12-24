# ~/.profile -- yours to edit.
# Login shells: load the environment (gityourshtuff's defaults, then your
# ~/.config/shell/env.sh), then .bashrc for bash.
_gys_env="${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/shell/env.sh"
[ -r "$_gys_env" ] && . "$_gys_env"
unset _gys_env
[ -n "$BASH_VERSION" ] && [ -r "$HOME/.bashrc" ] && . "$HOME/.bashrc"
