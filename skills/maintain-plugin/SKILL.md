---
name: maintain-plugin
description: Review, debug, update or remove an existing dotfiles plugin in the user's GitYourShtuff setup (~/.config/dotfiles/plugins/NAME). Use when a plugin fails in dot-init, dot-update, dot-doctor, dot-backup or dot-uninstall, when the user wants to bump a pinned version, add macOS or Linux support, add a hook, or check a plugin against the hook contract.
---

# Maintain a dotfiles plugin

Plugins are folders of hook scripts: the user's in `~/.config/dotfiles/plugins/NAME/`, and
the ones that ship with the framework (`flutter`, `docker`, `nvidia-drivers`) in
`~/.local/share/gityourshtuff/plugins/NAME/`. A folder of the user's with a shipped plugin's
name replaces it whole (`dot-plugin list` shows which is which). Don't edit a shipped plugin
in place, since `dot-update` replaces the framework: copy its folder to
`~/.config/dotfiles/plugins/NAME/` and change the copy, or fix it in the framework repo with
a pull request. They are run by
`~/.local/share/gityourshtuff/lib/plugins.sh`. The contract for each hook is in the comment at the
top of `~/.local/share/gityourshtuff/plugins/_template/HOOK`; read the relevant one before changing a
hook, because the runner relies on it.

## Find out what is wrong

```sh
dot-plugin list                 # every plugin: enabled or not, installed or not
dot-doctor                      # runs each installed plugin's check hook
dot-plugin run init NAME        # retry an install; shows the hook's output on failure
dot-plugin run update NAME
```

shtuff also keeps the full output of each hook in its log file (`$SHTUFF_LOG_PATH`). To run
a hook by hand exactly as the runner does:

```sh
cd ~/.config/dotfiles/plugins/NAME && DOT_PLUGIN=NAME DOT_PLUGIN_DIR="$PWD" DOT_HOOK=init \
  DOT_OS=linux DOT_ROOT="$HOME" DOT_COMMON="$HOME/.local/share/gityourshtuff/lib/common.sh" ./init </dev/null
```

Use `DOT_OS=macos` on a Mac, and the hook's file name (`init.macos`) if it has one.

Common failures and their cause:

| Message | Cause |
|---------|-------|
| `has no 'installed' script` / `is not executable` | missing file or `chmod +x` |
| `init succeeded but 'installed' still reports it missing` | `installed` tests the wrong path, or `init` installs somewhere else (check env vars such as `NAME_HOME` in both) |
| `uninstall succeeded but 'installed' still reports it installed` | `uninstall` is a leftover template file, or `installed` finds another copy on `PATH` |
| `could not get administrator rights` | needs a `needs-sudo` file, or sudo isn't set up |
| a hook hangs | it waits for input: add `-y`, `--non-interactive`, `sudo -n`, `DEBIAN_FRONTEND=noninteractive` |
| `backup looked like it held secrets` | the backup copied a token or key; leave it out |
| `enabled but no folder` | a typo in `plugins.list` or `plugins.local` |
| works on Linux, fails on macOS | bash 3.2 or BSD tools, or a Linux-only command; add `HOOK.macos` |

## Review checklist

Go through each hook and report what doesn't hold:

- `installed`: fast, silent, no network; tests the finished result; agrees with where
  `init` installs and with what `uninstall` removes.
- `init`: `set -euo pipefail`; rerunnable; recovers from a partial install;
  non-interactive; pinned version; checks its own requirements; doesn't write into tracked
  dotfiles paths; doesn't print secrets.
- `update`: succeeds when already current; respects the same pin as `init`.
- `check`: read-only and quick; first line is the status; exits non-zero with a fix when
  unhealthy; doesn't use sudo.
- `uninstall`: removes only what `init` added; keeps user data; guarded deletes.
- `backup` / `restore`: no credentials; restore is rerunnable and says what it overwrote.
- `env.sh`: POSIX, silent, guarded on the software existing, no duplicate `PATH` entries.
- Files: hooks executable, `env.sh` and `needs-sudo` not required to be; no leftover
  template hooks; `.linux` / `.macos` variants where the steps differ.
- `shellcheck` passes; bash 3.2-safe where it runs on macOS (`dotfiles:check-portability`).

## Common changes

- **Bump a version:** change the default pin in `init` (and `update`, if it has its own),
  run `dot-plugin run update NAME`, then `dot-doctor`. Mention the new version in the
  commit message.
- **Add a system:** add `init.macos` (and the matching `installed.macos`, `update.macos`,
  `uninstall.macos` where they differ); keep the plain hook for the other system.
- **Disable on one machine:** add `-NAME` to `~/.config/dotfiles/plugins.local`.
- **Remove a plugin:** remove it from `plugins.list`; if its software should go too, run
  its `uninstall` first (`dot-uninstall --remove-plugins` does this for all plugins, so do
  it by hand for one: run the hook as shown above). Then delete the folder with
  `git -C ~ rm -r .config/dotfiles/plugins/NAME`.

Test after every change (`dot-plugin run ...`, `dot-doctor`) and commit when the user
agrees.
