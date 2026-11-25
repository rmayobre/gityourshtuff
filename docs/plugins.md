# Plugins

Plugins install and maintain things a dotfiles repo can't hold itself: SDKs, editors, CLI tools.
`dot-init` installs the ones that aren't installed yet, and `dot-update` keeps the installed ones
up to date.

## How a plugin looks

A plugin is a folder in `~/.config/dotfiles/plugins/NAME/` with one executable per hook. Each
hook runs as its own process, in the plugin's folder, with standard input closed.

| Hook | When it runs | Required |
|------|--------------|----------|
| `installed` | Gate for every other hook. Exit 0 if installed, non-zero if not. Silent and fast. | Yes |
| `init` | `dot-init`, when `installed` fails. Afterwards `installed` must succeed. | Yes |
| `update` | `dot-update`, when `installed` succeeds. | No |
| `backup`, `restore`, `check`, `uninstall` | Reserved for later; documented in the template but not run yet. | No |

Add `.linux` or `.macos` to a hook's name (`init.linux`) to use it only on that system.
It takes precedence over the plain hook.

## Creating one

```bash
dot-plugin new flutter      # copies plugins/_template to plugins/flutter
```

Edit `installed` and `init` (the template documents each hook's environment and exit codes),
then enable it by adding its name to `~/.config/dotfiles/plugins.list`:

```text
flutter
```

Try it with `dot-plugin run init flutter`, or let `dot-init` run it. A new plugin's `installed`
ends with `exit 1` until you replace it with a real check.

## Environment

Every hook receives:

| Variable | Meaning |
|----------|---------|
| `DOT_PLUGIN` | The plugin's name |
| `DOT_PLUGIN_DIR` | The plugin's folder (also the working directory) |
| `DOT_HOOK` | The hook being run |
| `DOT_OS` | `linux`, `macos` or `other` |
| `DOT_ROOT` | The dotfiles worktree, normally `$HOME` |
| `DOT_COMMON` | Path to `common.sh`; `source` it to get shtuff's `info`, `warn`, `install`, ... |

Hooks are stopped after `DOT_PLUGIN_TIMEOUT` seconds (default 600; `0` disables; needs `timeout`
or `gtimeout`).

## Failures don't stop commands

A plugin that exits non-zero, crashes, hangs or is missing a script is reported, and the command
carries on with the other plugins and its own work. Output is shown only for failures. Pass
`--strict` to `dot-init` or `dot-update` to exit 1 when a plugin failed, or `--no-plugins` to
skip plugins entirely. Retry one with `dot-plugin run init NAME`.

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
