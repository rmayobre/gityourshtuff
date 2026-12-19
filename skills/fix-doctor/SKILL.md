---
name: fix-doctor
description: Run dot-doctor on the user's GitYourShtuff dotfiles and fix what it reports - worktree and bare repo, origin, whitelist, shtuff submodule, PATH, placeholders, sparse checkout, untracked or uncommitted files, secrets, plugins and the Claude Code marketplace. Use when dot-doctor shows a WARN or ERROR, or when the user says their dotfiles setup seems broken.
---

# Fix what dot-doctor reports

`dot-doctor` prints one line per check: `[INFO]` fine, `[WARN]` worth fixing, `[ERROR]`
broken (exit 1). Its source, `~/.local/share/gityourshtuff/bin/dot-doctor`, shows exactly what each check
tests. Read it when a message isn't covered below.

## How to work

1. Run `dot-doctor` (add `--no-plugins` to skip plugin checks if they are slow) and list
   every WARN and ERROR.
2. Fix errors first, then warnings. For each one, say what it means and what you'll do.
   Ask before anything that deletes, rewrites history, installs software or pushes.
3. Run `dot-doctor` again and show the final summary line.

## Checks and their fixes

| Message | Fix |
|---------|-----|
| `git ... is older than 2.30` | Upgrade git (macOS: `xcode-select --install` or Homebrew). |
| `no git worktree found` | The install is missing or broken. Check `~/.git` (a file pointing at the bare repo) and `~/.dotfiles.git`. If both are gone, re-run the installer (`machines:set-up-machine`). If `~/.git` is missing but the bare repo exists, `git --git-dir="$HOME/.dotfiles.git" worktree repair "$HOME"`. |
| `... is not a bare repository` / `.git is a directory` | Not the standard layout. Explain it, and don't convert it without the user's say-so. |
| `detached HEAD` | `git -C ~ switch main` (check for local commits first: `git -C ~ log --oneline -5`). |
| `no 'origin' remote` / `origin is the template` | `dot-init --origin URL-of-their-own-repo` (origin must be their own dotfiles repo, never the gityourshtuff framework). |
| `.gitignore doesn't start with '*'` / missing | Restore it from the repo: `git -C ~ checkout -- .gitignore`, or put `*` back as the first rule. Urgent: everything in `~` could be added. |
| `.gitignore's gityourshtuff block differs` / `has no gityourshtuff block` | `dot-update` rewrites the block between the `# >>> gityourshtuff >>>` markers. Move any of the user's own rules out of the block first, or they are lost. |
| `gityourshtuff isn't on a release tag` | `dot-update --upgrade` (newest release) or `dot-update --upgrade vX.Y.Z`. The framework is only ever pinned to release tags. |
| `the framework checkout differs from the commit your repo pins` | `git -C ~ submodule update --init --recursive`, unless the user moved it on purpose: then commit it (`git -C ~ add .local/share/gityourshtuff`). |
| `shtuff isn't on the release gityourshtuff pins` | `git -C ~ submodule update --init --recursive` (shtuff is the framework's own submodule; the user never moves it). |
| `shtuff is at vX, but these commands are written for shtuff 2` | `git -C ~ submodule update --init --recursive` puts back the version the framework pins. |
| `your repo still has its own shtuff submodule` | Left from the old template layout: `git -C ~ rm .local/share/shtuff`, commit. |
| `... isn't on PATH` | Open a new shell. If it still isn't, check that `.profile` / `.zprofile` source `~/.local/share/gityourshtuff/shell/env.sh` and `.bashrc` / `.zshrc` source `shell/rc.sh` there (see the framework's `starter/`). |
| `X doesn't load gityourshtuff's shell defaults` | The file predates the framework layout. Compare with `~/.local/share/gityourshtuff/starter/X` and add its source line at the top, keeping the user's own lines. |
| `.gitconfig still has the placeholder` | `dot-init`. |
| `... is repo-only; keep it out of your home` | Run the `git -C ~ sparse-checkout add '!/...'` command it prints. |
| `git treats your own files at repo-only paths as edits` | `dot-update` fixes it before anything else (it marks those paths skipped again and sets `sparse.expectFilesOutsideOfPatterns`); the user's files are not touched. |
| `a file you create at a repo-only path ... would show as an edit` | Run the `git -C ~ config sparse.expectFilesOutsideOfPatterns true` command it prints. |
| `N file(s) allowed by .gitignore but not tracked yet` | Look at each one with the user. `git -C ~ add` the ones to keep. For the others, narrow the whitelist rule that allowed them (`git check-ignore -v --no-index FILE` names it). |
| `uncommitted changes` | `git -C ~ status --short` and `git -C ~ diff`, then commit with a clear message, or restore files the user doesn't want changed. `dot-update` won't run until this is clean. |
| `tracked files that look like secrets` | An ERROR. Use the `dotfiles:audit-secrets` skill: untrack, rotate if pushed. |
| `plugin NAME is enabled but not installed` | `dot-plugin run init NAME`, or disable it on this machine with `-NAME` in `~/.config/dotfiles/plugins.local`. |
| `plugin NAME is unhealthy: ...` | The message comes from the plugin's `check` hook and says what to do. For anything deeper, use `dot-plugins:maintain-plugin`. |
| `plugin NAME: ...` (no folder, not executable, invalid name) | Fix `plugins.list` or the plugin folder (`chmod +x` on hooks). |

A plugin problem is always a warning, never a failure of `dot-doctor` itself.

When a fix changes tracked files, commit it once the user agrees. Never push unless asked.
