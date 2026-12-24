# ~/.bashrc -- yours to edit.
# gityourshtuff's defaults load first (~/.local/share/gityourshtuff/shell/rc.sh): the system's
# bashrc, PATH for the dot-* commands, plugin settings, then your ~/.config/shell files
# (env.sh, aliases.sh, functions.sh). Put bash-only settings below.
_gys_rc="${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/shell/rc.sh"
[ -r "$_gys_rc" ] && . "$_gys_rc"
unset _gys_rc
