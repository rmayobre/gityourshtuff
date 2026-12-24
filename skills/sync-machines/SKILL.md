---
name: sync-machines
description: Keep the user's GitYourShtuff dotfiles in step across their machines - push changes from one, pull them on another with dot-update, resolve diverged branches and conflicts, and handle differences between Linux and macOS or between hosts. Use when dot-update refuses or fails, when two machines have different changes, or when one machine needs a different setting.
---

# Sync dotfiles between machines

Every machine has the same layout: the bare repo `~/.dotfiles.git` and a worktree at `$HOME`
on the same branch (normally `main`). Changes move through the user's `origin`.

## The normal loop

On the machine with the change:

```sh
git -C ~ status --short          # what changed
git -C ~ add FILE...; git -C ~ commit -m "..."
git -C ~ push origin main
```

On every other machine:

```sh
dot-update                       # pull (fast-forward only), sync submodules, take the
                                 # framework's patch releases, update plugins
```

Before pushing, run the `dotfiles:audit-secrets` skill's check on what is about to go out.

## When dot-update refuses

- **`uncommitted changes in ~`:** commit them (if they belong on every machine) or stash
  them (`git -C ~ stash`, then `git -C ~ stash pop` after the update). Show the diff to the
  user first; a program may have rewritten a config file it owns.
- **`detached HEAD`:** `git -C ~ switch main`.
- **The pull isn't a fast-forward** (both machines committed): look at both sides,
  ```sh
  git -C ~ fetch origin main
  git -C ~ log --oneline --graph HEAD FETCH_HEAD -10
  ```
  then, with the user's agreement, `git -C ~ pull --rebase origin main` (local commits on
  top) or `git -C ~ merge FETCH_HEAD`. On a conflict, edit the file in `~` (it is the
  real config), `git -C ~ add` it and continue. Never `reset --hard` or force-push without
  asking: other machines may already have those commits.

## Ignored files get overwritten

Git treats ignored files as replaceable. When a pull starts tracking a file that this
machine has as an untracked, ignored copy, the copy is replaced without a prompt. If the
local copies matter, run `dot-backup` before `dot-update`, and compare afterwards with
`dot-restore --dry-run`.

## When machines need to differ

Keep one branch and make the difference explicit. Prefer, in this order:

1. **Detect it at run time** in the shared file:
   ```sh
   case "$(uname -s)" in
       Darwin) export BROWSER=open ;;
       Linux)  export BROWSER=xdg-open ;;
   esac
   ```
   Use `$(uname -n)` (the host name) only for real per-host settings.
2. **A local, untracked file** the shared file includes when it exists. It stays ignored by
   the whitelist, so each machine keeps its own:
   - shell: `[ -r ~/.config/shell/local.sh ] && . ~/.config/shell/local.sh` at the end of
     `env.sh` or the rc file;
   - git: `[include] path = ~/.gitconfig.local` in `~/.gitconfig`;
   - plugins: `~/.config/dotfiles/plugins.local` (`name` adds, `-name` removes).
3. **Per-OS plugin hooks** (`init.macos`, `init.linux`) for software.

Avoid per-machine branches: they drift and need constant merging.

## The framework

gityourshtuff is the submodule at `~/.local/share/gityourshtuff`, pinned to a release tag
(`vX.Y.Z`); it brings shtuff with it as its own submodule. `dot-update` syncs it to the
commit the repo pins, then moves it to the newest patch release of the same `X.Y` and
commits `Update gityourshtuff to vX.Y.Z` (with `--no-commit`, only stages it). Push that from
the machine that made it; the others pick it up with their next `dot-update`. If two machines
both bumped, the pull conflicts on `.local/share/gityourshtuff`: keep the newer tag
(`git -C ~/.local/share/gityourshtuff checkout vX.Y.Z && git -C ~ add .local/share/gityourshtuff`).

A newer minor or major release is only reported. Move to it with `dot-update --upgrade`
(or `--upgrade vX.Y.Z`) after reading its notes in `~/.local/share/gityourshtuff/MIGRATION.md`.
The framework never moves to a branch or a bare commit.

New terminals check for a release at most once a day, in the background, and print one line
when there is one, at most once a day. `GITYOURSHTUFF_UPDATE_CHECK=off` in
`~/.config/shell/env.sh` turns that off. If a machine shows the submodule as changed after an
update, `git -C ~ submodule update --init --recursive` puts it back.

After a repo made from the old template is migrated (`install.sh --migrate` on one machine),
each other machine needs `dot-update` twice: the old command pulls the change in, then the
new one removes what the template left there (the old `~/.local/share/shtuff` folder, its git
data, untouched template files, the sparse checkout that hid them).
