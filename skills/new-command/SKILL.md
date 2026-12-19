---
name: new-command
description: Add a new command to the user's GitYourShtuff dotfiles (~/.local/bin/NAME), following the framework's conventions - common.sh, shtuff 2 logging and prompts, a usage header, macOS portability. Use when the user wants a new dotfiles command or script in ~/.local/bin, or asks to turn a shell snippet into one.
---

# Add a command

The user's own commands live in `~/.local/bin/` and are already allowed by the whitelist
(`!/.local/bin/**`), so a new file there only needs `git add`. The framework's `dot-*`
commands live in `~/.local/share/gityourshtuff/bin/`, which comes after `~/.local/bin` on
`PATH`: a command of the user's with the same name hides the framework's. So give new
commands a prefix of the user's own (`my-NAME`, their initials), not `dot-`, which a later
framework release may use. Never edit files under `~/.local/share/gityourshtuff`; `dot-update`
replaces them. Read one or two of the framework's commands first (`dot-backup` is a good
model) and match them.

## The shape of a command

```bash
#!/usr/bin/env bash
# One line on what the command does, then a sentence or two of detail.
#
# Usage: my-NAME [--dry-run] [--yes] ARG...
#
#   --dry-run  Show what would change and stop.
#   --yes      Don't ask before changing anything.
#
# Anything else a user needs to know: where files go, which variables it reads.
set -euo pipefail

source "${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/lib/common.sh"

DRY=false; YES=false; ARGS=()
while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY=true ;;
        --yes) YES=true ;;
        -h|--help) sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
        --) shift; ARGS+=("$@"); break ;;
        -*) error "unknown option: $1 (try --help)"; exit 1 ;;
        *) ARGS+=("$1") ;;
    esac
    shift
done
[ "${#ARGS[@]}" -gt 0 ] || { error "give at least one ARG (try --help)"; exit 1; }

ROOT="$(repo_root)"
info "Doing the thing in $ROOT"
```

The `sed -n '2,Np'` range in `--help` must cover the header comment exactly: update it when
the header grows.

## Rules

- **Always source `common.sh`.** It loads shtuff 2 from the framework, turns on terminal
  logging (`SHTUFF_LOG_TERMINAL=on`) and adds the repo helpers: `repo_root`,
  `has_tracked_changes`, `latest_stable_tag`, `run_monitored`, the backup helpers
  (`backup_root`, `snapshot_dotfiles`, `restore_snapshot`), the secret checks
  (`is_sensitive`, `SECRET_PATTERN`) and the plugin runner (`run_plugins`,
  `enabled_plugins`, `plugin_is_installed`). Reuse them instead of rewriting them.
- **Log with shtuff, never `echo` or `printf`:** `info`, `warn`, `error`, `debug`.
  `error` does not exit, so write `error "why"; exit 1`. Output that *is* the result
  (a list the user asked for) can go to stdout with `printf`.
- **Prompts:** `confirm`, `question`, `options` from shtuff. They return 2 when nobody can
  answer (no terminal); treat that as "no" and tell the user to pass `--yes`:
  ```bash
  status=0; confirm "Delete the old backups?" || status=$?
  case "$status" in 0) ;; 2) error "no terminal to ask; pass --yes"; exit 1 ;; *) exit 1 ;; esac
  ```
- **Files:** shtuff's `copy SRC --to DEST`, `move`, `delete [--recursive]`, `write TEXT --to FILE`,
  `create [--directory]`. They refuse to overwrite without `--force` and `delete` refuses
  protected paths. Respect `--dry-run` (shtuff's file functions take it too).
- **Long or network steps:** `run_monitored "Fetching tags" git -C "$ROOT" fetch --tags`
  shows a spinner and only prints the output on failure.
- **Don't shadow shtuff:** name your own functions with a prefix or a clear verb
  (`backup_one`, not `install`). Don't define `install`, `update`, `copy`, `task`, ...
- **Portability:** commands run on Linux and macOS with BSD tools. They need bash 4+ only
  where shtuff does; on macOS's bash 3.2 shtuff falls back to its POSIX flavor, so keep
  the command itself 3.2-safe: no `mapfile`, `declare -A`, `${var,,}`, `&>>`, and no GNU-only
  flags (`sed -i` without a suffix, `readlink -f`, `sort -V`, `date -d`, `grep -P`,
  `xargs -r`). The `dotfiles:check-portability` skill has the full list.
- **Exit codes:** 0 on success, 1 on failure. Refuse to run over uncommitted changes if
  the command rewrites tracked files (`has_tracked_changes "$ROOT"`).

## Finish

1. `chmod +x ~/.local/bin/my-NAME`
2. Run it: `my-NAME --help`, a dry run, then a real run on something harmless. Also try it
   with no terminal (`my-NAME </dev/null`) if it prompts.
3. `shellcheck ~/.local/bin/my-NAME` and `bash -n` if ShellCheck is installed.
4. `git -C ~ add .local/bin/my-NAME` and commit when the user agrees.

A command every gityourshtuff user should have belongs in the framework instead: a pull
request to the framework repo, with a `dot-` name, its line in the framework's README and a
docs page on its `docs` branch.
