---
title: Starting your dotfiles
sidebar_position: 2
---

# Starting your dotfiles

GitYourShtuff is a framework, not a template to copy. Your dotfiles repo holds only your own
files, and the framework comes in as one git submodule at `~/.local/share/gityourshtuff`,
pinned to a release tag. It brings [shtuff](https://rmayobre.github.io/shtuff/) with it. When
the framework ships a fix, [`dot-update`](updating.md) takes it, with nothing to merge.

Already made a copy of the old template? See
[Moving from the template](migrating.md) instead.

## 1. Start a repo on your machine

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --new
```

The installer builds a first commit from the framework's starter files, with the newest
framework release pinned, and installs it into your home directory (a bare repo at
`~/.dotfiles.git` and a worktree at `$HOME`; see [Installation](install.md)). Files it would
overwrite are moved to `~/.dotfiles-backup/<timestamp>/` first.

To pin a particular release, set `GITYOURSHTUFF_VERSION=vX.Y.Z`. To start from your own fork
of the framework, set `GITYOURSHTUFF_URL` to its URL.

## 2. Create an empty repo for it

On GitHub (or anywhere else), create a new, **empty** repository: no README, license or
`.gitignore`, so your first push has nothing to conflict with. Choose **Private** if you want
your dotfiles hidden. With the GitHub CLI:

```bash
gh repo create dotfiles --private
```

Throughout these docs, `<user>` is your GitHub username and `<repo>` is that repository's name.

## 3. Run `dot-init`

Open a new shell, so the `dot-*` commands are on your `PATH`, and run:

```bash
dot-init
```

It asks only for what is still unset:

- **Your name and email** replace the starter's `Your Name` and `you@example.com` in
  `~/.gitconfig`, so your commits are attributed to you.
- **The URL of your repo** becomes `origin`. It refuses the framework's own URL.

Everything can also be passed as options, which is handy for scripts:

```bash
dot-init --name "Ada Lovelace" --email ada@example.org \
         --origin git@github.com:ada/dotfiles.git --commit
```

`--commit` commits the `.gitconfig` change. Nothing is pushed for you: finish with
`git push -u origin main`, then run `dot-doctor` to check the setup.

Running it again is safe. Values that are already set are kept, and `--reconfigure` asks about
everything again. Other machines you install on get your identity from your repo, so they don't
need this step.

## 4. Make it yours

Your home directory is the checkout, so edit files in place and commit from there:

- **`.config/shell/`:** your aliases, functions and variables. See
  [Shell configuration](shell-config.md).
- **`.bashrc`, `.zshrc`, `.profile`:** they start by loading the framework's defaults; add your
  own lines below that.
- **Other dotfiles:** track them with `dot-add`. See [Whitelisting files](whitelisting.md).
- **Software:** list [plugins](plugins.md) in `.config/dotfiles/plugins.list`, or write your own.
- **Secrets:** don't commit keys, tokens or machine-specific files. The whitelist
  `.gitignore` and `dot-doctor` help, but check `git status` before you commit.

What is yours and what belongs to the framework:

| Yours (your repo) | The framework's (`~/.local/share/gityourshtuff`) |
|---|---|
| Shell startup files and `.config/shell/` | The `dot-*` commands and their helpers |
| `.gitconfig`, `.claude/CLAUDE.md`, `.claude/settings.json` | Shell defaults: system bashrc, Homebrew, `PATH`, `use_shtuff`, the update check |
| `plugins.list` and your plugins in `.config/dotfiles/plugins/` | The plugin template and the shipped plugins |
| `.gitignore`, after its `# <<< gityourshtuff <<<` line | The rules in its gityourshtuff block |
| Your commands in `~/.local/bin` | shtuff |

Don't edit files in `~/.local/share/gityourshtuff`: an update replaces them. Override them
instead. Your shell files load after the framework's defaults, a plugin of yours with a shipped
plugin's name replaces it, and a command in `~/.local/bin` comes first on `PATH`.

## 5. Install on your other machines

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh \
  | DOTFILES_URL=https://github.com/<user>/<repo>.git bash
```

If your repo is private, the machine needs access to it: use an SSH URL
(`git@github.com:<user>/<repo>.git`) with a key added to your GitHub account, or log in with
the GitHub CLI. The installer itself comes from the public framework repo, so `curl` reaches it
either way.

## 6. Keep it up to date

New terminals tell you, at most once a day, when the framework has a new release. Take it with:

```bash
dot-update
```

See [Updating](updating.md).
