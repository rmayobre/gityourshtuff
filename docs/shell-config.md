---
title: Shell configuration
sidebar_position: 4
---

# Shell configuration

Aliases, functions and environment variables are kept in `~/.config/shell/` and shared
by bash and zsh.

| File | Put here | Loaded by |
|------|----------|-----------|
| `env.sh` | `export` statements, `PATH` changes | `.profile`, `.zprofile`, `.bashrc`, `.zshrc` |
| `aliases.sh` | `alias name='command'` | `.bashrc`, `.zshrc` |
| `functions.sh` | shell functions | `.bashrc`, `.zshrc` |

## How loading works

Neither bash nor zsh reads these files by itself. Your `.bashrc` and `.zshrc` start with a line
that loads the framework's `shell/rc.sh` (in `~/.local/share/gityourshtuff`), and `.profile` and
`.zprofile` load its `shell/env.sh`. Those load, in order:

1. **The system's bashrc** (bash only): `/etc/bashrc` when it exists. Fedora, RHEL and macOS keep
   the default prompt, tab completion and `/etc/profile.d` scripts there, and bash doesn't read
   it by itself in terminal windows. Debian, Ubuntu and Arch use `/etc/bash.bashrc`, which bash
   reads on its own. zsh reads `/etc/zshrc` by itself.
2. **The environment** (`shell/env.sh`): Homebrew if it's installed, `PATH` with `~/.local/bin`
   first and the `dot-*` commands after it, each [plugin](plugins.md)'s `env.sh`, and then your
   `~/.config/shell/env.sh`.
3. **The framework's functions:** `use_shtuff`.
4. **Your `aliases.sh` and `functions.sh`.**
5. **The [update check](updating.md#the-once-a-day-check)**, at most once a day.

Your files come after the framework's, so anything you set wins. Put bash-only or zsh-only
settings in `.bashrc` or `.zshrc`, below the line that loads the framework. Keep that line: without
it your shell has no `dot-*` commands and none of the defaults, and on Fedora new terminals open
with a bare `bash-5.2$` prompt.

The framework's files are updated by [`dot-update`](updating.md), so don't edit them; override
them from your own files instead.

Changes take effect in new shells. To apply them to the current one:

```bash
source ~/.bashrc    # bash
source ~/.zshrc     # zsh
```

## Adding your own

**Alias** (`aliases.sh`):

```sh
alias gs='git status'
```

**Function** (`functions.sh`):

```sh
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }
```

**Variable** (`env.sh`):

```sh
export EDITOR=nvim
export PATH="$HOME/bin:$PATH"
```

## Keep them portable

These files are sourced by both shells, so stick to POSIX syntax. Avoid bash-only
features (`[[ ]]`, arrays, `function name {}`) and zsh-only features here. Put
shell-specific code directly in `.bashrc` or `.zshrc`.

## shtuff in your shell

Your interactive shells don't load [shtuff](https://rmayobre.github.io/shtuff/). Loading it costs
startup time, and its public functions include `install`, `remove`, `update`, `upgrade`,
`clean`, `copy`, `move`, `delete`, `create` and `write`, which would shadow system commands of
the same name. The `dot-*` commands load shtuff themselves, so they don't need it in your shell.

To use shtuff's functions interactively, run this in bash or zsh:

```bash
use_shtuff
```

It loads shtuff 2 from `~/.local/share/gityourshtuff/shtuff/shtuff` (the framework pins it) into
the current shell only. To load it in
every new shell anyway, add `use_shtuff` to `~/.bashrc` or `~/.zshrc`.

shtuff 2 writes its log messages to a log file by default, not to the terminal. To see them
while you work, set `SHTUFF_LOG_TERMINAL=on` before running `use_shtuff`. The
[shtuff manual](https://rmayobre.github.io/shtuff/) lists every function and setting.

## Adding more files

`.gitignore` is a whitelist. The `.config/shell/` directory is already allowed, so new
files placed inside it are tracked once you `git add` them. For files outside it, see
[Whitelisting files](whitelisting.md).

## Your own commands

Put commands in `~/.local/bin` and make them executable; the whitelist already allows that
folder, and it comes first on your `PATH`. The framework's `dot-*` commands live in
`~/.local/share/gityourshtuff/bin`, so give yours a prefix of your own rather than `dot-`, which a
later release may use.

To log, prompt and run steps the way the `dot-*` commands do, source the framework's helpers:

```bash
source "${GITYOURSHTUFF_HOME:-$HOME/.local/share/gityourshtuff}/lib/common.sh"
```

`common.sh` loads [shtuff](https://rmayobre.github.io/shtuff/) 2. Log with its `info`, `warn` and
`error` functions (`error` doesn't exit, so follow it with `exit 1`), ask with `confirm`, change
files with `copy SRC --to DEST`, `move` and `delete --recursive`, and show progress for network
steps with `run_monitored MESSAGE COMMAND...`. It also adds helpers specific to dotfiles:
`repo_root`, `has_tracked_changes`, `latest_stable_tag`, and the backup and plugin helpers. See
[shtuff's migration guide](https://rmayobre.github.io/shtuff/migration) if you're used to
shtuff 1. The `dotfiles:new-command` skill writes one for you ([Claude Code](claude-code.md)).

## Troubleshooting

- **Alias not found:** open a new shell or `source` the rc file. Aliases are not expanded in
  non-interactive scripts.
- **New file not showing in `git status`:** it is ignored. Check with
  `git check-ignore -v <path>` and add a `!` rule to `.gitignore`.
- **Variable missing in GUI apps:** those read `.profile` or your session environment, not
  `.bashrc`. Put the variable in `env.sh`.
