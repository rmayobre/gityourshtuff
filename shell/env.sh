# gityourshtuff's environment defaults, shared by bash and zsh. Your ~/.profile and ~/.zprofile
# source this file, and so does rc.sh. It sets up PATH for the dot-* commands and loads each
# plugin's env.sh, then your own ~/.config/shell/env.sh, so your settings win.
#
# Login shells source it: keep it POSIX sh, fast and silent, with no shtuff. It may be sourced
# more than once in a session, so every PATH change is guarded.

GITYOURSHTUFF_HOME="${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}"
export GITYOURSHTUFF_HOME

# Homebrew (macOS: Apple Silicon /opt/homebrew, Intel /usr/local; Linuxbrew too). No-op if absent.
# Skipped when already loaded (HOMEBREW_PREFIX is set by `brew shellenv`).
for _gys_brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [ -z "${HOMEBREW_PREFIX:-}" ] && [ -x "$_gys_brew" ]; then
        eval "$("$_gys_brew" shellenv)"
        break
    fi
done
unset _gys_brew

# The dot-* commands, then your own scripts in ~/.local/bin ahead of them.
case ":$PATH:" in
    *":$GITYOURSHTUFF_HOME/bin:"*) ;;
    *) PATH="$GITYOURSHTUFF_HOME/bin:$PATH" ;;
esac
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) PATH="$HOME/.local/bin:$PATH" ;;
esac
export PATH

# Plugins can ship an env.sh (a PATH entry, say); see plugins/_template/env.sh. Your plugins in
# ~/.config/dotfiles/plugins come first, and one of yours hides a shipped plugin of the same
# name. A function so that zsh can turn on nullglob for it alone (an empty folder is no error).
_gys_plugin_env() {
    # shellcheck disable=SC3040,SC2039 # zsh only; the guard keeps other shells out
    [ -z "${ZSH_VERSION:-}" ] || setopt localoptions nullglob
    _gys_seen=" "
    for _gys_dir in "$HOME/.config/dotfiles/plugins"/* "$GITYOURSHTUFF_HOME/plugins"/*; do
        [ -d "$_gys_dir" ] || continue
        _gys_name="${_gys_dir##*/}"
        case "$_gys_name" in _*) continue ;; esac
        case "$_gys_seen" in *" $_gys_name "*) continue ;; esac
        _gys_seen="$_gys_seen$_gys_name "
        if [ -r "$_gys_dir/env.sh" ]; then . "$_gys_dir/env.sh"; fi
    done
    unset _gys_seen _gys_dir _gys_name
}
_gys_plugin_env
unset -f _gys_plugin_env

# Yours last.
if [ -r "$HOME/.config/shell/env.sh" ]; then . "$HOME/.config/shell/env.sh"; fi
