#!/usr/bin/env bash
# Its globals (FRAMEWORK_PATH, SECRET_PATTERN, ...) are for the commands that source it.
# shellcheck disable=SC2034
# Shared setup and git helpers for the dot-* commands. Source it; don't execute it. The
# framework's own commands do:
#   source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
# and a command of yours in ~/.local/bin, or a plugin hook, can use:
#   source "${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/lib/common.sh"
#
# Logging and other general-purpose utilities come from shtuff (info, warn, error, confirm,
# ...); this file only loads it and adds helpers specific to the dotfiles setup.

_dot_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# GITYOURSHTUFF_HOME: the framework's folder (normally ~/.local/share/gityourshtuff, a
# submodule of your dotfiles repo).
GITYOURSHTUFF_HOME="$(cd "$_dot_dir/.." && pwd)"
export GITYOURSHTUFF_HOME

# The framework's place in your repo, and where it comes from.
FRAMEWORK_PATH=".local/share/gityourshtuff"
FRAMEWORK_URL="https://github.com/rmayobre/gityourshtuff.git"

# repo_root: the top-level directory of your dotfiles checkout (normally $HOME): the repo the
# framework is a submodule of. DOTFILES_ROOT overrides it.
repo_root() {
    local root
    if [ -n "${DOTFILES_ROOT:-}" ]; then printf '%s\n' "$DOTFILES_ROOT"; return 0; fi
    root="$(git -C "$GITYOURSHTUFF_HOME" rev-parse --show-superproject-working-tree 2>/dev/null)"
    if [ -z "$root" ]; then
        printf 'error: %s is not a submodule of a dotfiles repo (set DOTFILES_ROOT to use it elsewhere)\n' \
            "$GITYOURSHTUFF_HOME" >&2
        return 1
    fi
    printf '%s\n' "$root"
}

# Load shtuff 2, which the framework pins as its own submodule (shtuff/). Its root file is
# `shtuff`, and SHTUFF_HOME names the folder that holds it. Plain printf here because shtuff
# isn't loaded yet.
SHTUFF_HOME="$GITYOURSHTUFF_HOME/shtuff"
if [ ! -r "$SHTUFF_HOME/shtuff" ]; then
    printf 'error: %s not found; run: git -C ~ submodule update --init --recursive\n' "$SHTUFF_HOME/shtuff" >&2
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

# is_release_tag TAG: succeeds for a stable release tag, vX.Y.Z (no -beta, -rc, ...).
is_release_tag() {
    printf '%s\n' "$1" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$'
}

# framework_version: print the release tag the framework is checked out at, or nothing when
# it isn't exactly on one.
framework_version() {
    local tag
    tag="$(git -C "$GITYOURSHTUFF_HOME" describe --tags --exact-match 2>/dev/null || true)"
    if [ -n "$tag" ] && is_release_tag "$tag"; then printf '%s\n' "$tag"; fi
}

# The managed block of your .gitignore: dot-update rewrites the lines between these markers
# (both included) to match the framework's starter/.gitignore. Your own rules sit outside it.
GITIGNORE_BEGIN="# >>> gityourshtuff >>>"
GITIGNORE_END="# <<< gityourshtuff <<<"

# gitignore_block FILE: print FILE's managed block, markers included (nothing if it has none).
gitignore_block() {
    [ -r "$1" ] || return 0
    awk -v b="$GITIGNORE_BEGIN" -v e="$GITIGNORE_END" \
        '$0 == b { on = 1 } on { print } $0 == e { on = 0 }' "$1"
}

# sync_gitignore_block FILE: replace FILE's managed block with the framework's, keeping every
# other line. A FILE without a block gets it at the top. Succeeds with nothing to do when the
# blocks already match; prints "changed" when it rewrote FILE.
sync_gitignore_block() {
    local file="$1" src="$GITYOURSHTUFF_HOME/starter/.gitignore" want tmp
    want="$(gitignore_block "$src")"
    [ -n "$want" ] || { error "no managed block in $src"; return 1; }
    [ "$(gitignore_block "$file")" != "$want" ] || return 0
    tmp="$(mktemp)"
    if [ -n "$(gitignore_block "$file")" ]; then
        awk -v b="$GITIGNORE_BEGIN" -v e="$GITIGNORE_END" -v src="$src" '
            $0 == b { while ((getline l < src) > 0) { if (l == b) c = 1; if (c) print l; if (l == e) c = 0 } skip = 1; next }
            skip && $0 == e { skip = 0; next }
            !skip { print }' "$file" >"$tmp"
    else
        { printf '%s\n\n' "$want"; [ ! -r "$file" ] || cat "$file"; } >"$tmp"
    fi
    cat "$tmp" >"$file"
    rm -f "$tmp"
    echo changed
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

# is_template_repo URL: succeeds if URL (or an OWNER/REPO name) is the gityourshtuff framework
# repo itself, rmayobre/gityourshtuff on any host, not a fork with a longer name. Your own
# dotfiles repo's origin must not be it.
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

# template_blobs PATH: every blob the old template (this repo's history before it became a
# framework) ever had at PATH, one per line. Empty when that history isn't in the clone.
template_blobs() {
    git -C "$GITYOURSHTUFF_HOME" log --all --format= --raw --no-abbrev --no-renames -- "$1" 2>/dev/null \
        | awk '{ print $4 }' | grep -v '^0*$' | sort -u
}

# Old template copies carried these at the repo root; the installer's sparse checkout kept them
# out of $HOME.
TEMPLATE_REPO_ONLY="README.md LICENSE AGENTS.md CLAUDE.md install.sh .claude-plugin skills"

# clean_template_leftovers: remove what a repo made from the old template leaves behind once it
# uses the framework as a dependency (dot-migrate on the machine that migrates, dot-update on
# the others). Each step only touches what is unmistakably the template's:
#   - ~/.local/share/shtuff, the old shtuff submodule's folder, once the repo no longer has it;
#   - its git data, the "modules/.shtuff" folder of the bare repo;
#   - the sparse checkout that hid the template's repo-only files, once none is tracked;
#   - copies of those repo-only files in $HOME that are untracked and byte for byte a version
#     the template had (a README of your own is kept).
# Prints what it removed; never fails the caller.
clean_template_leftovers() {
    local root old moddir entry f rel blob tracked_any=false
    root="$(repo_root)" || return 0

    old="$root/.local/share/shtuff"
    if [ -d "$old" ] && [ "$(git -C "$root" ls-files -s -- .local/share/shtuff | awk '{ print $1 }')" != 160000 ] \
        && { [ -e "$old/shtuff" ] || [ -e "$old/shtuff.sh" ]; }; then
        rm -rf "${old:?}" && info "Removed the old shtuff folder $old (the framework brings shtuff now)"
    fi

    moddir="$(git -C "$root" rev-parse --git-path modules/.shtuff 2>/dev/null || true)"
    case "$moddir" in /*) ;; ?*) moddir="$root/$moddir" ;; esac
    if [ -n "$moddir" ] && [ -d "$moddir" ] \
        && ! git config --file "$root/.gitmodules" --get submodule..shtuff.path >/dev/null 2>&1; then
        rm -rf "${moddir:?}" && info "Removed the old shtuff submodule's git data ($moddir)"
    fi

    for entry in $TEMPLATE_REPO_ONLY; do
        [ -z "$(git -C "$root" ls-files -- "$entry")" ] || { tracked_any=true; continue; }
        [ -e "$root/$entry" ] || continue
        # Untracked copies that are exactly the template's go; anything else is yours and stays.
        while IFS= read -r -d '' f; do
            rel="${f#"$root"/}"
            blob="$(git hash-object -- "$f" 2>/dev/null)" || continue
            template_blobs "$rel" | grep -qx "$blob" || continue
            rm -f -- "$f" && info "Removed the template's leftover $rel"
        done < <(find "$root/$entry" -type f -print0 2>/dev/null)
        [ ! -d "$root/$entry" ] || find "$root/$entry" -depth -type d -empty -exec rmdir {} \; 2>/dev/null || true
    done

    if [ "$(git -C "$root" config --get core.sparseCheckout 2>/dev/null)" = true ] && ! $tracked_any; then
        f="$(git -C "$root" rev-parse --git-path info/sparse-checkout)"
        case "$f" in /*) ;; *) f="$root/$f" ;; esac
        git -C "$root" config --unset core.sparseCheckout || true
        git -C "$root" config --unset sparse.expectFilesOutsideOfPatterns 2>/dev/null || true
        rm -f "$f"
        info "Turned off the sparse checkout that hid the template's files (none are left in your repo)"
    fi
    return 0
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
