#!/usr/bin/env bash
# gityourshtuff installer: a bare repo + a git worktree rooted at $HOME, with the gityourshtuff
# framework pinned as a submodule at ~/.local/share/gityourshtuff (it brings shtuff with it).
#
# Usage:
#   Start new dotfiles from the starter files (no repo of your own yet):
#     curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --new
#   Install your existing dotfiles repo on a machine:
#     curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh \
#       | DOTFILES_URL=https://github.com/<you>/<repo>.git bash
#   Move a repo made from the old template (a copy of the whole framework) to the framework as
#   a dependency, on a new branch, in an existing install:
#     curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --migrate
#
# Variables:
#   DOTFILES_URL  your dotfiles repo to clone (required unless --new or --migrate)
#   DOTFILES_GIT  bare repo location     (default: $HOME/.dotfiles.git)
#   DOTFILES_REF  branch to check out    (default: main)
#   DOTFILES_EXCLUDE  space-separated top-level repo files and folders to keep out of $HOME
#                 (default: "README.md LICENSE AGENTS.md CLAUDE.md install.sh .claude-plugin
#                 skills", which old template copies carry; set to "" to check out everything).
#                 Not used with --new: the starter has no such files.
#   GITYOURSHTUFF_URL      where the framework comes from (default: the rmayobre/gityourshtuff
#                          repo on GitHub), for --new and --migrate
#   GITYOURSHTUFF_VERSION  release tag to pin, vX.Y.Z (default: the newest release)
#
# The framework is only ever pinned to a release tag (vX.Y.Z). The installer is self-contained
# on purpose: it runs before the framework or shtuff exist.
set -euo pipefail

MODE=install
case "${1:-}" in
    "") ;;
    --new) MODE=new ;;
    --migrate) MODE=migrate ;;
    -h|--help) sed -n '2,29p' "$0" 2>/dev/null | sed 's/^# \{0,1\}//' || true; exit 0 ;;
    *) printf 'error: unknown option: %s (use --new, --migrate or none)\n' "$1" >&2; exit 1 ;;
esac

DOTFILES_GIT="${DOTFILES_GIT:-$HOME/.dotfiles.git}"
DOTFILES_REF="${DOTFILES_REF:-main}"
DOTFILES_EXCLUDE="${DOTFILES_EXCLUDE-README.md LICENSE AGENTS.md CLAUDE.md install.sh .claude-plugin skills}"
GITYOURSHTUFF_URL="${GITYOURSHTUFF_URL:-https://github.com/rmayobre/gityourshtuff.git}"
GITYOURSHTUFF_VERSION="${GITYOURSHTUFF_VERSION:-}"
FW_PATH=".local/share/gityourshtuff"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

log() { printf '==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

command -v git >/dev/null || die "git is required"
# On macOS /usr/bin/git exists before the Command Line Tools do, and fails when run.
git --version >/dev/null 2>&1 || die "git is not usable; on macOS run: xcode-select --install"
# 'git worktree repair' needs git 2.30+.
git_ver="$(git --version | sed -n 's/^git version \([0-9]*\)\.\([0-9]*\).*/\1 \2/p')"
set -- $git_ver
if [ "${1:-0}" -lt 2 ] || { [ "${1:-0}" -eq 2 ] && [ "${2:-0}" -lt 30 ]; }; then
    die "git 2.30 or newer is required (found $(git --version))"
fi

is_release_tag() { printf '%s\n' "$1" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$'; }

# framework_tag: the release to pin, GITYOURSHTUFF_VERSION or the newest vX.Y.Z on the remote.
framework_tag() {
    local tag="$GITYOURSHTUFF_VERSION"
    if [ -z "$tag" ]; then
        tag="$(git ls-remote --tags --refs --sort=-v:refname "$GITYOURSHTUFF_URL" 'v*' \
            | sed 's#.*refs/tags/##' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -n 1)" || true
        [ -n "$tag" ] || die "no gityourshtuff release (vX.Y.Z tag) found at $GITYOURSHTUFF_URL"
    fi
    is_release_tag "$tag" || die "GITYOURSHTUFF_VERSION=$tag isn't a release tag (vX.Y.Z)"
    printf '%s\n' "$tag"
}

# add_framework REPO TAG: add the framework to REPO as a submodule at FW_PATH, pinned to TAG,
# with shtuff inside it. --force because the whitelist .gitignore doesn't allow the path in
# old template copies (the new block does).
add_framework() {
    log "Adding gityourshtuff $2 at $FW_PATH"
    git -C "$1" submodule --quiet add --force "$GITYOURSHTUFF_URL" "$FW_PATH"
    git -C "$1/$FW_PATH" -c advice.detachedHead=false checkout --quiet "$2"
    git -C "$1/$FW_PATH" submodule --quiet update --init --recursive
    git -C "$1" add -- "$FW_PATH"
}

# --- --migrate: an existing install of an old template copy ------------------------------
if [ "$MODE" = migrate ]; then
    cd "$HOME"
    [ -f "$HOME/.git" ] || die "$HOME/.git isn't a link to a bare repo; run this in an existing dotfiles install"
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$HOME isn't a git worktree"
    git diff --quiet HEAD -- || die "uncommitted changes in $HOME; commit or stash them first"
    branch="$(git symbolic-ref --short -q HEAD)" || die "detached HEAD; check out your main branch first"
    if [ ! -e "$HOME/$FW_PATH/.git" ]; then
        target="gityourshtuff-migration"
        git rev-parse -q --verify "refs/heads/$target" >/dev/null \
            && die "branch $target already exists; delete it or finish that migration first"
        tag="$(framework_tag)"
        log "Creating branch $target from $branch"
        git checkout --quiet -b "$target"
        add_framework "$HOME" "$tag"
    fi
    log "Running dot-migrate"
    exec bash "$HOME/$FW_PATH/bin/dot-migrate" --from "$branch"
fi

[ -e "$DOTFILES_GIT" ] && die "$DOTFILES_GIT already exists; remove it or set DOTFILES_GIT"
[ -e "$HOME/.git" ] && die "$HOME/.git already exists; \$HOME is already a repository"

# --- --new: build a first commit from the starter files ----------------------------------
SEED=""
if [ "$MODE" = new ]; then
    tag="$(framework_tag)"
    SEED="$(mktemp -d)"
    trap 'rm -rf "$SEED"' EXIT
    log "Starting new dotfiles from gityourshtuff $tag"
    git init --quiet "$SEED/repo"
    git -C "$SEED/repo" symbolic-ref HEAD "refs/heads/$DOTFILES_REF"
    add_framework "$SEED/repo" "$tag"
    cp -R "$SEED/repo/$FW_PATH/starter/." "$SEED/repo/"
    git -C "$SEED/repo" add -A
    # Your own identity if git already has one; dot-init sets it in ~/.gitconfig next.
    ident=()
    git config user.name >/dev/null 2>&1 || ident+=(-c "user.name=gityourshtuff installer")
    git config user.email >/dev/null 2>&1 || ident+=(-c "user.email=installer@gityourshtuff.invalid")
    git -C "$SEED/repo" ${ident[@]+"${ident[@]}"} commit --quiet -m "Start dotfiles from gityourshtuff $tag"
    DOTFILES_URL="$SEED/repo"
    DOTFILES_EXCLUDE=""
fi

: "${DOTFILES_URL:?Set DOTFILES_URL to your dotfiles repo URL (or pass --new to start one)}"

log "Cloning bare repo to $DOTFILES_GIT"
git clone --bare --quiet "$DOTFILES_URL" "$DOTFILES_GIT"
dot() { git --git-dir="$DOTFILES_GIT" "$@"; }
# The seed repo is temporary; dot-init sets origin to your own repo.
[ -z "$SEED" ] || dot remote remove origin

# git refuses to add a worktree in a non-empty directory ($HOME), so create it
# elsewhere without a checkout and move its .git link into place.
log "Creating worktree at $HOME"
tmp="$(mktemp -d)"
dot worktree add --no-checkout "$tmp/wt" "$DOTFILES_REF"
mv "$tmp/wt/.git" "$HOME/.git"
rmdir "$tmp/wt" "$tmp"
dot worktree repair "$HOME"

cd "$HOME"

# Keep repo-only files (an old template copy's README, LICENSE, Claude Code marketplace, ...)
# out of $HOME with a sparse checkout. Set before the checkout so they are never written. The
# patterns file is written directly because `git sparse-checkout set --no-cone` needs git
# 2.35+. With sparse.expectFilesOutsideOfPatterns, a file of your own at one of these paths
# (say a ~/CLAUDE.md made later) stays yours: git keeps ignoring it instead of calling it an edit.
if [ -n "$DOTFILES_EXCLUDE" ]; then
    log "Excluding from checkout: $DOTFILES_EXCLUDE"
    sparse_file="$(git rev-parse --git-path info/sparse-checkout)"
    mkdir -p "$(dirname "$sparse_file")"
    {
        echo "/*"
        for x in $DOTFILES_EXCLUDE; do echo "!/$x"; done
    } >"$sparse_file"
    git config core.sparseCheckout true
    git config sparse.expectFilesOutsideOfPatterns true
fi

# Back up any existing file that shares a path with a repo file, including excluded ones: a
# leftover ~/README.md would otherwise show up as a modification of the repo's README.md.
# Submodules (the framework) are folders; an existing one is moved aside whole.
while IFS= read -r -d '' f; do
    if [ -e "$f" ] || [ -L "$f" ]; then
        mkdir -p "$BACKUP_DIR/$(dirname "$f")"
        mv "$f" "$BACKUP_DIR/$f"
        log "Backed up $f"
    fi
done < <(git ls-tree -r -z --name-only HEAD)

log "Checking out $DOTFILES_REF"
git config status.showUntrackedFiles no
git checkout -f "$DOTFILES_REF"
git submodule update --init --recursive

if [ -e "$HOME/$FW_PATH/.git" ]; then
    log "Done. Open a new shell to load your dotfiles, then run: dot-init"
else
    log "Done. This repo was made from the old gityourshtuff template, which carries its own copy"
    log "of the framework. Move it to the framework as a dependency (on a new branch) with:"
    log "  curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --migrate"
fi
if [ -d "$BACKUP_DIR" ]; then
    log "Previous files saved in $BACKUP_DIR"
    log "Put them back with: dot-restore ${BACKUP_DIR##*/}"
fi
exit 0
