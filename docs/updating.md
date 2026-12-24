---
title: Updating
sidebar_position: 6
---

# Updating

`dot-update` pulls your latest dotfiles and moves the framework to its newest patch release.
Run it from anywhere once a new shell has put the `dot-*` commands on your `PATH`.

```bash
dot-update                     # back up, pull, take the framework's newest patch release
dot-update --upgrade           # move the framework to its newest minor or major release
dot-update --upgrade v1.4.0    # ...or to a given release
```

## What it does

1. Saves a `before-update` backup with [`dot-backup`](backup-restore.md). If that fails, nothing
   is updated.
2. Stops if you have uncommitted changes to tracked files, so a pull can't clobber them.
   Commit or stash first.
3. Pulls the current branch from `origin` (fast-forward only).
4. Syncs submodules to the commits your repo pins, initializing any that are missing.
5. Fetches the framework's release tags and checks out the newest one with the same major and
   minor version (`vX.Y.Z`; betas and release candidates are ignored), so v1.2.0 can move to
   v1.2.4 but not to v1.3.0. If a newer minor or major release exists, it says so and leaves it
   for `--upgrade`. shtuff moves with it, to the version that release pins.
6. Rewrites the gityourshtuff block of your `.gitignore` to match the release (see
   [Whitelisting files](whitelisting.md)).
7. Commits both as `Update gityourshtuff to vX.Y.Z`. Run `git push` to publish it; your other
   machines pick it up with their own `dot-update`.
8. Runs the `update` hook of each enabled, installed [plugin](plugins.md). A failing plugin is
   reported and never stops the update.

## Options

| Option | Effect |
|--------|--------|
| _(none)_ | Pull, sync submodules, take the framework's newest patch release |
| `--upgrade [vX.Y.Z]` | Move the framework to the newest release, or the one given, including a new minor or major version |
| `--no-commit` | Stage the framework bump instead of committing it |
| `--no-backup` | Skip the `before-update` backup |
| `--no-plugins` | Don't run the `update` hook of installed [plugins](plugins.md) |
| `--strict` | Exit 1 if a plugin failed to update (otherwise it is only reported) |
| `-h`, `--help` | Show usage |

## Releases only

The framework is pinned to release tags (`vX.Y.Z`), never to a branch or a bare commit, so every
machine runs a version that was released as a whole. `dot-update` only moves it between
release tags, `--upgrade` refuses anything that isn't one, and `dot-doctor` warns if the
framework is anywhere else. Pin it again with `dot-update --upgrade`.

Patch releases only fix things, so `dot-update` takes them without asking. A minor release adds
features and a major one can change how your files work: read its section in the framework's
[`MIGRATION.md`](https://github.com/rmayobre/gityourshtuff/blob/main/MIGRATION.md) first, then
run `dot-update --upgrade`, open a new shell and check with `dot-doctor`.

## The once-a-day check

You don't have to remember to look for releases. When a terminal opens, at most once a day, it
asks the framework's remote for its release tags in the background: the terminal doesn't wait
for it, and nothing in your repo changes. If there is a newer release, the next terminal prints
one line:

```text
gityourshtuff: v1.2.4 is out (fixes for v1.2.3); update with: dot-update
```

It shows at most once a day: other terminals opened the same day stay quiet. A minor or major
release gets a line pointing at `MIGRATION.md` and `dot-update --upgrade` instead. Running
`dot-update` clears the notice.

To turn the check off, add this to `~/.config/shell/env.sh`:

```sh
export GITYOURSHTUFF_UPDATE_CHECK=off
```

Its state lives in `~/.cache/gityourshtuff` (`checked` and `notified` hold dates, `available`
the notice). Delete that folder to check again in the next terminal.

## Notes

- A fast-forward pull fails if your local branch has diverged from `origin`. Resolve that with
  `git pull --rebase` or a merge, then run the command again. If two machines both moved the
  framework, keep the newer tag. The `machines:sync-machines` skill helps with this and with
  settings that must differ between machines ([Claude Code](claude-code.md)).
- `dot-update --latest` is gone: taking patch releases is now the default.
- After a repo made from the old template is migrated, `dot-update` also removes what the
  template left on this machine: the old `~/.local/share/shtuff` folder and its git data,
  untouched template files, and the sparse checkout that hid them.
- A repo made from the old template has no framework submodule yet, and `dot-update` says so.
  See [Moving from the template](migrating.md).
