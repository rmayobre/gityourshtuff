# ~/.zprofile -- yours to edit.
# zsh login shells (macOS Terminal): load the environment (PATH, Homebrew) before ~/.zshrc.
_gys_env="${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/shell/env.sh"
[ -r "$_gys_env" ] && . "$_gys_env"
unset _gys_env
