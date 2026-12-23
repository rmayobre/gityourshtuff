---
title: Moving from the template
sidebar_position: 6.4
---

# Moving from the template

GitYourShtuff used to be a GitHub template. "Use this template" (or a fork) gave you a copy of
the whole thing, framework included, so fixes made after that never reached you unless you
merged them by hand. Now the framework is a dependency: your repo holds only your own files and
pins the framework as one submodule. Moving over takes one command and keeps your changes.

## Run it

On one machine, with everything committed:

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --migrate
```

It works on a new branch, `gityourshtuff-migration`, so your main branch is untouched until you
merge. It adds the framework at its newest release (or `GITYOURSHTUFF_VERSION`), then runs
`dot-migrate`, which saves a `before-migrate` backup and:

- **Removes the framework files your repo carries:** the `dot-*` commands in `~/.local/bin`,
  `~/.local/share/dotfiles/`, and your own shtuff submodule. The framework provides them now.
  Your own commands in `~/.local/bin` stay, and any that loaded the old `common.sh` are pointed
  at the framework's.
- **Removes the shipped plugins** (`_template`, `flutter`, `docker`, `nvidia-drivers`) from
  `~/.config/dotfiles/plugins/` if you never changed them. A plugin you changed stays, and
  replaces the shipped one. Your own plugins stay.
- **Removes the template's repo-only files** (`README.md`, `LICENSE`, `AGENTS.md`, `CLAUDE.md`,
  `install.sh`, `.claude-plugin/`, `skills/`) if you never changed them. Changed ones stay.
- **Rewrites your shell files** (`.bashrc`, `.zshrc`, `.profile`, `.bash_profile`, `.zprofile`
  and `.config/shell/*.sh`) as the starter's, which load the framework's defaults first. Lines
  you added are kept: merged in place when git can do it cleanly, otherwise added at the end
  under a `# --- Kept by dot-migrate` comment for you to check.
- **Rebuilds `.gitignore`** as the framework's managed block followed by your own rules.
- **Points the Claude Code marketplace** in `.claude/settings.json` back at the framework repo,
  where the skills live now.
- **Commits** the result and lists what to look at.
- **Cleans up what the template leaves behind:** the old `~/.local/share/shtuff` folder and its
  git data in `~/.dotfiles.git`, untracked copies of the template's repo-only files in your home
  that you never changed (a `~/README.md` of your own stays), and the sparse checkout that hid
  them, once none is left in your repo.

A file counts as unchanged when it is byte for byte one of the versions the template ever had,
so this works whether you used "Use this template" or a fork.

## Then

1. Look over the commit: `git show --stat HEAD`, and `git diff main` for the details.
2. Open a new shell (the old one still has the old `PATH`) and run `dot-doctor`.
3. Keep it: `git checkout main && git merge gityourshtuff-migration && git push`. Or drop it:
   `git checkout main && git branch -D gityourshtuff-migration`.
4. On your other machines, run `dot-update` twice: the old one pulls the change in and checks out
   the new submodule, and the new one does the same cleanup there. Then open a new shell.

Nothing is lost along the way. Every file as it was is in the `before-migrate` backup
(`dot-restore --list`) and on your main branch until you merge.

## What changes for you

- The `dot-*` commands come from `~/.local/share/gityourshtuff/bin`, on your `PATH` after
  `~/.local/bin`.
- `dot-update` takes the framework's patch releases and commits them; `--upgrade` takes minor
  and major releases. `--latest` is gone. See [Updating](updating.md).
- New terminals tell you about a release at most once a day.
- `.gitignore` has a gityourshtuff block that `dot-update` keeps up to date; your rules go after
  it. See [Whitelisting files](whitelisting.md).
- Shipped plugins update with the framework; yours live in `~/.config/dotfiles/plugins/`. See
  [Plugins](plugins.md).
- Your own commands load `common.sh` from
  `${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/lib/common.sh`.
