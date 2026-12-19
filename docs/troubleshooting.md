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
| `origin` | A remote exists and isn't the framework repo | Create an empty repo of your own ([Starting your dotfiles](templating.md)), then run `dot-init` |
| `.gitignore` | The first rule is `*` | Restore it: the whitelist is what keeps the rest of `~` out of git |
| gityourshtuff block | `.gitignore` has the framework's block, and it matches the release you're on | Run `dot-update`, which rewrites it. Move your own rules below the block first |
| Framework | `~/.local/share/gityourshtuff` is on a release tag and at the commit your repo pins; your repo has no shtuff submodule of its own | `dot-update --upgrade` to pin a release; `git submodule update --init --recursive` to match the pin; `git rm .local/share/shtuff` for the old submodule |
| shtuff | The framework's shtuff is shtuff 2, on the release the framework pins | `git submodule update --init --recursive` |
| `PATH` | `~/.local/bin` and the framework's `bin/` are on it in this shell | Open a new shell; the framework's `shell/env.sh` adds them |
| Shell files | `.bashrc`, `.zshrc`, `.profile`, `.zprofile` load the framework's defaults | Compare with the framework's `starter/` files and add the line that loads `shell/rc.sh` or `shell/env.sh` |
| `.gitconfig` | No `Your Name` / `you@example.com` placeholders | Run `dot-init` |
| Sparse checkout | Repos made from the old template only: reports whether repo-only files are hidden, warns if `skills/` or `.claude-plugin/` are checked out, and warns if git would treat your own file at a repo-only path (such as `~/CLAUDE.md`) as an edit of the repo's copy | Run the command it prints; for your own files at repo-only paths, run `dot-update`, which fixes that first |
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

- **`dot-update: command not found`:** the framework's `bin/` isn't on your `PATH` yet. Open a
  new shell, or run `. ~/.local/share/gityourshtuff/shell/env.sh`.
- **`git status` shows nothing for a new file:** the whitelist ignores it. Run `dot-add <path>`.
- **`... not found; run: git -C ~ submodule update --init --recursive`:** the framework or its
  shtuff is missing or empty, for example after cloning without `--recurse-submodules`. Run that
  command.
- **`this repo doesn't use gityourshtuff as a dependency yet`:** your repo was made from the old
  template. See [Moving from the template](migrating.md).
- **`the framework isn't on a release tag`:** someone checked out a branch or commit in
  `~/.local/share/gityourshtuff`. Pin a release with `dot-update --upgrade`.
- **A command you wrote stopped working after the shtuff 2 update:** shtuff 2 changed several
  functions (`copy ... --to DEST`, `delete --recursive`, `task` instead of `monitor`). See
  [Your own commands](shell-config.md#your-own-commands) and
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
