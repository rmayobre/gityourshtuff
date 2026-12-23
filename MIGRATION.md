# Migrating

What each gityourshtuff release changes for your dotfiles, newest first. Patch releases
(`vX.Y.Z` with the same `X.Y`) never need steps here; `dot-update` takes them by itself.
A minor or major release is taken with `dot-update --upgrade` after reading its section.

## Unreleased

### From the template to a dependency

gityourshtuff used to be a GitHub template: your dotfiles repo was a full copy of it, so its
fixes never reached you. It is now a framework your repo pins as one submodule, at
`~/.local/share/gityourshtuff`, on a release tag, and shtuff comes with it.

**What moved.** In the framework repo: `.local/bin/dot-*` is now `bin/`,
`.local/share/dotfiles/*.sh` is `lib/`, the shipped plugins are in `plugins/`, shtuff is
`shtuff/`, the shell defaults (system bashrc, Homebrew, `PATH`, plugin `env.sh`, `use_shtuff`)
are in `shell/`, and the files a dotfiles repo starts from are in `starter/`.

**What changed for you.**

- Your `.bashrc` / `.zshrc` load the framework's `shell/rc.sh` first, and `.profile` /
  `.zprofile` load its `shell/env.sh`. Your `.config/shell/*.sh` load after them.
- `.gitignore` has a block between `# >>> gityourshtuff >>>` and `# <<< gityourshtuff <<<`
  that `dot-update` rewrites. Your own rules go after it.
- Your plugins stay in `~/.config/dotfiles/plugins/`; the shipped ones come from the
  framework, and one of yours with the same name replaces a shipped one.
- `dot-update` moves the framework to its newest patch release and commits it.
  `dot-update --latest` is gone; `dot-update --upgrade` takes minor and major releases.
- A once-a-day check in new terminals tells you about releases
  (`GITYOURSHTUFF_UPDATE_CHECK=off` turns it off).
- `dot-init` no longer points the Claude Code marketplace at your repo: the skills live in
  the framework repo, so `~/.claude/settings.json` points there.
- Your own commands in `~/.local/bin` that loaded `../share/dotfiles/common.sh` now load
  `${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/lib/common.sh`.

**How to move an existing repo.** On one machine, with everything committed:

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --migrate
```

It creates a branch `gityourshtuff-migration`, adds the framework at the newest release, and
runs `dot-migrate`, which takes a `before-migrate` backup and then:

- removes the framework files your repo carries, and its own shtuff submodule;
- removes the shipped plugins, the template's README, LICENSE, AGENTS.md, CLAUDE.md,
  install.sh and marketplace, where you never changed them (changed ones stay; a changed
  shipped plugin becomes your override of it);
- rewrites your shell files as the starter's, keeping the lines you added (merged in place,
  or at the end under a comment to check);
- rebuilds `.gitignore` as the framework's block plus your own rules;
- commits the result and lists what to look at;
- cleans up what the template leaves behind: the old `~/.local/share/shtuff` folder and its
  git data in the bare repo, untracked copies of the template's repo-only files in your home
  that you never changed (your own `~/README.md` stays), and the sparse checkout that hid
  them, once none is left in the repo.

Open a new shell, run `dot-doctor`, look over the commit, then merge the branch into your
main branch and push. On your other machines, run `dot-update` twice: the old one pulls the
change in, and the new one does the same cleanup there. Then open a new shell. Nothing is
lost: every file as it was is in the backup and on your old branch.
