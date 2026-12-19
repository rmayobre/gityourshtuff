---
title: Plugins
sidebar_position: 7
---

# Plugins

Plugins install and maintain things a dotfiles repo can't hold itself: SDKs, editors, drivers,
CLI tools. `dot-init` offers to install the ones that aren't installed yet, and `dot-update` keeps
the installed ones up to date.

## How a plugin looks

A plugin is a folder with one executable per hook: yours in `~/.config/dotfiles/plugins/NAME/`,
and the ones that ship with the framework in `~/.local/share/gityourshtuff/plugins/NAME/`. The
runner looks in your folder first, so a plugin of yours with a shipped plugin's name replaces it
whole; `dot-plugin list` shows which is which. Each hook runs as its own process, in the plugin's
folder, with standard input closed.

| Hook | When it runs | Required |
|------|--------------|----------|
| `installed` | Gate for every other hook. Exit 0 if installed, non-zero if not. Silent and fast. | Yes |
| `init` | `dot-init`, when `installed` fails. Afterwards `installed` must succeed. | Yes |
| `update` | `dot-update`, when `installed` succeeds. | No |
| `backup` | `dot-backup`, when `installed` succeeds. Stores the plugin's data in the snapshot. | No |
| `restore` | `dot-restore`, for installed plugins that stored data in the chosen snapshot. | No |
| `check` | `dot-doctor`, when `installed` succeeds. A health check: exit 0 if it works, non-zero with an explanation if not. | No |
| `uninstall` | `dot-uninstall --remove-plugins`, when `installed` succeeds. Removes what `init` installed. | No |

Add `.linux` or `.macos` to a hook's name (`init.linux`) to use it only on that system.
It takes precedence over the plain hook.

Two optional extras sit next to the hooks:

- `needs-sudo`: an empty file. The plugin installs system packages, so the runner asks for your
  sudo password in the terminal before its hook starts (a prompt inside a hook would hang
  behind the spinner). Inside the hook, use `sudo -n`, which fails at once instead of waiting.
- `env.sh`: sourced by your login shells, for things like a `PATH` entry. It runs in every shell,
  bash and zsh, so keep it POSIX, fast, silent and guarded on the software existing.

## Creating one

```bash
dot-plugin new mytool       # copies the framework's plugins/_template to ~/.config/dotfiles/plugins/mytool
```

Edit `installed` and `init` (the template documents each hook's environment and exit codes),
then enable it by adding its name to `~/.config/dotfiles/plugins.list`:

```text
mytool
```

To change a shipped plugin, copy its folder from `~/.local/share/gityourshtuff/plugins/` to
`~/.config/dotfiles/plugins/` and edit the copy; don't edit the framework's, which
`dot-update` replaces.

Try it with `dot-plugin run init flutter`, or let `dot-init` run it. A new plugin's `installed`
ends with `exit 1` until you replace it with a real check.

## Environment

Every hook receives the variables below. `backup` also gets `DOT_BACKUP_DEST` and `restore` gets
`DOT_BACKUP_SRC` (see [Backup and restore](#backup-and-restore)).

| Variable | Meaning |
|----------|---------|
| `DOT_PLUGIN` | The plugin's name |
| `DOT_PLUGIN_DIR` | The plugin's folder (also the working directory) |
| `DOT_HOOK` | The hook being run |
| `DOT_OS` | `linux`, `macos` or `other` |
| `DOT_ROOT` | The dotfiles worktree, normally `$HOME` |
| `DOT_COMMON` | Path to `common.sh`; `source` it to get shtuff 2's `info`, `warn`, `install`, ... and `run_monitored` |

Hooks have no time limit, so a long install is fine.

A hook written in bash can load shtuff 2 through `common.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail
source "$DOT_COMMON"

install ripgrep || { error "could not install ripgrep"; exit 1; }
```

Remember shtuff 2's names when you use its functions: `install` and `remove` packages
(`uninstall` is gone), `update` refreshes the package index and `upgrade` upgrades, `copy` and
`move` take `--to DEST`, and `delete` needs `--recursive` for a folder. On macOS, `install` uses
Homebrew. See the [shtuff manual](https://rmayobre.github.io/shtuff/).

## Installing on `dot-init`

`dot-init` lists the enabled plugins that aren't installed yet and asks whether to install them.
Answer no to carry on with the rest of init, and install later with `dot-plugin run init`.
`--yes` skips the question; `--no-plugins` skips plugins entirely. Without a terminal (a script,
CI) it only installs when you pass `--yes`.

## Example plugins

Three ship with the framework, disabled. Enable one by adding its name to `plugins.list`; it then
updates with the framework. Read them before enabling, and copy one into your own plugins folder
to change it.

| Plugin | Does | Notes |
|--------|------|-------|
| `flutter` | Clones the Flutter SDK (with Dart) into `~/.local/share/flutter`; `env.sh` adds it to `PATH`; `check` verifies the launcher and `PATH`; `uninstall` deletes the checkout | `FLUTTER_VERSION` pins a tag (default `stable`); run `flutter doctor` for platform needs |
| `docker` | Linux: Docker Engine via get.docker.com, enables the service and adds you to the `docker` group. macOS: Docker Desktop via Homebrew | Needs sudo; log out and in for the group; `check` asks the daemon; `uninstall` removes the packages but keeps images and volumes |
| `nvidia-drivers` | Linux: the proprietary driver on Ubuntu, Debian or Arch. Skipped on machines without an NVIDIA GPU and on macOS | Needs sudo; reboot afterwards (`dot-doctor` warns until the driver is loaded); can break a display, so try it where you can use a console; no `uninstall` |

## Failures don't stop commands

A plugin that exits non-zero, crashes, hangs or is missing a script is reported, and the command
carries on with the other plugins and its own work. Output is shown only for failures. Pass
`--strict` to `dot-init` or `dot-update` to exit 1 when a plugin failed, or `--no-plugins` to
skip plugins entirely. Retry one with `dot-plugin run init NAME`.

## Backup and restore

Your dotfiles, including each plugin's folder, are already in a `dot-backup` snapshot. A
`backup` hook adds what lives elsewhere or is generated: editor settings outside the whitelist,
the output of `code --list-extensions`, a pinned SDK version.

- `dot-backup` runs `backup` for enabled, installed plugins. The hook writes into
  `$DOT_BACKUP_DEST`, which ends up as `.plugin-data/NAME/` in the snapshot. Plugins that store
  nothing leave no folder, and `MANIFEST.txt` gets a `plugins:` line naming the others.
- **Secrets are never kept.** Afterwards the stored data is scanned (key and credential file
  names, private key blocks, common token formats). On a match the plugin's data is deleted and
  the plugin is reported as failed.
- `dot-restore` restores your files first, then runs `restore` for each plugin that has data in
  that snapshot and is installed now. Read your data from `$DOT_BACKUP_SRC`. On a new machine,
  install plugins with `dot-init` first, then run `dot-restore`; it restores plugin data even
  when your files already match the backup.
- The "pre-restore" safety snapshot includes plugin data too, so a restore can be undone.
- Both commands accept `--no-plugins` and `--strict`, and a failing plugin never stops them.

## Health checks

`installed` says a plugin is there; `check` says it works. `dot-doctor` runs `check` for each
enabled, installed plugin and shows what it printed: the first line as the result and any further
lines indented below. Exit 0 is healthy (print a version, say) and non-zero is unhealthy (print
what is wrong and how to fix it). A plugin problem is a warning and never makes `dot-doctor` itself
fail. A plugin that is enabled but not installed is reported too, with the command to install it.
`dot-doctor --no-plugins` skips all of this. Without a `check` hook a plugin just shows as
installed. Keep `check` read-only and quick: no downloads, no sudo.

## Uninstalling

`dot-uninstall --remove-plugins` runs each installed plugin's `uninstall` hook, last enabled
first, before any files are deleted, so the plugin's folder is still there to run. It removes the
software, so it is opt-in: without the flag, `dot-uninstall` says which plugins' software it is
leaving and carries on. Plugin data is added to the "pre-uninstall" backup first. Afterwards
`installed` must report the plugin gone, or it is reported as failed. A plugin without an
`uninstall` hook is left in place (`nvidia-drivers` has none on purpose: removing a graphics
driver can leave you without a display).

## Per-machine differences

`plugins.list` is committed and shared. To differ on one machine, create
`~/.config/dotfiles/plugins.local` (it is not tracked): `name` adds a plugin there and `-name`
turns off one from the shared list.

## Commands

| Command | Effect |
|---------|--------|
| `dot-plugin list` | Show each plugin, whether it's enabled and whether it's installed |
| `dot-plugin new NAME` | Create a plugin from the template |
| `dot-plugin run HOOK [NAME...]` | Run `init` or `update` now, for the named plugins or all enabled ones |

## Tips

- Keep downloaded software under `~/.local/share/NAME`, which the whitelist ignores. Don't write
  into tracked paths.
- Make `init` rerunnable, and pin versions so every machine ends up the same.
- Plugins run with your permissions, like `.bashrc`, so only add plugins you wrote or reviewed.
