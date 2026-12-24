---
name: upgrade-shtuff
description: Move the shtuff submodule that the gityourshtuff framework pins to a new minor or major release, in a clone of the framework repo - read its release notes and MIGRATION.md, find the dot-* commands, helpers, plugin hooks and skills it affects, port them, test, and commit the bump for a framework release. Use when a newer shtuff is out and the user maintains the framework, or wants a feature from a newer shtuff.
---

# Upgrade shtuff to a new minor or major version

shtuff is the gityourshtuff framework's own submodule (`shtuff/` in the framework repo),
pinned to a release tag. Dotfiles repos never move it: they get whichever shtuff the
framework release they're on pins. So a shtuff bump is a change to the **framework repo**,
shipped in a framework release (`release:cut-release`). The `dot-*` commands, `common.sh`,
`plugins.sh` and the shipped plugin hooks are written against one shtuff API, which is why a
minor or major move needs porting. Work in a normal clone of the framework repo (the
`rmayobre/gityourshtuff` repo or the user's fork of it), not in `~/.local/share/gityourshtuff`.

## 1. See what changed

```sh
FW=PATH-TO-FRAMEWORK-CLONE; SM="$FW/shtuff"
git -C "$SM" fetch --tags origin
git -C "$SM" describe --tags --exact-match          # current, e.g. v2.0.3
git -C "$SM" tag --list 'v[0-9]*' --sort=-v:refname | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head
NEW=vX.Y.Z
git -C "$SM" show "$NEW:MIGRATION.md"                # breaking changes, newest first
git -C "$SM" log --oneline "$(git -C "$SM" describe --tags --exact-match)..$NEW"
```

Also read the release notes at https://github.com/rmayobre/shtuff/releases. Summarize for the
user what breaks, what is new and useful, and whether the move is worth it now. A minor
release should not break scripts (check MIGRATION.md anyway); a major one will.

## 2. Find what uses the changed API

For every renamed or removed function, flag, setting or exit code, search the code that
loads shtuff:

```sh
cd "$FW"
git grep -nE 'NAME1|NAME2|--old-flag|SHTUFF_OLD' -- bin lib plugins shell skills
```

Places that name shtuff's version or API directly and usually need updating:

- `lib/common.sh`: how shtuff is loaded (`SHTUFF_HOME`, the root file name,
  `SHTUFF_LOG_TERMINAL`), and `run_monitored`, which wraps `task`.
- `bin/dot-doctor`: the release check (`v2.*`).
- `plugins/_template/*`: the `DOT_COMMON` notes list shtuff functions.
- `shell/functions.sh`: `use_shtuff`.
- `AGENTS.md`, `README.md`, `MIGRATION.md` and the skills in `skills/` describe the shtuff API.
- Users' own scripts that `use_shtuff` or source `common.sh` may break too: a shtuff major
  bump makes a framework major release, with the steps in `MIGRATION.md`.

## 3. Move and port

Work on a branch so the old version stays one command away:

```sh
git -C "$FW" switch -c upgrade-shtuff-$NEW
git -C "$SM" checkout --quiet "$NEW" && git -C "$FW" add shtuff
```

Port each affected call. Keep the commands bash 3.2-safe (`dotfiles:check-portability`).

## 4. Test

Point a test dotfiles install at the clone (the framework's `AGENTS.md` has a sandbox recipe:
a throwaway `HOME`, `GITYOURSHTUFF_URL` set to the clone and a local `vX.Y.Z` tag), then,
without changing the system:

```sh
dot-doctor
dot-backup --name upgrade-test && dot-restore --list && dot-restore --dry-run
dot-plugin list
dot-add --dry-run ~/.profile
for c in "$FW"/bin/dot-*; do "$c" --help >/dev/null || echo "FAIL $c"; done
bash -n "$FW"/bin/dot-* ; shellcheck -s bash "$FW"/bin/dot-* "$FW"/lib/*.sh
```

Also try a prompt with no terminal: when there is something to restore, `dot-restore
</dev/null` should exit 1 and ask for `--yes`. Say which tests ran and which couldn't (macOS, real plugin installs).

## 5. Commit

One commit, e.g. `Upgrade shtuff to vX.Y.Z`, listing what was ported, plus a `MIGRATION.md`
entry if users' scripts are affected. Open a pull request when the user agrees; dotfiles
repos get it once a framework release that contains it is tagged (a minor or major release,
which they take with `dot-update --upgrade`). Update the docs pages that name the shtuff
version (on the `docs` branch) in a matching change.

If something can't be ported cleanly, stop and go back: `git -C "$FW" switch main &&
git -C "$FW" submodule update`.
