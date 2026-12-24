---
name: check-portability
description: Review shell files in the user's GitYourShtuff dotfiles for Linux and macOS portability - bash 3.2, POSIX sh startup files, BSD versus GNU tool flags, zsh differences. Use before committing changes to shell startup files, install.sh, dot-* commands or plugin hooks, or when something works on Linux but breaks on a Mac.
---

# Check shell portability

The dotfiles must work on Linux and on macOS, whose stock bash is 3.2 and whose tools are
BSD, not GNU. Which rules apply depends on the file:

| File | Runs under | Rules |
|------|-----------|-------|
| `.profile`, `.zprofile`, `.config/shell/env.sh`, plugin `env.sh`, the framework's `shell/env.sh` and `lib/check-update.sh` | every login shell (sh, bash, zsh) | POSIX sh, fast, silent, no shtuff |
| `.bashrc`, `.bash_profile` | bash 3.2+ | bash 3.2, no shtuff at startup |
| `.zshrc`, `.config/shell/aliases.sh`, `functions.sh`, the framework's `shell/rc.sh`, `functions.sh`, `update-check.sh` | bash and zsh | code both shells read the same way |
| `install.sh` (framework) | bash 3.2, before the repo or shtuff exist | self-contained, bash 3.2 |
| `~/.local/bin/*`, the framework's `bin/dot-*`, plugin hooks | bash (shtuff loaded through `common.sh`) | bash 3.2-safe; shtuff picks its flavor |

The user's files are in `~`; the framework's are in `~/.local/share/gityourshtuff` and are
changed in the framework repo, not there.

## What to look for

**bash 4+ features** (break on macOS's bash 3.2):
`mapfile`/`readarray`, `declare -A` (associative arrays), `${var,,}` / `${var^^}`,
`&>>`, `|&`, `coproc`, `declare -n` / `local -n`, `${var@Q}`, negative array indexes
(`${a[-1]}`), `printf -v` into an array element, `wait -n`, `$EPOCHSECONDS`.

**GNU-only flags** (break with BSD tools):
- `sed -i 's/x/y/' f` needs a suffix on BSD. Write to a temp file and move it, or use
  shtuff's `write`.
- `readlink -f`: use `cd "$(dirname "$f")" && pwd -P` instead.
- `sort -V`: for git tags use `git tag --sort=-v:refname`.
- `date -d`, `date --iso-8601`: use `date -u +%Y-%m-%dT%H:%M:%SZ`.
- `grep -P`: use `grep -E`.
- `xargs -r`: test for empty input first.
- `stat -c` (GNU) vs `stat -f` (BSD), `cp -t`, `mktemp` without a template on old macOS,
  `find -printf`, `du -b`, `base64 -w`, `tar --transform`.

**POSIX sh files** (`.profile`, `env.sh`): no `[[ ]]`, arrays, `local`, `function name {`,
`source` (use `.`), `==` in `[`, `$'...'`, `echo -e`, process substitution `<(...)`.
They must not print anything, start slow programs, or `exit` (they are sourced).

**bash and zsh both:** zsh doesn't word-split unquoted variables, arrays start at 1, an
unmatched glob is an error (loop over folders and test with `[ -r ]`, as `env.sh` does),
and `status` and `path` are special variables.

## How to check

```sh
shellcheck --shell=sh ~/.profile ~/.config/shell/env.sh
shellcheck --shell=bash ~/.bashrc ~/.local/bin/*
zsh -n ~/.zshrc
bash -n FILE; sh -n FILE        # syntax only
```

ShellCheck doesn't catch bash 3.2 or BSD issues, so also search for the patterns above:

```sh
grep -nE 'mapfile|readarray|declare -A|\$\{[a-zA-Z_]+(,,|\^\^)|&>>|local -n|sed -i |readlink -f|sort -V|date -d|grep -P|xargs -r' FILE...
```

For a real test without a Mac, bash 3.2 runs in Docker (`docker run --rm -v "$PWD:/w" -w /w
bash:3.2 bash FILE`); the BSD tools still need a Mac. Say plainly which of these checks you
ran and which you couldn't.

Report each finding with the file, line, why it breaks and the portable replacement, then
fix the ones the user wants fixed.
