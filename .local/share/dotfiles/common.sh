#!/usr/bin/env bash
# Shared setup and git helpers for dotfiles commands (~/.local/bin/dot-*).
# Source it; don't execute it:
#   source "$(dirname "${BASH_SOURCE[0]}")/../share/dotfiles/common.sh"
#
# Logging and other general-purpose utilities come from shtuff (info, warn, error, confirm,
# ...); this file only loads it and adds helpers specific to this dotfiles repo.

_dot_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# repo_root: the top-level directory of the dotfiles checkout (normally $HOME).
repo_root() {
    git -C "$_dot_dir" rev-parse --show-toplevel
}

# Load shtuff 2 from the submodule (~/.local/share/shtuff). Its root file is `shtuff`, and
# SHTUFF_HOME names the folder that holds it. Plain printf here because shtuff isn't loaded yet.
SHTUFF_HOME="$(cd "$_dot_dir/../shtuff" 2>/dev/null && pwd)" || SHTUFF_HOME="$_dot_dir/../shtuff"
if [ ! -r "$SHTUFF_HOME/shtuff" ]; then
    printf 'error: %s not found; run: git submodule update --init\n' "$SHTUFF_HOME/shtuff" >&2
    return 1 2>/dev/null || exit 1
fi
# shellcheck source=/dev/null
source "$SHTUFF_HOME/shtuff"
# shtuff 2 writes messages only to its log file (SHTUFF_LOG_PATH) unless told otherwise; these
# are interactive commands, so print them too. Set after loading, so shtuff's one-time notice
# on macOS's stock bash 3.2 ("using the basic POSIX flavor") stays in the log. Set
# SHTUFF_LOG_TERMINAL=off yourself to keep a command quiet.
SHTUFF_LOG_TERMINAL="${SHTUFF_LOG_TERMINAL:-on}"

# has_tracked_changes DIR: succeeds if DIR has uncommitted changes to tracked files.
has_tracked_changes() {
    ! git -C "$1" diff --quiet HEAD -- 2>/dev/null
}

# latest_stable_tag DIR [SERIES]: print the newest vX.Y.Z tag in DIR (ignores -beta, -rc, etc.).
# With SERIES, only tags in it count: "2" means v2.*, "2.0" means v2.0.* (patch releases).
latest_stable_tag() {
    git -C "$1" tag --list "v${2:+$2.}[0-9]*" --sort=-v:refname \
        | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -n 1
}

# run_monitored MESSAGE CMD [ARGS...]: run CMD (a command or a shell function) under shtuff's
# `task` indicator. CMD's output goes to the shtuff log and is shown only if it fails.
# Returns CMD's exit status.
run_monitored() {
    local message="$1"
    shift
    task --pending "$message" --success "$message: done" --failure "$message: failed" "$@"
}

# backup_root: where backups live (override with DOTFILES_BACKUP_DIR). The installer also
# stores the files it replaces here.
backup_root() {
    printf '%s\n' "${DOTFILES_BACKUP_DIR:-$HOME/.dotfiles-backup}"
}

# list_dotfiles OUTFILE: write the NUL-separated paths that make up your current dotfiles
# state: tracked files plus new files the whitelist allows, as they are on disk now (so
# uncommitted edits count). Skips deleted and sparse-excluded files, and submodules, which
# are recorded by commit in the manifest instead.
list_dotfiles() {
    local root path
    root="$(repo_root)"
    : >"$1"
    while IFS= read -r -d '' path; do
        { [ -e "$root/$path" ] || [ -L "$root/$path" ]; } || continue
        [ -d "$root/$path" ] && [ -e "$root/$path/.git" ] && continue
        printf '%s\0' "$path" >>"$1"
    done < <(git -C "$root" ls-files -z --cached --others --exclude-standard)
}

# snapshot_dotfiles DEST: copy the files from list_dotfiles into DEST, keeping paths and
# permissions, and write DEST/MANIFEST.txt describing the state. Uses a tar pipe, which
# behaves the same with GNU and BSD tar.
snapshot_dotfiles() {
    local dest="$1" root list
    root="$(repo_root)"
    list="$(mktemp)"
    list_dotfiles "$list"
    mkdir -p "$dest"
    tar -C "$root" --null -T "$list" -cf - | tar -C "$dest" -xf -
    {
        echo "created:    $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        echo "host:       $(uname -n) ($(uname -s))"
        echo "root:       $root"
        echo "branch:     $(git -C "$root" symbolic-ref --short -q HEAD || echo '(detached)')"
        echo "commit:     $(git -C "$root" rev-parse HEAD 2>/dev/null || echo '(none)')"
        if has_tracked_changes "$root"; then echo "uncommitted: yes"; else echo "uncommitted: no"; fi
        echo "files:      $(tr -cd '\0' <"$list" | wc -c | tr -d ' ')"
        echo "submodules:"
        git -C "$root" submodule status 2>/dev/null | sed 's/^/  /'
    } >"$dest/MANIFEST.txt"
    rm -f "$list"
}

# restore_snapshot SRC ROOT: copy every file from the backup folder SRC into ROOT (keeping
# paths and permissions), except SRC/MANIFEST.txt and the plugin data in SRC/.plugin-data,
# which plugins restore themselves. Same tar pipe as snapshot_dotfiles.
restore_snapshot() {
    tar -C "$1" --exclude ./MANIFEST.txt --exclude "./$PLUGIN_DATA_DIR" -cf - . | tar -C "$2" -xf -
}

# is_sensitive PATH: succeeds if a root-relative PATH looks like a secret (keys, credentials,
# env files). Public keys (*.pub) are fine.
is_sensitive() {
    case "$1" in
        *.pub) return 1 ;;
        .ssh/*|.gnupg/*|.aws/*|.azure/*|.kube/*|.docker/config.json) return 0 ;;
        .netrc|.git-credentials|.npmrc|.pypirc|.env|.env.*|*/.env|*/.env.*) return 0 ;;
        .claude.json|.claude/.credentials.json) return 0 ;;
        *id_rsa*|*id_dsa*|*id_ecdsa*|*id_ed25519*) return 0 ;;
        *.pem|*.key|*.p12|*.pfx|*.keystore|*.kdbx) return 0 ;;
    esac
    return 1
}

# Extended regex for secrets inside files: private key blocks and common token formats
# (GitHub, AWS, Slack, Anthropic API keys).
SECRET_PATTERN='-----BEGIN ([A-Z]+ )?PRIVATE KEY-----|ghp_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{22,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{10,}|sk-ant-[A-Za-z0-9_-]{20,}'

# Plugin runner (run_plugins, enabled_plugins, ...). Kept in its own file; see plugins.sh.
# shellcheck source=/dev/null
source "$_dot_dir/plugins.sh"
