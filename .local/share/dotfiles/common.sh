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

# is_template_repo URL: succeeds if URL (or an OWNER/REPO name) is the GitYourShtuff template
# itself, rmayobre/gityourshtuff on any host, not a fork with a longer name.
TEMPLATE_REPO="rmayobre/gityourshtuff"
is_template_repo() {
    local u="$1"
    u="${u%/}"; u="${u%.git}"
    case "$u" in
        "$TEMPLATE_REPO"|*[:/]"$TEMPLATE_REPO") return 0 ;;
    esac
    return 1
}

# repo_only_entries: print the top-level names the installer's sparse checkout keeps out of
# $HOME (its "!/NAME" patterns, such as README.md and skills), one per line. Prints nothing
# when sparse checkout is off.
repo_only_entries() {
    local root file
    root="$(repo_root)"
    [ "$(git -C "$root" config --get core.sparseCheckout 2>/dev/null)" = true ] || return 0
    file="$(git -C "$root" rev-parse --git-path info/sparse-checkout)"
    case "$file" in /*) ;; *) file="$root/$file" ;; esac
    [ -r "$file" ] || return 0
    sed -n 's#^!/\(.*[^/]\)/*$#\1#p' "$file"
}

# is_repo_only PATH ENTRIES: succeeds if the root-relative PATH is one of ENTRIES (the output
# of repo_only_entries) or inside one.
is_repo_only() {
    local entry
    while IFS= read -r entry; do
        [ -n "$entry" ] || continue
        case "$1" in "$entry"|"$entry"/*) return 0 ;; esac
    done <<<"$2"
    return 1
}

# exposed_repo_only_paths: print, NUL-separated, the repo-only paths git no longer skips. That
# happens when a file of your own sits at one (a ~/CLAUDE.md, say) on an install made before the
# installer set sparse.expectFilesOutsideOfPatterns: git then calls your file an edit of the
# repo's copy, and dot-update refuses to run.
exposed_repo_only_paths() {
    local root entries line
    root="$(repo_root)"
    entries="$(repo_only_entries)"
    [ -n "$entries" ] || return 0
    while IFS= read -r -d '' line; do
        [ "${line%% *}" != S ] || continue
        if is_repo_only "${line#* }" "$entries"; then printf '%s\0' "${line#* }"; fi
    done < <(git -C "$root" ls-files -t -z)
}

# hide_repo_only_files: make git skip the repo-only paths again (see exposed_repo_only_paths),
# and keep skipping them when a file of yours appears there. Your files are not touched.
hide_repo_only_files() {
    local root
    root="$(repo_root)"
    [ -n "$(repo_only_entries)" ] || return 0
    git -C "$root" config sparse.expectFilesOutsideOfPatterns true
    exposed_repo_only_paths | (cd "$root" && xargs -0 git update-index --skip-worktree --)
}

# list_dotfiles OUTFILE: write the NUL-separated paths that make up your current dotfiles
# state: tracked files plus new files the whitelist allows, as they are on disk now (so
# uncommitted edits count). Skips deleted files, repo-only paths (a ~/README.md there is your
# own file, not the repo's) and submodules, which are recorded by commit in the manifest
# instead.
list_dotfiles() {
    local root path entries
    root="$(repo_root)"
    entries="$(repo_only_entries)"
    : >"$1"
    while IFS= read -r -d '' path; do
        { [ -e "$root/$path" ] || [ -L "$root/$path" ]; } || continue
        [ -d "$root/$path" ] && [ -e "$root/$path/.git" ] && continue
        if [ -n "$entries" ] && is_repo_only "$path" "$entries"; then continue; fi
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
