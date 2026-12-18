---
title: Moving to shtuff 2
sidebar_position: 6.5
---

# Moving to shtuff 2

The template now pins [shtuff](https://rmayobre.github.io/shtuff/) 2.0.0. shtuff 2 is a rewrite
with no backward compatibility, so a copy of the template made before it can't be moved over by
bumping the submodule alone: the `dot-*` commands and `common.sh` changed with it.
`dot-update --latest` takes patch releases only, so it won't make this jump for you.

## What changes for you

- **The commands no longer need a newer bash on macOS.** shtuff 2 supports bash 4.2 or newer, zsh 5.0 or
  newer and POSIX shells, and falls back to its POSIX flavor on an older bash.
- **`use_shtuff` works in zsh too**, and loads shtuff from `~/.local/share/shtuff/shtuff`. The
  old `shtuff.sh` entry point is gone.
- **Log lines look different:** `2026-12-18 05:33:04 +0000 [INFO] message`. The level is in
  capitals and the timestamp is always shown, so `LOG_TIMESTAMP` no longer does anything.
- **`dot-doctor` checks the shtuff version**, and reports a shtuff 1 checkout as an error.
- **`dot-restore` and `dot-uninstall` need `--yes` without a terminal.** They used to wait for
  an answer; now they exit 1 and say so.
- **`dot-update --latest` takes patch releases only** (2.0.0 to 2.0.x). A newer feature or major
  release is reported with the command to move to it, so it can't break your commands
  unannounced.
- **Your own scripts and plugin hooks** that call shtuff functions may need changes. The ones
  you are most likely to meet:

| shtuff 1 | shtuff 2 |
|----------|----------|
| `. shtuff.sh` | `SHTUFF_HOME=~/.local/share/shtuff; . "$SHTUFF_HOME/shtuff"`, or `source "$DOT_COMMON"` in a hook |
| `monitor --message M -- CMD` | `task --pending M CMD`, or `run_monitored M CMD` from `common.sh` |
| `copy SRC DEST` | `copy SRC --to DEST` (refuses to overwrite without `--force`) |
| `delete DIR` | `delete --recursive DIR` |
| `uninstall PKG` | `remove PKG` |
| `update` (upgraded everything) | `update && upgrade` |
| `LOG_LEVEL=DEBUG` | `SHTUFF_LOG_LEVEL=debug` |
| `IS_DRY_RUN=true` | `SHTUFF_DRY_RUN=on` |

shtuff's [migration guide](https://rmayobre.github.io/shtuff/migration) lists every change.

## Bring your copy up to date

Your repo was created from the template, so it doesn't share the template's history. Take the
template's files for the parts that changed and keep your own everywhere else. From your home
directory:

```bash
dot-backup --name before-shtuff-2
git remote add template https://github.com/rmayobre/gityourshtuff.git
git fetch template main
git diff HEAD template/main --stat
```

Then check out the template's version of the framework parts. These are the files the
template owns; if you changed any of them, compare first with
`git diff HEAD template/main -- <path>`.

```bash
git checkout template/main -- .local/bin .local/share/dotfiles .config/shell/functions.sh \
    .config/dotfiles/plugins/_template
git checkout template/main -- .local/share/shtuff   # moves the submodule pin to 2.x
git submodule update --init
```

The example plugins (`flutter`, `docker`, `nvidia-drivers`) don't use shtuff, so they work as
they are. Your own `dot-*` commands in `~/.local/bin` are kept, since checkout only overwrites the files the
template has. Update any of them, and your plugin hooks, for the table above. Then check and
commit:

```bash
dot-doctor
git commit -m "Move to shtuff 2"
git push
```

If something went wrong, find the `...-before-shtuff-2` backup with `dot-restore --list` and
restore it with `dot-restore <name>` (see [Backup and restore](backup-restore.md)). On your other machines, run `dot-update` to pull the
change and update the submodule.
