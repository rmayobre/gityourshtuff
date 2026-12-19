---
name: track-file
description: Start tracking a file or an app's config folder in the user's GitYourShtuff dotfiles (the git worktree at $HOME with a whitelist .gitignore). Use when the user wants to add, track, sync or back up a dotfile or a ~/.config/APP folder, or asks why a file in their home folder isn't tracked.
---

# Track a file in the dotfiles

The dotfiles are a bare repo (normally `~/.dotfiles.git`) with a git worktree whose path is
`$HOME`, so plain `git -C ~ ...` works. `~/.gitignore` starts with `*`: every path is
ignored until a `!` rule allows it, and a nested path needs every parent folder
re-included. `dot-add` writes those rules for you, so prefer it to editing `.gitignore`.

## Steps

1. **Pick the right path.** Track the file or the app's own folder (`~/.config/nvim`), not
   a whole tree like `~/.config` or `~/.local`. Skip caches, state and history:
   `~/.cache`, `~/.local/state`, `*.log`, shell history, `node_modules`. If a folder mixes
   config with state, track the config files one by one.
2. **Check it for secrets before anything else.** Look at the file names and scan the
   contents:
   ```sh
   grep -rIlE -e '-----BEGIN ([A-Z]+ )?PRIVATE KEY-----|ghp_|github_pat_|AKIA[0-9A-Z]{16}|xox[baprs]-|sk-ant-' PATH
   ```
   Keys, tokens, `.env` files, `~/.ssh`, `~/.aws`, `~/.netrc`, `.npmrc` with auth, and
   machine-specific values (absolute paths to one machine, hostnames) don't belong in the
   repo. Tell the user what you found and suggest moving the secret out (an env var set in
   a git-ignored file, a password manager) instead of tracking it. Never pass `--force`
   to `dot-add` on the user's behalf.
3. **Preview the rules:** `dot-add --dry-run PATH...`
4. **Add them:** `dot-add PATH...`. It edits `~/.gitignore`, verifies the path is now
   allowed and stages both. Nothing is committed.
5. **Check the result:**
   ```sh
   git -C ~ status --short
   git -C ~ check-ignore -v PATH    # no output: allowed
   ```
   `status.showUntrackedFiles` is `no` in this repo, so a new file only shows up in
   `git status` once it is staged.
6. **Commit when the user agrees**, with a message such as `Track nvim config`. Don't push
   unless asked. On other machines the file arrives with `dot-update`.

## Hand-written rules

If `dot-add` isn't available, the rules for `~/.config/nvim` look like this, and every
level must be re-included:

```gitignore
!/.config/
/.config/*
!/.config/nvim/
!/.config/nvim/**
```

Under `~/.local`, only `bin/` and `share/gityourshtuff` (the framework submodule) are
allowed, so leave other tools' data there ignored. Never remove the leading `*`.

The rules between `# >>> gityourshtuff >>>` and `# <<< gityourshtuff <<<` belong to the
framework: `dot-update` rewrites them on every release. Put the user's own rules after the
closing marker (`dot-add` does).

## Things to mention

- On the user's other machines the file arrives with `dot-update`. Git treats ignored
  files as replaceable, so a local copy of that file there is overwritten without a
  question. Suggest running `dot-backup` there first if those copies matter.
- Software that must be *installed* (an SDK, a CLI) is a dot-plugin, not a dotfile. Use
  the `dot-plugins:new-plugin` skill for that.
- Run `dot-doctor` afterwards: it warns about allowed-but-untracked files and secrets in
  tracked files.
