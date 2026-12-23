#!/bin/sh
# End-to-end test of gityourshtuff in a throwaway sandbox: nothing outside a temporary folder
# is touched, so it is safe to run on a development machine and is what CI runs.
# Usage: sh tests/sandbox.sh [--keep]
#   --keep  Leave the sandbox folder in place afterwards (its path is printed).
# Environment:
#   SANDBOX_SHELLS  Shells whose startup files are checked (default: bash zsh dash, the ones
#                   installed). The dot-* commands run with whichever bash is first on PATH.
#
# It tests committed code only: the framework under test is this repository's HEAD, tagged
# v1.0.0 in a local copy, with a v1.0.1 (a new .gitignore rule) and a v1.1.0 made on top.
# shtuff comes from its usual URL, so the network must reach GitHub. Migration needs the
# commit before the framework layout, so a CI checkout needs its full history.
# Steps: a new install, startup files in each shell, the once-a-day update notice, dot-init,
# dot-add, dot-plugin, dot-backup/dot-restore, dot-update (patch, refusals, --upgrade),
# dot-doctor, a second machine, migrating an old template copy (with its leftovers cleaned up
# on another machine), and dot-uninstall. Exit status: 0 when every check passed, else 1.

set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KEEP=""
[ "${1:-}" = "--keep" ] && KEEP=1
SANDBOX_SHELLS="${SANDBOX_SHELLS:-bash zsh dash}"

T="$(mktemp -d "${TMPDIR:-/tmp}/gys-sandbox.XXXXXX")"
T="$(cd "$T" && pwd -P)"
cleanup() { if [ -n "$KEEP" ]; then echo "sandbox kept at $T"; else rm -rf "$T"; fi; }
trap cleanup EXIT

FAILED=0
PASSED=0
LOG="$T/last.log"
FW=".local/share/gityourshtuff"

step() { printf '\n## %s\n' "$*"; }
pass() { PASSED=$((PASSED + 1)); printf 'ok    %s\n' "$1"; }
fail() {
    FAILED=$((FAILED + 1)); printf 'FAIL  %s\n' "$1"
    if [ -s "$LOG" ]; then sed 's/^/      | /' "$LOG" | tail -n 40; fi
}
# check DESC CMD...: run CMD (output to $LOG), pass if it exits 0.
check() { d="$1"; shift; if "$@" >"$LOG" 2>&1; then pass "$d"; else fail "$d"; fi; }
# refuse DESC CMD...: pass if CMD fails.
refuse() { d="$1"; shift; if "$@" >"$LOG" 2>&1; then fail "$d (it succeeded)"; else pass "$d"; fi; }
# has DESC FILE PATTERN: pass if FILE has a line matching the extended regex PATTERN.
# show FILE: put FILE in $LOG, for fail to print.
show() { [ "$1" = "$LOG" ] && return 0; : >"$LOG"; [ -f "$1" ] && cp "$1" "$LOG"; return 0; }
has() { if grep -Eq -- "$3" "$2" 2>/dev/null; then pass "$1"; else show "$2"; fail "$1"; fi; }
lacks() { if grep -Eq -- "$3" "$2" 2>/dev/null; then show "$2"; fail "$1"; else pass "$1"; fi; }
exists() { if [ -e "$2" ]; then pass "$1"; else : >"$LOG"; fail "$1 ($2 is missing)"; fi; }
# equals DESC GOT WANT: pass if GOT is WANT.
equals() { if [ "$2" = "$3" ]; then pass "$1"; else : >"$LOG"; fail "$1 (got '$2', want '$3')"; fi; }
# first GLOB: print the first path GLOB matches, or nothing.
first() { for f in "$@"; do [ -e "$f" ] && { printf '%s\n' "$f"; return 0; }; done; return 0; }
absent() { if [ -e "$2" ] || [ -L "$2" ]; then : >"$LOG"; fail "$1 ($2 is still there)"; else pass "$1"; fi; }

# as_user HOME CMD...: run CMD as a user whose home is HOME, with the framework's PATH.
as_user() {
    h="$1"; shift
    env HOME="$h" PATH="$h/.local/bin:$h/$FW/bin:$PATH" GITYOURSHTUFF_HOME= "$@"
}
# in_home HOME CMD...: as_user, from inside HOME.
in_home() { h="$1"; shift; (cd "$h" && as_user "$h" "$@"); }
# with_tty CMD...: run CMD with a terminal on stdin, stdout and stderr (the update notice
# only shows on a terminal). util-linux and BSD script take different arguments.
with_tty() {
    if script -qec true /dev/null >/dev/null 2>&1; then
        q=""; for a in "$@"; do q="$q '$(printf '%s' "$a" | sed "s/'/'\\\\''/g")'"; done
        script -qec "$q" /dev/null
    else
        script -q /dev/null "$@"
    fi
}
strip() { sed 's/\x1b\[[0-9;]*m//g' | tr -d '\r'; }
head_subject() { git -C "$1" log -1 --format=%s; }
fw_tag() { git -C "$1/$FW" describe --tags --exact-match HEAD 2>/dev/null; }

# --- setup --------------------------------------------------------------------------------
step "Setup"
export GIT_CONFIG_GLOBAL="$T/gitconfig"
export GIT_CONFIG_NOSYSTEM=1
git config --file "$GIT_CONFIG_GLOBAL" protocol.file.allow always
git config --file "$GIT_CONFIG_GLOBAL" user.name "Sandbox Tester"
git config --file "$GIT_CONFIG_GLOBAL" user.email "tester@example.invalid"
git config --file "$GIT_CONFIG_GLOBAL" init.defaultBranch main
git config --file "$GIT_CONFIG_GLOBAL" advice.detachedHead false
unset GITYOURSHTUFF_UPDATE_CHECK DOTFILES_ROOT GITYOURSHTUFF_VERSION SHTUFF_HOME
export GITYOURSHTUFF_URL="$T/fw.git"
# Shells under test start from a clean environment with this PATH: the bash this test runs
# with (bash 3.2 in CI's old-bash job), then the system's tools.
BASE_PATH="$(dirname "$(command -v bash)"):/usr/bin:/bin"
echo "bash: $(command -v bash) ($(bash -c 'echo $BASH_VERSION')); git: $(git --version)"

git init -q --bare "$T/fw.git"
check "framework repo from HEAD" git -C "$ROOT" push -q "$T/fw.git" HEAD:refs/heads/main
git -C "$T/fw.git" tag v1.0.0 main
git clone -q "$T/fw.git" "$T/fwwork"
(
    cd "$T/fwwork" || exit 1
    awk '{ print } /^!\/\.gitconfig$/ { print "!/.inputrc" }' starter/.gitignore >g && mv g starter/.gitignore
    git commit -qam "Allow .inputrc" && git tag v1.0.1
    echo "next" >>README.md && git commit -qam "A feature" && git tag v1.1.0
    git push -q origin main --tags
) >"$LOG" 2>&1 || { fail "release tags v1.0.1 and v1.1.0"; exit 1; }
pass "release tags v1.0.1 and v1.1.0"

# --- new install --------------------------------------------------------------------------
step "New install (install.sh --new)"
H1="$T/home1"; mkdir -p "$H1"
printf '# my old bashrc\n' >"$H1/.bashrc"
check "install.sh --new" as_user "$H1" env GITYOURSHTUFF_VERSION=v1.0.0 bash "$ROOT/install.sh" --new
exists "framework checked out" "$H1/$FW/shell/rc.sh"
exists "shtuff inside the framework" "$H1/$FW/shtuff/shtuff"
equals "framework pinned to v1.0.0" "$(fw_tag "$H1")" v1.0.0
has ".bashrc is the starter's" "$H1/.bashrc" 'gityourshtuff\}?/shell/rc\.sh'
exists "replaced .bashrc backed up" "$(first "$H1"/.dotfiles-backup/*/.bashrc)"
for f in README.md LICENSE AGENTS.md install.sh skills starter; do absent "no $f in home" "$H1/$f"; done

# --- shell startup ------------------------------------------------------------------------
step "Startup files"
for sh in $SANDBOX_SHELLS; do
    command -v "$sh" >/dev/null 2>&1 || { echo "skip  $sh (not installed)"; continue; }
    case "$sh" in
        bash) cmd='bash -i -c' ;;
        zsh) cmd='zsh -i -c' ;;
        *) cmd="$sh -l -c" ;;
    esac
    # $cmd is the shell and its options, split on purpose.
    # shellcheck disable=SC2016,SC2086 # SC2016: expanded by the shell under test
    out="$(env -i HOME="$H1" PATH="$BASE_PATH" TERM=dumb GIT_CONFIG_GLOBAL="$GIT_CONFIG_GLOBAL" \
        GITYOURSHTUFF_UPDATE_CHECK=off $cmd 'echo "H=$GITYOURSHTUFF_HOME"; echo "P=$PATH"; command -v dot-doctor' 2>"$LOG")"
    printf '%s\n' "$out" >>"$LOG"
    case "$out" in
        *"H=$H1/$FW"*"P=$H1/.local/bin:$H1/$FW/bin:"*"$H1/$FW/bin/dot-doctor"*) pass "$sh loads the framework" ;;
        *) fail "$sh loads the framework" ;;
    esac
    if [ "$sh" = bash ] || [ "$sh" = zsh ]; then
        # shellcheck disable=SC2086 # $cmd is split on purpose
        out="$(env -i HOME="$H1" PATH="$BASE_PATH" TERM=dumb GITYOURSHTUFF_UPDATE_CHECK=off \
            $cmd 'command -v use_shtuff >/dev/null && use_shtuff && command -v info' 2>"$LOG")"
        equals "$sh: use_shtuff loads shtuff" "$out" info
    fi
done

# --- update notice ------------------------------------------------------------------------
step "Update check (at most one check and one notice a day)"
C="$H1/.cache/gityourshtuff"
rm -rf "$C"
notice_shell() { with_tty env -i HOME="$H1" PATH="$BASE_PATH" TERM=dumb GIT_CONFIG_GLOBAL="$GIT_CONFIG_GLOBAL" bash -i -c 'exit 0' 2>&1 | strip; }
notice_shell >"$LOG"
exists "first terminal starts a check" "$C/checked"
i=0; while [ ! -s "$C/available" ] && [ $i -lt 30 ]; do sleep 1; i=$((i + 1)); done
has "background check finds v1.0.1" "$C/available" 'v1\.0\.1'
lacks "no notice before the check finished" "$LOG" 'v1\.0\.1'
notice_shell >"$LOG"; has "second terminal shows the notice" "$LOG" 'v1\.0\.1'
notice_shell >"$LOG"; lacks "third terminal stays quiet" "$LOG" 'v1\.0\.1'
rm -rf "$C"
with_tty env -i HOME="$H1" PATH="$BASE_PATH" TERM=dumb GITYOURSHTUFF_UPDATE_CHECK=off bash -i -c 'exit 0' >"$LOG" 2>&1
absent "GITYOURSHTUFF_UPDATE_CHECK=off turns it off" "$C/checked"

# --- first-run setup ----------------------------------------------------------------------
step "dot-init, dot-add, dot-plugin"
git init -q --bare "$T/user.git"
check "dot-init" in_home "$H1" dot-init --name "Test User" --email test@example.invalid \
    --origin "$T/user.git" --commit --yes --no-plugins
has "identity in ~/.gitconfig" "$H1/.gitconfig" 'test@example\.invalid'
equals "origin set" "$(git -C "$H1" remote get-url origin 2>/dev/null)" "$T/user.git"
check "push to origin" git -C "$H1" push -q -u origin main

echo 'set number' >"$H1/.vimrc"
check "dot-add ~/.vimrc" in_home "$H1" dot-add "$H1/.vimrc"
has "rule added after the managed block" "$H1/.gitignore" '^!/\.vimrc$'
check ".vimrc staged" sh -c "git -C '$H1' diff --cached --name-only | grep -qx .vimrc"
echo 'KEY=secret' >"$H1/.env"
refuse "dot-add refuses a secret" in_home "$H1" dot-add "$H1/.env"
refuse "dot-add refuses the framework" in_home "$H1" dot-add "$H1/$FW"
git -C "$H1" commit -qm "Track vimrc"

check "dot-plugin new mine" in_home "$H1" dot-plugin new mine
exists "plugin made in the user's folder" "$H1/.config/dotfiles/plugins/mine/installed"
in_home "$H1" dot-plugin list >"$T/plugins" 2>&1
has "dot-plugin list shows yours" "$T/plugins" 'mine'
has "dot-plugin list shows shipped ones" "$T/plugins" 'flutter'

# --- backup and restore -------------------------------------------------------------------
step "dot-backup, dot-restore"
check "dot-backup --name t" in_home "$H1" dot-backup --name t --no-plugins
b="$(first "$H1"/.dotfiles-backup/*-t)"
exists "backup folder" "$b/.bashrc"
cp "$H1/.bashrc" "$T/bashrc.orig"
echo 'broken' >"$H1/.bashrc"
check "dot-restore --yes" in_home "$H1" dot-restore --yes --no-plugins "$(basename "$b")"
check ".bashrc restored" cmp "$H1/.bashrc" "$T/bashrc.orig"

# --- updates ------------------------------------------------------------------------------
step "dot-update"
check "dot-update" in_home "$H1" dot-update --no-backup --no-plugins
equals "moved to the patch release v1.0.1" "$(fw_tag "$H1")" v1.0.1
has "minor release reported" "$LOG" 'v1\.1\.0'
has ".gitignore block synced" "$H1/.gitignore" '^!/\.inputrc$'
has "user's rule kept" "$H1/.gitignore" '^!/\.vimrc$'
equals "update committed" "$(head_subject "$H1")" "Update gityourshtuff to v1.0.1"
absent "notice cleared" "$C/available"
refuse "--upgrade to a missing release" in_home "$H1" dot-update --upgrade v9.9.9 --no-backup --no-plugins
refuse "--latest is gone" in_home "$H1" dot-update --latest --no-backup --no-plugins
check "dot-update --upgrade" in_home "$H1" dot-update --upgrade --no-backup --no-plugins
equals "upgraded to v1.1.0" "$(fw_tag "$H1")" v1.1.0
git -C "$H1/$FW" commit -q --allow-empty -m "Not a release"
refuse "dot-update refuses a framework off a tag" in_home "$H1" dot-update --no-backup --no-plugins
git -C "$H1/$FW" checkout -q v1.1.0
check "push to origin" git -C "$H1" push -q origin main

step "dot-doctor"
check "dot-doctor" in_home "$H1" dot-doctor --no-plugins
lacks "dot-doctor reports no errors" "$LOG" 'ERROR'

# --- second machine -----------------------------------------------------------------------
step "Second machine (install.sh with DOTFILES_URL)"
H2="$T/home2"; mkdir -p "$H2"
check "install.sh" as_user "$H2" env DOTFILES_URL="$T/user.git" bash "$ROOT/install.sh"
equals "same framework release" "$(fw_tag "$H2")" v1.1.0
exists "user's file" "$H2/.vimrc"
exists "shtuff" "$H2/$FW/shtuff/shtuff"
check "dot-doctor" in_home "$H2" dot-doctor --no-plugins

# --- migrating an old template copy -------------------------------------------------------
step "Migrating an old template copy (install.sh --migrate)"
moved="$(git -C "$ROOT" rev-list -1 HEAD -- .local/share/dotfiles/common.sh)"
if [ -z "$moved" ] || ! git -C "$ROOT" rev-parse -q --verify "$moved^" >/dev/null; then
    : >"$LOG"; fail "find the last template commit (a shallow clone? fetch the full history)"
else
    git init -q --bare "$T/fork.git"
    git -C "$ROOT" push -q "$T/fork.git" "$moved^:refs/heads/main"
    H3="$T/home3"; mkdir -p "$H3"
    check "install the old copy" as_user "$H3" env DOTFILES_URL="$T/fork.git" bash "$ROOT/install.sh"
    # The user's own changes: an alias in .bashrc, a rule, and a tracked file.
    echo "alias ll='ls -l'" >>"$H3/.bashrc"
    awk '{ print } /^!\/\.gitconfig$/ { print "!/.vimrc" }' "$H3/.gitignore" >"$T/gi" && cat "$T/gi" >"$H3/.gitignore"
    echo 'syntax on' >"$H3/.vimrc"
    git -C "$H3" add .bashrc .gitignore .vimrc && git -C "$H3" commit -qm "My changes"
    git -C "$H3" push -q origin main
    H4="$T/home4"; mkdir -p "$H4"
    check "install the old copy on another machine" as_user "$H4" env DOTFILES_URL="$T/fork.git" bash "$ROOT/install.sh"

    check "install.sh --migrate" in_home "$H3" env GITYOURSHTUFF_VERSION=v1.0.0 bash "$ROOT/install.sh" --migrate
    equals "framework added at v1.0.0" "$(fw_tag "$H3")" v1.0.0
    equals "migration committed" "$(head_subject "$H3")" "Use gityourshtuff v1.0.0 as a dependency"
    equals "on its own branch" "$(git -C "$H3" symbolic-ref --short HEAD)" gityourshtuff-migration
    has ".bashrc loads the framework" "$H3/.bashrc" 'gityourshtuff\}?/shell/rc\.sh'
    has ".bashrc keeps the alias" "$H3/.bashrc" "alias ll="
    has ".gitignore keeps the user's rule" "$H3/.gitignore" '^!/\.vimrc$'
    has ".gitignore has the managed block" "$H3/.gitignore" '^# >>> gityourshtuff >>>'
    check "old framework files untracked" sh -c "! git -C '$H3' ls-files | grep -Eq '^(\.local/bin/dot-|\.local/share/(dotfiles|shtuff))'"
    absent "old shtuff folder removed" "$H3/.local/share/shtuff"
    absent "old common.sh removed" "$H3/.local/share/dotfiles/common.sh"
    absent "template's AGENTS.md removed from home" "$H3/AGENTS.md"
    exists "user's file kept" "$H3/.vimrc"
    check "dot-doctor after migrating" in_home "$H3" dot-doctor --no-plugins
    lacks "dot-doctor reports no errors" "$LOG" 'ERROR'
    check "push the migration" git -C "$H3" push -q origin gityourshtuff-migration:main

    # The other machine still runs the old dot-update: the first run pulls the migration, the
    # second (now the framework's) cleans up what the template left.
    in_home "$H4" .local/bin/dot-update >"$LOG" 2>&1
    check "dot-update after the migration" in_home "$H4" dot-update --no-backup --no-plugins
    equals "framework moved to v1.0.1 there" "$(fw_tag "$H4")" v1.0.1
    absent "old shtuff folder removed there" "$H4/.local/share/shtuff"
    absent "old submodule data removed there" "$(git -C "$H4" rev-parse --path-format=absolute --git-path modules/.shtuff)"
    equals "sparse checkout turned off" "$(git -C "$H4" config --bool core.sparseCheckout || echo false)" false
    check "dot-doctor there" in_home "$H4" dot-doctor --no-plugins
fi

# --- uninstall ----------------------------------------------------------------------------
step "dot-uninstall"
check "dot-uninstall --remove-files --yes" in_home "$H1" dot-uninstall --remove-files --yes
absent "bare repo removed" "$H1/.dotfiles.git"
absent "framework removed" "$H1/$FW"
absent ".bashrc removed" "$H1/.bashrc"
exists "untracked file kept" "$H1/.env"

printf '\n%s passed, %s failed\n' "$PASSED" "$FAILED"
[ "$FAILED" -eq 0 ]
