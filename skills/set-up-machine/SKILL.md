---
name: set-up-machine
description: Set up the user's GitYourShtuff dotfiles on a new or freshly wiped Mac or Linux machine - prerequisites, the installer, first-run setup with dot-init, plugins, per-machine overrides and a final dot-doctor. Use when the user is setting up a new computer, VM or container with their dotfiles, or reinstalling them.
---

# Set up a machine with the dotfiles

The dotfiles install as a bare repo (`~/.dotfiles.git`) plus a git worktree whose path is
`$HOME`, with the gityourshtuff framework as a submodule at `~/.local/share/gityourshtuff`
(pinned to a release tag; it brings shtuff with it). The installer is `install.sh` in the
framework repo, `rmayobre/gityourshtuff`. Work through the steps in order and stop to report
anything that fails.

## 1. Before the installer

- **Which repo?** Ask for the user's own dotfiles repo (`https://github.com/USER/REPO.git`).
  If they have none yet, the installer's `--new` starts one from the framework's starter files.
  Never the framework repo itself.
- **git 2.30+** must work: `git --version`. On macOS, if git is missing or prints an
  `xcrun` error, run `xcode-select --install` and wait for it to finish.
- **curl** is needed for the one-line install.
- **Pushing from this machine?** For an `ssh` URL (`git@github.com:...`) the machine needs an
  SSH key added to GitHub. Keys are never part of the dotfiles. Read-only machines can use
  the `https` URL.
- **Existing dotfiles:** the installer moves any file it would overwrite to
  `~/.dotfiles-backup/<timestamp>/`. Tell the user that, so nothing seems lost.
- It refuses to run if `~/.dotfiles.git` or `~/.git` already exists. On a reinstall, ask
  before moving either aside. Never delete them.

## 2. Run the installer

Show the user the command and let them run it (or run it with their go-ahead):

```sh
# Their existing dotfiles repo:
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh \
  | DOTFILES_URL=https://github.com/USER/REPO.git bash
# No repo yet: start one from the starter files (then create an empty repo for origin):
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --new
```

To read it first: download it with `-o install.sh`, `less install.sh`, then
`DOTFILES_URL=... bash install.sh`. Options: `DOTFILES_GIT` (bare repo location),
`DOTFILES_REF` (branch), `DOTFILES_EXCLUDE` (repo-only files kept out of `$HOME`),
`GITYOURSHTUFF_VERSION` (the release to pin with `--new`; default the newest).

If the installer ends by saying the repo was made from the old template, the repo carries
its own copy of the framework: offer `install.sh --migrate` (see the framework's
`MIGRATION.md`), which converts it on a new branch.

Then **open a new shell**, or the `dot-*` commands won't be on `PATH` yet.

## 3. First-run setup

```sh
dot-init
```

- On the **first machine** of a new repo (`--new`), it asks for the git name and email
  (replacing `Your Name` / `you@example.com` in `~/.gitconfig`) and the repo URL for
  `origin` (an empty repo the user created). Commit with `--commit` and push.
- On **every later machine** the identity is already in the repo, so `dot-init` keeps it
  and only offers to install the enabled plugins.
- Without a terminal (a script, a container), pass everything as flags:
  `dot-init --name ... --email ... --origin ... --yes`.

## 4. Plugins

`dot-init` lists the enabled plugins (`~/.config/dotfiles/plugins.list`) that aren't
installed and asks before installing. Plugins with a `needs-sudo` file ask for the password
first. A failing plugin is reported and the rest carry on. Retry one with
`dot-plugin run init NAME` (the `dot-plugins:maintain-plugin` skill helps debug it).

For software this machine should or shouldn't have, create the git-ignored
`~/.config/dotfiles/plugins.local`: `name` adds a plugin, `-name` turns one off.

## 5. Restore data (optional)

If the user has a backup from the old machine (`~/.dotfiles-backup/...` copied over),
`dot-restore --list` and `dot-restore NAME` bring back files and plugin data. On a new
machine, install plugins first, then restore, so their `restore` hooks run.

## 6. Check

```sh
dot-doctor
```

Expected warnings on a fresh machine: none, except perhaps a plugin that is enabled but
not installed. Use the `machines:fix-doctor` skill for anything else.

## 7. Claude Code (if the user uses it)

`~/.claude/settings.json` came with the dotfiles and registers the `dotfiles` marketplace,
so the next Claude Code start adds it. Plugins the user installed on another machine are in
`enabledPlugins` there and download on their own. Otherwise: `/plugin install
dotfiles@dotfiles`, and so on.

Finish with a short summary: what was installed, what was backed up and where, which
plugins failed or were skipped, and what `dot-doctor` reported.
