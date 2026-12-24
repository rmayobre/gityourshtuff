---
title: Moving to shtuff 2
sidebar_position: 6.5
---

# Moving to shtuff 2

The framework pins [shtuff](https://rmayobre.github.io/shtuff/) 2. shtuff 2 is a rewrite with no
backward compatibility: the `dot-*` commands and `common.sh` changed with it, and so may your own
scripts. You get shtuff with the framework, so there is nothing to bump yourself.

## What changes for you

- **The commands no longer need a newer bash on macOS.** shtuff 2 supports bash 4.2 or newer, zsh 5.0 or
  newer and POSIX shells, and falls back to its POSIX flavor on an older bash.
- **`use_shtuff` works in zsh too**, and loads shtuff from
  `~/.local/share/gityourshtuff/shtuff/shtuff`. The old `shtuff.sh` entry point is gone.
- **Log lines look different:** `2026-12-18 05:33:04 +0000 [INFO] message`. The level is in
  capitals and the timestamp is always shown, so `LOG_TIMESTAMP` no longer does anything.
- **`dot-doctor` checks the shtuff version**, and reports a shtuff 1 checkout as an error.
- **`dot-restore` and `dot-uninstall` need `--yes` without a terminal.** They used to wait for
  an answer; now they exit 1 and say so.
- **Your own scripts and plugin hooks** that call shtuff functions may need changes. The ones
  you are most likely to meet:

| shtuff 1 | shtuff 2 |
|----------|----------|
| `. shtuff.sh` | `source ~/.local/share/gityourshtuff/lib/common.sh`, or `source "$DOT_COMMON"` in a hook |
| `monitor --message M -- CMD` | `task --pending M CMD`, or `run_monitored M CMD` from `common.sh` |
| `copy SRC DEST` | `copy SRC --to DEST` (refuses to overwrite without `--force`) |
| `delete DIR` | `delete --recursive DIR` |
| `uninstall PKG` | `remove PKG` |
| `update` (upgraded everything) | `update && upgrade` |
| `LOG_LEVEL=DEBUG` | `SHTUFF_LOG_LEVEL=debug` |
| `IS_DRY_RUN=true` | `SHTUFF_DRY_RUN=on` |

shtuff's [migration guide](https://rmayobre.github.io/shtuff/migration) lists every change.

## Bring your copy up to date

A repo made from the template before shtuff 2 carries its own copy of the framework and of
shtuff 1. [Moving from the template](migrating.md) replaces both with the framework as a
dependency, which brings shtuff 2, and keeps your own files. Then update your own commands and
plugin hooks for the table above, and check with `dot-doctor`.
