---
name: upgrade-shtuff
description: Move the shtuff submodule in the user's GitYourShtuff dotfiles to a new minor or major release - read its release notes and MIGRATION.md, find the dot-* commands, helpers, plugin hooks and skills it affects, port them, test, and commit the bump. Use when dot-update --latest reports a newer shtuff version, or the user wants a feature from a newer shtuff.
---

# Upgrade shtuff to a new minor or major version

shtuff is the submodule at `~/.local/share/shtuff`, pinned to a release tag. `dot-update
--latest` only takes patch releases (same `X.Y`). It *reports* a newer minor or major
version and leaves the move to the user, because the `dot-*` commands, `common.sh`,
`plugins.sh`, plugin hooks and the user's own scripts are written against one API.
A patch release needs none of this: `dot-update --latest --commit`.

## 1. See what changed

```sh
SM=~/.local/share/shtuff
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
cd ~
git grep -nE 'NAME1|NAME2|--old-flag|SHTUFF_OLD' -- .local/bin .local/share/dotfiles \
    .config/dotfiles/plugins .config/shell
```

Places that name shtuff's version or API directly and usually need updating:

- `~/.local/share/dotfiles/common.sh`: how shtuff is loaded (`SHTUFF_HOME`, the root file
  name, `SHTUFF_LOG_TERMINAL`), and `run_monitored`, which wraps `task`.
- `~/.local/bin/dot-doctor`: the release check (`v2.*`) and its shtuff 1 message.
- `~/.config/dotfiles/plugins/_template/*`: the `DOT_COMMON` notes list shtuff functions.
- The user's own scripts that `use_shtuff` or source it.
- `AGENTS.md`, `README.md` and the skills in `skills/` (repo-only: see
  `marketplace:add-skill` for editing them) describe the shtuff API.

## 3. Move and port

Work on a branch so the old version stays one command away:

```sh
git -C ~ switch -c upgrade-shtuff-$NEW
git -C "$SM" checkout --quiet "$NEW" && git -C ~ add .local/share/shtuff
```

Port each affected call. Keep the commands bash 3.2-safe (`dotfiles:check-portability`).

## 4. Test

Without changing the system:

```sh
dot-doctor
dot-backup --name upgrade-test && dot-restore --list && dot-restore --dry-run
dot-plugin list
dot-add --dry-run ~/.profile
for c in ~/.local/bin/dot-*; do "$c" --help >/dev/null || echo "FAIL $c"; done
bash -n ~/.local/bin/dot-* ; shellcheck -s bash ~/.local/bin/dot-* ~/.local/share/dotfiles/*.sh
```

Also try a prompt with no terminal: when there is something to restore, `dot-restore
</dev/null` should exit 1 and ask for `--yes`. Say which tests ran and which couldn't (macOS, real plugin installs).

## 5. Commit

One commit, e.g. `Upgrade shtuff to vX.Y.Z`, listing what was ported. Merge into `main` and
push when the user agrees; other machines get it with `dot-update`. If the user keeps docs
on the `docs` branch, update the pages that name the shtuff version (`updating.md`,
`shtuff-2.md` or its successor) in a matching change.

If something can't be ported cleanly, stop and go back: `git -C ~ switch main &&
git -C ~ submodule update`.
