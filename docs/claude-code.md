---
title: Claude Code
sidebar_position: 7.5
---

# Claude Code

Your dotfiles carry two things for [Claude Code](https://code.claude.com/docs):

- **Your global Claude config**, `~/.claude/CLAUDE.md` and `~/.claude/settings.json`, tracked like
  any other dotfile so every machine gets the same copy.
- **A plugin marketplace.** The repo itself is a Claude Code marketplace named `dotfiles`, with
  skills that know how these dotfiles work. You pick which of its plugins to install.

If you don't use Claude Code, neither does anything: the two files just sit in `~/.claude`.

## The marketplace

The marketplace lives at the root of the repo:

```text
.claude-plugin/marketplace.json   # the catalog: one entry per plugin
skills/NAME/SKILL.md              # one folder per skill
```

Both are repo-only: the installer's sparse checkout keeps them out of your home directory, like
`README.md` (see [Installation](install.md#repo-only-files)). It ships four plugins:

| Plugin | Skill | Use it to |
|--------|-------|-----------|
| `dotfiles` | `track-file` | Start tracking a file or an app's config folder, with the secret checks and whitelist rules done for you |
| | `new-command` | Add a `dot-*` command that follows the template's conventions |
| | `check-portability` | Review shell files for macOS (bash 3.2, BSD tools) and POSIX sh |
| `dot-plugins` | `new-plugin` | Create a [plugin](plugins.md) that installs some software on every machine |
| | `maintain-plugin` | Debug a failing plugin, review it against the hook contract, bump a version |
| `shtuff` | `write-script` | Write a script with [shtuff 2](shtuff-2.md) |
| `marketplace` | `add-skill` | Add or change a skill in this marketplace |

Claude picks a skill when your request matches it ("track my nvim config", "add a plugin that
installs Go"). You can also run one directly as `/PLUGIN:SKILL`, such as `/dotfiles:track-file`.

### Install the plugins

`~/.claude/settings.json` already registers the marketplace, so Claude Code adds it on its own the
next time it starts. Install the plugins you want from inside Claude Code:

```text
/plugin install dotfiles@dotfiles
/plugin install dot-plugins@dotfiles
/plugin install shtuff@dotfiles
/plugin install marketplace@dotfiles
```

Run `/plugin` to browse them instead. Installing writes the choice into `~/.claude/settings.json`,
so commit that change and your other machines install the same plugins.

On a machine without these dotfiles, add the marketplace by hand first:

```text
/plugin marketplace add <user>/<repo>
```

### Your own repo

The template's `settings.json` points the marketplace at the template repo. `dot-init` repoints it at
your repo once `origin` is on GitHub (see [Creating your own repo](templating.md#4-run-dot-init)), and
`dot-doctor` warns while it still points at the template. Push before you install, because Claude Code
reads the marketplace from GitHub, not from your home directory.

Updates are automatic: the marketplace has `autoUpdate` on and its plugins carry no version, so each
commit you push reaches your machines the next time Claude Code refreshes the marketplace. To update
right away, run `/plugin marketplace update dotfiles`, then `/reload-plugins`.

### Add your own skills

Ask Claude to use the `marketplace:add-skill` skill, or do it by hand. Because `skills/` isn't checked
out in your home directory, edit it in a second worktree:

```bash
git --git-dir="$HOME/.dotfiles.git" worktree add --detach ~/dotfiles-full main
cd ~/dotfiles-full
mkdir skills/my-skill && $EDITOR skills/my-skill/SKILL.md
$EDITOR .claude-plugin/marketplace.json      # add "./skills/my-skill" to a plugin's "skills"
claude plugin validate .
git add skills .claude-plugin && git commit -m "Add my-skill"
git push origin HEAD:main
cd ~ && dot-update
git --git-dir="$HOME/.dotfiles.git" worktree remove ~/dotfiles-full
```

A skill is a folder with a `SKILL.md`: YAML front matter with a `name` and a `description` (what it
does and when to use it, which is how Claude decides to load it), then the instructions. See
[Skills](https://code.claude.com/docs/en/skills) and the
[marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference) for every field.

## Global instructions and settings

| File | Holds |
|------|-------|
| `~/.claude/CLAUDE.md` | Instructions Claude reads in every project: how you like to work, your tools. The template's copy describes the dotfiles setup; replace the examples with your own. |
| `~/.claude/settings.json` | Your user settings: the marketplace, installed plugins, permissions, model. |

The whitelist allows only these two files. Everything else in `~/.claude` stays ignored:
credentials (`.credentials.json`), session history, projects and the plugin cache. `~/.claude.json`
in your home directory holds account details and is ignored too.

Two things to keep in mind:

- **Keep secrets out of `settings.json`.** It is pushed to your repo. Don't put API keys in its `env`
  block; set them in your shell from a file the whitelist ignores, or use a password manager.
  `dot-doctor` flags common token formats, including Anthropic API keys, in tracked files.
- **Claude Code edits `settings.json` too**, when you install a plugin or change a setting. Those
  edits show up in `git status` like any change to a dotfile. Commit them (`dot-update` refuses to
  run over uncommitted changes), or revert the ones you don't want to share.

Project-specific settings belong in that project's own `.claude/` folder, not here.

## Installed before the marketplace existed?

Older installs check out `skills/` and `.claude-plugin/` into your home directory. `dot-doctor`
warns about it and prints the fix:

```bash
git -C ~ sparse-checkout add '!/skills'
git -C ~ sparse-checkout add '!/.claude-plugin'
```
