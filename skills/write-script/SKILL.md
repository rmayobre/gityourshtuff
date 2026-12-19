---
name: write-script
description: Write or fix a shell script that uses the shtuff 2 framework (portable across bash, zsh and POSIX sh) - logging with info/warn/error, task spinners, confirm/question prompts, package installs with install/dependency/app, and copy/move/delete/write file operations. Use when the user wants a setup or automation script built on shtuff, asks how a shtuff function works, or is porting a script from shtuff 1.
---

# Write a script with shtuff 2

shtuff 2 is a shell framework with one API across bash 4.2+, zsh 5.0+ and POSIX sh (dash,
BusyBox ash). In GitYourShtuff dotfiles it is the submodule at `~/.local/share/gityourshtuff/shtuff`,
pinned to a release tag.

**The exact API is in the source.** Every public function has a header comment (Function,
Description, Arguments, Flags, Settings, Returns, Examples) in
`~/.local/share/gityourshtuff/shtuff/lib/*.sh` (`logging`, `task`, `package`, `file`, `prompts`, `util`).
Read the header of each function you use rather than guessing flags, and check
`~/.local/share/gityourshtuff/shtuff/docs/best-practices.md` and `MIGRATION.md` (v1 to v2 changes).
Outside the dotfiles, the docs are at https://github.com/rmayobre/shtuff.

## Loading it

```sh
#!/bin/sh
set -eu
(set -o pipefail) 2>/dev/null && set -o pipefail
SHTUFF_HOME="$HOME/.local/share/gityourshtuff/shtuff"   # dash and ash can't find it on their own
. "$SHTUFF_HOME/shtuff"
SHTUFF_LOG_TERMINAL=on                     # v2 logs only to a file unless told otherwise
```

- A dot-* command loads it through `~/.local/share/gityourshtuff/lib/common.sh` instead (see the
  `dotfiles:new-command` skill). Never source shtuff from shell startup files: it adds
  startup time and its functions shadow system commands. `use_shtuff` loads it on demand in
  an interactive shell.
- A script meant to run anywhere can ship the single built file `shtuff-VERSION.sh` from a
  release (checked against its `.sha256`) and `. ./shtuff.sh`.
- Every message also goes to a log file, `$SHTUFF_LOG_PATH` (by default under
  `${TMPDIR:-/tmp}/shtuff-UID/`). `SHTUFF_LOG_LEVEL=debug` shows `debug` lines.

## The API in brief

| Area | Functions |
|------|-----------|
| Logging | `error`, `warn`, `info`, `debug` (`error` never exits: `error "why"; exit 1`) |
| Tasks | `task [--pending T --success T --failure T --style S --display WHEN] CMD...`, `async` / `await`, `for_each LIST CMD...` |
| Prompts | `confirm [--default yes\|no] Q`, `question [--default T] [--secret] Q`, `options Q CHOICE...`, `selections Q CHOICE...`; the answer lands in `$answer` (or `--into NAME`) |
| Packages | `install NAME...`, `install --dependency D` / `--app A`, `remove`, `update`, `upgrade`, `clean`, `is_installed`, `dependency NAME --apt ... --brew ... -- default`, `app NAME --flatpak ... --cask ...` |
| Files | `copy SRC... --to DEST`, `move`, `delete [--recursive]`, `create [--directory]`, `write [TEXT] --to FILE [--append]`, `is_file`, `is_directory` |

Flags are long, with a space before the value; `--` ends flag parsing. Functions that take
a command (`task`, `async`) take their flags first and the command last.

## Rules that matter

- **Exit codes:** 0 success, 1 failure, 64 usage error everywhere; 2 and up are per function
  (prompts: 2 = nobody answered; `install`: 2 = no package manager, 3 = no root/sudo;
  file functions: 2 = refused, such as an existing destination without `--force`). Keep
  the code with `code=0; install curl || code=$?` and branch on it. The function has
  already logged why.
- **Dry run:** functions that change the system take `--dry-run`, and
  `SHTUFF_DRY_RUN=on ./script` makes every call a dry run. Try scripts that way first, and
  never run real installs or deletes to test on the user's machine without asking.
- **Prompts without a terminal** return 2 unless `--default` is given. Hooks and CI have no
  terminal; give a `--yes` flag or a default.
- **Names:** don't define functions called `install`, `copy`, `delete`, `task`, `info`, ...
  (they replace shtuff's own, and shtuff calls them too). Prefix your own (`myapp_setup`).
  Leave `_shtuff*`, `shtuff_*`, `SHTUFF_*` and leading-underscore names alone; in zsh avoid
  `status` and `path`; pass `--into` if your script already uses `answer`.
- **Portability:** use POSIX sh unless the script needs bash; no arrays, `[[ ]]` or
  `local -n` in code meant for every shell. macOS's bash 3.2 gets shtuff's POSIX flavor.
- **Output:** user-facing messages go through the logging functions, not `echo`; long
  commands go through `task`, which keeps their output in the log and shows it on failure.

## Example

```sh
#!/bin/sh
set -eu
SHTUFF_HOME="$HOME/.local/share/gityourshtuff/shtuff"; . "$SHTUFF_HOME/shtuff"; SHTUFF_LOG_TERMINAL=on

dependency build --apt build-essential --dnf gcc make --brew make -- make
code=0; install --dependency build || code=$?
case "$code" in
    0) info "Build tools ready" ;;
    2) warn "No supported package manager; install a compiler by hand" ;;
    *) exit "$code" ;;
esac

if confirm --default no "Clone the project into ~/src?"; then
    create --directory "$HOME/src"
    task --pending "Cloning" --success "Cloned" git clone https://github.com/OWNER/REPO "$HOME/src/REPO"
fi
```

Check scripts with `shellcheck --shell=sh` (or `--shell=bash`), run them once with
`SHTUFF_DRY_RUN=on`, and say which shells you actually ran them under.
