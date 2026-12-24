---
name: new-plugin
description: Create a new dotfiles plugin in the user's GitYourShtuff setup - a folder of hook scripts under ~/.config/dotfiles/plugins/NAME that dot-init installs and dot-update keeps current (an SDK, CLI tool, editor, driver or app). Use when the user wants their dotfiles to install or manage some software on every machine, or asks to "add a plugin" for it.
---

# Create a dotfiles plugin

A plugin installs and maintains software the dotfiles can't hold themselves. It is a folder
`~/.config/dotfiles/plugins/NAME/` with one executable per hook. The contract for every hook
(when it runs, exit codes, environment) is written at the top of each file in
`~/.local/share/gityourshtuff/plugins/_template/`. **Read the template files before writing hooks**,
and look at the shipped examples in `~/.local/share/gityourshtuff/plugins/` (`flutter` for a
user-level SDK, `docker` for per-OS hooks with sudo, `nvidia-drivers` for a Linux-only system
package). `dot-plugin new NAME` copies the template into `~/.config/dotfiles/plugins/NAME/`.
A plugin every gityourshtuff user could use belongs in the framework repo's `plugins/`
instead (a pull request there).

## Hooks

| Hook | Runs from | When | Required |
|------|-----------|------|----------|
| `installed` | every command | the gate: exit 0 if installed. Fast, silent, no network | yes |
| `init` | `dot-init`, `dot-plugin run init` | `installed` fails; afterwards `installed` must pass | yes |
| `update` | `dot-update`, `dot-plugin run update` | `installed` passes | no |
| `check` | `dot-doctor` | `installed` passes; exit 0 healthy, else print what's wrong | no |
| `backup` | `dot-backup` | write data to `$DOT_BACKUP_DEST` (secret-scanned) | no |
| `restore` | `dot-restore` | read it back from `$DOT_BACKUP_SRC` | no |
| `uninstall` | `dot-uninstall --remove-plugins` | remove what `init` installed; `installed` must then fail | no |

Extras: `HOOK.linux` / `HOOK.macos` win over the plain `HOOK` on that system; an empty
`needs-sudo` file makes the runner ask for the password first (hooks then use `sudo -n`);
`env.sh` is sourced by every login shell (POSIX, fast, silent, guarded).

Every hook gets `DOT_PLUGIN`, `DOT_PLUGIN_DIR` (also the working directory), `DOT_HOOK`,
`DOT_OS` (`linux`, `macos`, `other`), `DOT_ROOT` and `DOT_COMMON`. Standard input is closed,
output is only shown on failure (except `check`), and there is no time limit.

## Steps

1. **Settle the details with the user:** what to install, where (user-level software goes
   under `~/.local/share/NAME`, which the whitelist ignores), which version to pin, which
   systems (Linux, macOS, both), and whether it needs root.
2. **Create it:** `dot-plugin new NAME` (lowercase letters, digits, `-`, `_`). This copies
   the template; its `installed` exits 1 until you replace it.
3. **Delete the hooks you won't write.** The copied template hooks are comments only, so
   they "succeed" doing nothing. A leftover `uninstall` would then be reported as failed
   (the software is still installed), and a leftover `env.sh` is noise. Keep only the
   files you fill in.
4. **Write `installed`:** test for the finished result (`[ -x "$HOME/.local/share/NAME/bin/tool" ]`
   or `command -v tool`), so an interrupted install is retried.
5. **Write `init`:** `#!/usr/bin/env bash` and `set -euo pipefail`. Make it rerunnable
   (`mkdir -p`, check before cloning, clean up a partial install), non-interactive (no
   prompts, `-y` flags, `sudo -n`), pinned (a tag or release, overridable with an env var
   like `NAME_VERSION`), and print enough to debug a failure. Check required tools first
   and fail with a clear message. To use shtuff (`install` for system packages, `info`,
   `copy`, ...), `source "$DOT_COMMON"`. Never write into tracked paths of the dotfiles.
6. **Add the optional hooks that make sense:** usually `update` and `check`; `uninstall`
   only if removal is safe (never remove shared system packages or the user's data, guard
   deletes with `rm -rf "${dir:?}"`). Use per-OS files (`init.macos`) rather than big
   `case "$DOT_OS"` blocks when the steps differ a lot.
7. **Make every hook executable:** `chmod +x ~/.config/dotfiles/plugins/NAME/*` (but not
   `env.sh` or `needs-sudo`, which aren't run).
8. **Try it before enabling it:** `dot-plugin run init NAME`, then `dot-plugin list`,
   `dot-doctor` (shows `check`), and `dot-plugin run update NAME`. Run `shellcheck` on the
   hooks. On a machine where the install would be real and heavy, ask the user before
   running `init`.
9. **Enable it:** add `NAME` to `~/.config/dotfiles/plugins.list` (all machines) with a
   one-line comment, or to `plugins.local` (this machine only, git-ignored).
10. **Commit when the user agrees:** `git -C ~ add .config/dotfiles` and commit. The plugin
    folder is already whitelisted.

Keep hooks portable (see the `dotfiles:check-portability` skill): a hook runs under the
interpreter on its `#!` line, and on macOS that is bash 3.2.
