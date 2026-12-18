---
title: Updating
sidebar_position: 6
---

# Updating

`dot-update` pulls your latest dotfiles and keeps submodules in step. It lives in
`~/.local/bin`, which is on your `PATH` once `env.sh` has loaded, so open a new shell after
installing and run it from anywhere.

```bash
dot-update                     # pull, then sync submodules to the pinned commits
dot-update --latest            # also move submodules to their newest patch release
dot-update --latest --commit   # ...and commit the bump
```

## What it does

1. Stops if you have uncommitted changes to tracked files, so a pull can't clobber them.
   Commit or stash first.
2. Pulls the current branch from `origin` (fast-forward only), with a progress spinner.
3. Syncs submodules to the commits your repo pins, initializing any that are missing.
4. With `--latest`, fetches tags in each submodule and checks out the newest stable release
   tag with the same major and minor version (`vX.Y.Z`; betas and release candidates are
   ignored), so shtuff 2.0.0 can move to 2.0.4 but not to 2.1.0 or 3.0.0. If a newer feature or
   major release exists, it warns and prints the command to move to it. The change is staged.
5. With `--commit` as well, commits the staged bump. Run `git push` afterwards to publish it.
6. Runs the `update` hook of each enabled, installed [plugin](plugins.md). A failing plugin is
   reported and never stops the update.

## Options

| Option | Effect |
|--------|--------|
| _(none)_ | Pull and sync submodules to the pinned commits |
| `--latest` | Move each submodule to its newest patch release (same `X.Y`), and stage the change |
| `--commit` | With `--latest`, commit the staged bump (error without `--latest`) |
| `--no-plugins` | Don't run the `update` hook of installed [plugins](plugins.md) |
| `--strict` | Exit 1 if a plugin failed to update (otherwise it is only reported) |
| `-h`, `--help` | Show usage |

## Notes

- The shtuff submodule is pinned to a release tag, not `main`. Updating it is a deliberate
  step, so review the release notes before you commit a bump.
- `--latest` takes patch releases only. They only fix bugs, and shtuff is a framework, so a
  newer feature release isn't needed unless it fixes something you use, and a new major version
  can break the `dot-*` commands and your own scripts. When one is out, `--latest` warns:

  ```text
  .local/share/shtuff: v2.1.0 is out (a new feature or major version); read its release notes,
  then move to it with: git -C .local/share/shtuff checkout v2.1.0 && git add .local/share/shtuff
  ```

  Read the release notes (and, for a new major version,
  [shtuff's migration guide](https://rmayobre.github.io/shtuff/migration)), run that command,
  check with `dot-doctor`, and commit the bump. In Claude Code, the `shtuff:upgrade-shtuff` skill
  does this for you: it finds and ports the code the new version breaks ([Claude Code](claude-code.md)).
- A fast-forward pull fails if your local branch has diverged from `origin`. Resolve that with
  `git pull --rebase` or a merge, then run the script again. The `machines:sync-machines` skill
  helps with this and with settings that must differ between machines.
## Where things live

| Path | Holds |
|------|-------|
| `~/.local/bin/` | Commands, prefixed `dot-` so they don't clash with shtuff functions such as `update` and `install` |
| `~/.local/share/dotfiles/common.sh` | Shared setup that every command sources |
| `~/.local/share/shtuff/` | The shtuff 2 framework (git submodule, pinned to a release tag). Its entry point is the file `shtuff` in that folder |

Everything else under `~/.local` is ignored by the whitelist `.gitignore`, so other tools' data
stays out of your repo.

## Writing your own commands

- Put new commands in `~/.local/bin/` with a `dot-` prefix, and make them executable. The
  whitelist already allows everything in that directory.
- Source the shared helpers at the top of each command:

  ```bash
  source "$(dirname "${BASH_SOURCE[0]}")/../share/dotfiles/common.sh"
  ```

- `common.sh` loads [shtuff](https://rmayobre.github.io/shtuff/) 2. Log with its `info`, `warn`
  and `error` functions, ask with `confirm`, change files with `copy`, `move` and `delete`, and
  show progress for network steps with `run_monitored MESSAGE COMMAND...`, which runs the
  command under shtuff's `task` spinner and shows its output only if it fails. `common.sh` adds
  only helpers specific to this repo (`repo_root`, `has_tracked_changes`, `latest_stable_tag`,
  `run_monitored`, and the backup and plugin helpers).
- shtuff's `error` doesn't exit, so follow it with `exit 1`.
- shtuff 2 changed several functions: `copy` and `move` take the destination as `--to DEST`,
  `delete` needs `--recursive` for a folder, `update` only refreshes the package index (`upgrade`
  upgrades packages), and `monitor` is now `task`. See
  [shtuff's migration guide](https://rmayobre.github.io/shtuff/migration) for the full list.
- If the shtuff submodule is missing, commands tell you to run `git submodule update --init`.
- The only files that don't use shtuff are the installer (it runs before shtuff is on the
  machine) and the shell files that login shells read (`.profile`, `.zprofile`,
  `.config/shell/env.sh`).
