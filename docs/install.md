---
title: Installation
sidebar_position: 3
---

# Installation

:::warning[This repository is a template]

`rmayobre/gityourshtuff` is a template, not a dotfiles repo you install directly. Your
dotfiles live in your own copy of it, so create one first and use *its* URL in the
commands below. See [Creating your own dotfiles repo](templating.md).

:::

GitYourShtuff installs as a bare repo plus a git worktree rooted at `$HOME`, using a single
remote command. Replace `<user>` and `<repo>` with your GitHub user and dotfiles repo:

```bash
curl -fsSL https://raw.githubusercontent.com/<user>/<repo>/main/install.sh \
  | DOTFILES_URL=https://github.com/<user>/<repo>.git bash
```

## What it does

1. Clones your repo as a bare repo at `~/.dotfiles.git`.
2. Adds a worktree rooted at `$HOME`.
3. Moves existing files it would overwrite to `~/.dotfiles-backup/<timestamp>/`.
4. Checks out your files and initializes the shtuff submodule. A sparse checkout keeps the
   repo-only files (`README.md`, `LICENSE`, `AGENTS.md`, `CLAUDE.md`, `install.sh`, and the
   [Claude Code marketplace](claude-code.md) in `.claude-plugin/` and `skills/`) out of your home
   directory. They stay in the repo.

Open a new shell afterwards and run `dot-init` to set your git identity and `origin` (see
[Creating your own repo](templating.md)).

## Options

| Variable | Default | Purpose |
|----------|---------|---------|
| `DOTFILES_URL` | _(required)_ | Repo to clone |
| `DOTFILES_GIT` | `~/.dotfiles.git` | Bare repo location |
| `DOTFILES_REF` | `main` | Branch to check out |
| `DOTFILES_EXCLUDE` | `README.md LICENSE AGENTS.md CLAUDE.md install.sh .claude-plugin skills` | Top-level repo files and folders to keep out of `$HOME` (space-separated; empty to check out everything) |

## Inspect before running

```bash
curl -fsSL https://raw.githubusercontent.com/<user>/<repo>/main/install.sh -o install.sh
less install.sh
DOTFILES_URL=https://github.com/<user>/<repo>.git bash install.sh
```

## Repo-only files

The sparse checkout means your home directory doesn't get a `README.md`, `LICENSE`, `AGENTS.md`,
`CLAUDE.md`, `install.sh`, `.claude-plugin/` or `skills/` at its top level. They're still in your repo, and a normal
`git pull` or commit never touches them.

```bash
git sparse-checkout list       # show the patterns in use
git show HEAD:README.md        # read an excluded file without checking it out
git sparse-checkout disable    # check out everything
```

To change what's excluded, set `DOTFILES_EXCLUDE` when you run the installer. An empty value
checks out everything. If you already have a file at one of these paths in your home directory,
such as your own `~/README.md`, the installer moves it to the backup directory.

A file you put at one of these paths later, such as a `~/CLAUDE.md` that Claude Code's `/init`
writes when you run it in your home directory, stays yours. The installer sets git's
`sparse.expectFilesOutsideOfPatterns`, so git doesn't treat the file as an edit of the repo's
copy, backups leave it out, and `dot-uninstall --remove-files` doesn't delete it. On an install
made before this setting existed, `dot-doctor` warns about such files and `dot-update` sets it up.

## Troubleshooting

- **`~/.dotfiles.git already exists`:** a previous install ran. Remove it, or set
  `DOTFILES_GIT` to another path.
- **`~/.git already exists`:** `$HOME` is already a repository; the installer won't overwrite it.
- **Something looks wrong:** run `dot-doctor`; see [Troubleshooting](troubleshooting.md).
- **With Claude Code:** the `machines:set-up-machine` skill walks through all of this ([Claude Code](claude-code.md)).
- **Undoing the install:** see [Uninstalling](uninstall.md).
- **Restoring old files:** run `dot-restore <timestamp>`, or copy them back by hand from
  `~/.dotfiles-backup/<timestamp>/`. See [Backup and restore](backup-restore.md).
