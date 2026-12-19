---
title: Installation
sidebar_position: 3
---

# Installation

GitYourShtuff installs as a bare repo plus a git worktree rooted at `$HOME`, using a single
remote command. The installer lives in the framework repo, `rmayobre/gityourshtuff`; what it
installs is your own dotfiles repo, with the framework as a submodule inside it.

Start new dotfiles (see [Starting your dotfiles](templating.md)):

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --new
```

Install your existing dotfiles repo, replacing `<user>` and `<repo>`:

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh \
  | DOTFILES_URL=https://github.com/<user>/<repo>.git bash
```

Convert a repo made from the old template: `bash -s -- --migrate` (see
[Moving from the template](migrating.md)).

## What it does

1. With `--new`, builds a first commit from the framework's starter files, with the framework
   pinned to its newest release (or `GITYOURSHTUFF_VERSION`).
2. Clones your repo as a bare repo at `~/.dotfiles.git`.
3. Adds a worktree rooted at `$HOME`.
4. Moves existing files it would overwrite to `~/.dotfiles-backup/<timestamp>/`.
5. Checks out your files and the framework submodule at `~/.local/share/gityourshtuff`, with
   shtuff inside it.

Open a new shell afterwards and run `dot-init` to set your git identity and `origin` (see
[Starting your dotfiles](templating.md#3-run-dot-init)).

If the installer ends by saying your repo was made from the old template, it carries its own
copy of the framework. Your files are installed and work as before; see
[Moving from the template](migrating.md) to switch to the framework as a dependency.

## Options

| Variable | Default | Purpose |
|----------|---------|---------|
| `DOTFILES_URL` | _(required, except with `--new` or `--migrate`)_ | Your repo to clone |
| `DOTFILES_GIT` | `~/.dotfiles.git` | Bare repo location |
| `DOTFILES_REF` | `main` | Branch to check out |
| `DOTFILES_EXCLUDE` | `README.md LICENSE AGENTS.md CLAUDE.md install.sh .claude-plugin skills` | Top-level repo files and folders to keep out of `$HOME`, for repos made from the old template (space-separated; empty to check out everything; not used with `--new`) |
| `GITYOURSHTUFF_URL` | `https://github.com/rmayobre/gityourshtuff.git` | Where the framework comes from (`--new`, `--migrate`), such as your fork of it |
| `GITYOURSHTUFF_VERSION` | the newest release | Release tag to pin (`vX.Y.Z`; anything else is refused) |

## Inspect before running

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh -o install.sh
less install.sh
bash install.sh --new        # or: DOTFILES_URL=https://github.com/<user>/<repo>.git bash install.sh
```

## Repo-only files

Repos made from the old template carry the template's `README.md`, `LICENSE`, `AGENTS.md`,
`CLAUDE.md`, `install.sh`, `.claude-plugin/` and `skills/` at their top level. A sparse checkout
keeps those out of your home directory. They're still in your repo, and a normal `git pull` or
commit never touches them. A repo started with `--new` has none of them.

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
copy, backups leave it out, and `dot-uninstall --remove-files` doesn't delete it.

## Troubleshooting

- **`~/.dotfiles.git already exists`:** a previous install ran. Remove it, or set
  `DOTFILES_GIT` to another path.
- **`~/.git already exists`:** `$HOME` is already a repository; the installer won't overwrite it.
- **`no gityourshtuff release (vX.Y.Z tag) found`:** the framework URL has no release yet, or
  can't be reached. Check `GITYOURSHTUFF_URL`.
- **Something looks wrong:** run `dot-doctor`; see [Troubleshooting](troubleshooting.md).
- **With Claude Code:** the `machines:set-up-machine` skill walks through all of this ([Claude Code](claude-code.md)).
- **Undoing the install:** see [Uninstalling](uninstall.md).
- **Restoring old files:** run `dot-restore <timestamp>`, or copy them back by hand from
  `~/.dotfiles-backup/<timestamp>/`. See [Backup and restore](backup-restore.md).
