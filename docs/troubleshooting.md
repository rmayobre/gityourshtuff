---
title: Troubleshooting
sidebar_position: 9
---

# Troubleshooting

## `dot-doctor`

`dot-doctor` checks your setup and tells you what needs attention. Run it first when something
looks wrong. In Claude Code, the `machines:fix-doctor` skill runs it and works through what it
reports ([Claude Code](claude-code.md)).

```bash
dot-doctor
```

Each check prints with shtuff's level label: `[INFO]` (fine), `[WARN]` (worth fixing) or
`[ERROR]` (broken), after a timestamp. It exits 1 if
anything is broken; warnings alone don't fail it.

| Check | What it looks at | If it complains |
|-------|------------------|-----------------|
| git | Version 2.30 or newer | Upgrade git (on macOS: `xcode-select --install` or Homebrew) |
| Worktree | `~/.git` is a link to a bare repo | Re-run the installer, or see [Installation](install.md) |
| Branch | You're on a branch, not a detached HEAD | `git switch main` (`dot-update` needs a branch) |
| `origin` | A remote exists and isn't the template | Create your own repo ([Creating your own repo](templating.md)), then run `dot-init` |
| `.gitignore` | The first rule is `*` | Restore it: the whitelist is what keeps the rest of `~` out of git |
| shtuff | The submodule is present, is shtuff 2, and is on a release tag | `git submodule update --init`, or `dot-update --latest`. A shtuff 1 checkout is an error: see [Moving to shtuff 2](shtuff-2.md) |
| `PATH` | `~/.local/bin` is on it in this shell | Open a new shell; `env.sh` adds it |
| `.gitconfig` | No `Your Name` / `you@example.com` placeholders | Run `dot-init` |
| Claude Code | `.claude/settings.json` doesn't still register the template's marketplace while `origin` is your own GitHub repo | Run `dot-init` ([Claude Code](claude-code.md)) |
| Sparse checkout | Reports whether repo-only files are hidden, warns if `skills/` or `.claude-plugin/` are checked out, and warns if git would treat your own file at a repo-only path (such as `~/CLAUDE.md`) as an edit of the repo's copy | Run the command it prints; for your own files at repo-only paths, run `dot-update`, which fixes that first |
| Untracked files | Files the whitelist allows but git doesn't track (how many, and the first six) | `git add <file>` or `dot-add <path>` |
| Uncommitted changes | Tracked files you changed | Commit them; `dot-update` refuses to run otherwise |
| Secrets | Tracked files that look like keys or tokens | `git rm --cached <file>`, and rotate the secret if you pushed it |
| Plugins | Each enabled [plugin](plugins.md): installed, and healthy according to its `check` hook | The warning says what to do; `dot-plugin run init NAME` for one that isn't installed. `dot-doctor --no-plugins` skips this |
| Backups | Number of backups in `~/.dotfiles-backup` | Informational |

### If a secret got committed

Removing the file from the next commit doesn't remove it from history. If it was pushed, treat the
secret as compromised: rotate it first, then rewrite history only if you need to. For future
files, `dot-add` blocks the common cases before they're staged.

## Common problems

- **`dot-update: command not found`:** `~/.local/bin` isn't on your `PATH` yet. Open a new shell,
  or run `source ~/.config/shell/env.sh`.
- **`git status` shows nothing for a new file:** the whitelist ignores it. Run `dot-add <path>`.
- **`... not found; run: git submodule update --init`:** the shtuff submodule is missing or empty,
  for example after cloning without `--recurse-submodules`. Run that command, or `dot-update`.
- **A command you wrote stopped working after the shtuff 2 update:** shtuff 2 changed several
  functions (`copy ... --to DEST`, `delete --recursive`, `task` instead of `monitor`). See
  [Writing your own commands](updating.md#writing-your-own-commands) and
  [shtuff's migration guide](https://rmayobre.github.io/shtuff/migration).
- **Where are shtuff's logs?** shtuff 2 keeps one log file per run, and `$SHTUFF_LOG_PATH` names
  it. Set `SHTUFF_LOG_LEVEL=debug` for more detail.
- **`install` or `update` behaves oddly in your shell:** you've loaded shtuff with `use_shtuff`,
  which shadows system commands of the same name. Open a new shell.
- **`no answer (not a terminal?); pass --yes ...`:** `dot-restore` and `dot-uninstall` ask before
  changing anything, and exit 1 when nobody can answer, such as in a script or over a pipe. Pass
  `--yes` once you've checked what they will do (`dot-restore --dry-run`).
- **Something broke after a change:** restore a snapshot with `dot-restore`, see
  [Backup and restore](backup-restore.md).
