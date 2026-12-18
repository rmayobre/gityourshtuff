---
title: Shell configuration
sidebar_position: 4
---

# Shell configuration

Aliases, functions and environment variables are kept in `~/.config/shell/` and shared
by bash and zsh.

| File | Put here | Loaded by |
|------|----------|-----------|
| `env.sh` | `export` statements, `PATH` changes | `.profile`, `.bashrc`, `.zshrc` |
| `aliases.sh` | `alias name='command'` | `.bashrc`, `.zshrc` |
| `functions.sh` | shell functions | `.bashrc`, `.zshrc` |

## How loading works

Neither bash nor zsh reads these files by itself. `.bashrc` and `.zshrc` each loop over `env`,
`aliases` and `functions` and source `~/.config/shell/<name>.sh` if it exists. `.profile` sources `env.sh` for login shells,
so variables are available before `.bashrc` runs.

Before your own files, `.bashrc` loads the system-wide `/etc/bashrc` when it exists. Fedora,
RHEL and macOS keep the default prompt, tab completion and `/etc/profile.d` scripts there, and
bash doesn't read it by itself in terminal windows. Debian, Ubuntu and Arch use
`/etc/bash.bashrc` instead, which bash reads on its own. If you replace `.bashrc` with your
own, keep that line, or new terminals on Fedora open with a bare `bash-5.2$` prompt.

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

It loads shtuff 2 from `~/.local/share/shtuff/shtuff` into the current shell only. To load it in
every new shell anyway, add `use_shtuff` to `~/.bashrc` or `~/.zshrc`.

shtuff 2 writes its log messages to a log file by default, not to the terminal. To see them
while you work, set `SHTUFF_LOG_TERMINAL=on` before running `use_shtuff`. The
[shtuff manual](https://rmayobre.github.io/shtuff/) lists every function and setting.

## Adding more files

`.gitignore` is a whitelist. The `.config/shell/` directory is already allowed, so new
files placed inside it are tracked once you `git add` them. For files outside it, see
[Whitelisting files](whitelisting.md).

## Troubleshooting

- **Alias not found:** open a new shell or `source` the rc file. Aliases are not expanded in
  non-interactive scripts.
- **New file not showing in `git status`:** it is ignored. Check with
  `git check-ignore -v <path>` and add a `!` rule to `.gitignore`.
- **Variable missing in GUI apps:** those read `.profile` or your session environment, not
  `.bashrc`. Put the variable in `env.sh`.
