# Personal instructions for Claude Code

Claude Code reads this file in every project on this machine, alongside the project's own
CLAUDE.md. It is part of your dotfiles (~/.claude/CLAUDE.md), so every machine gets the
same copy. Keep it short, and keep secrets and machine-specific paths out of it.

Replace the examples below with your own preferences.

## How I work

- Explain the plan before making large changes.
- Don't commit or push unless I ask.

## My dotfiles

- My home folder is a git worktree of my dotfiles (a bare repo at ~/.dotfiles.git), and
  `~/.gitignore` is a whitelist. Use `dot-add PATH` to track a new file, never `git add -f`.
- The setup is built on gityourshtuff, a framework pinned as a git submodule at
  ~/.local/share/gityourshtuff (to a release tag). Don't edit files in there; `dot-update`
  moves it to new releases. The `dot-*` commands come from it; `dot-doctor` checks the setup.
- The `dotfiles` marketplace (registered in ~/.claude/settings.json) has skills for this
  setup: `/plugin install dotfiles@dotfiles` (plus `machines`, `dot-plugins`, `shtuff`,
  `marketplace` and `release`, also `@dotfiles`).
