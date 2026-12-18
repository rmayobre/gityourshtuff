# GitYourShtuff

A template for your dotfiles, built with the [shtuff](https://github.com/rmayobre/shtuff)
shell framework (included as a git submodule in `.local/share/shtuff/`).

Dotfiles are managed with a **bare repository** plus a **git worktree rooted at `$HOME`**.
Your home directory *is* the checkout, with no symlinks or copy scripts. A whitelist
`.gitignore` ensures only files you explicitly list are ever tracked.

## Use as your own

1. Click **Use this template** (or fork) on GitHub to create your own dotfiles repo.
2. Run the installer below on your first machine, using your repo's URL.
3. Run `dot-init` to set your git identity and point `origin` at your repo, then commit and push.
   Other machines only need the installer.

## Install

Run this on any machine, replacing `<user>` and `<repo>` with your GitHub user and
dotfiles repo:

```bash
curl -fsSL https://raw.githubusercontent.com/<user>/<repo>/main/install.sh \
  | DOTFILES_URL=https://github.com/<user>/<repo>.git bash
```

The installer:

1. Clones your repo as a bare repo at `~/.dotfiles.git`.
2. Adds a git worktree rooted at `$HOME` (so your home directory *is* the checkout).
3. Moves any existing files it would overwrite to `~/.dotfiles-backup/<timestamp>/`.
4. Checks out your files and initializes the shtuff submodule. A sparse checkout keeps the repo-only
   files (`README.md`, `LICENSE`, `AGENTS.md`, `CLAUDE.md`, `install.sh`, and the Claude Code
   marketplace in `.claude-plugin/` and `skills/`) out of your home directory.
   They stay in the repo; see `git sparse-checkout list`. A file of your own at one of those paths,
   such as a `~/CLAUDE.md` you write later, stays yours: git doesn't treat it as an edit of the
   repo's copy, and `dot-uninstall` leaves it alone.

Open a new shell afterwards. Day-to-day, `git status`, `git add`, `git commit` and
`git push` work from anywhere inside `$HOME` that isn't another repo.

| Variable | Default | Purpose |
|----------|---------|---------|
| `DOTFILES_URL` | _(required)_ | Repo to clone |
| `DOTFILES_GIT` | `~/.dotfiles.git` | Bare repo location |
| `DOTFILES_REF` | `main` | Branch to check out |
| `DOTFILES_EXCLUDE` | `README.md LICENSE AGENTS.md CLAUDE.md install.sh .claude-plugin skills` | Top-level repo files and folders to keep out of `$HOME` (space-separated; empty to check out everything) |

Prefer to read it first? Download and inspect before running:

```bash
curl -fsSL https://raw.githubusercontent.com/<user>/<repo>/main/install.sh -o install.sh
less install.sh
DOTFILES_URL=https://github.com/<user>/<repo>.git bash install.sh
```

## First-run setup

`dot-init` replaces the template's placeholder identity in `~/.gitconfig` and makes sure `origin`
points at your own repo, asking only for what is still unset:

```bash
dot-init                                  # asks for your name, email and repo URL
dot-init --name "Ada" --email ada@example.org --origin git@github.com:ada/dotfiles.git --commit
```

It refuses the template's own URL as `origin`, never pushes, and can be run again safely
(`--reconfigure` asks about everything again). Then `git push -u origin <branch>` and run `dot-doctor`.

## Plugins

Plugins install and maintain things dotfiles can't hold, such as SDKs and editors. Each one is a
folder in `.config/dotfiles/plugins/NAME/` with a script per hook (`installed`, `init`,
`update`, ...). Start from `plugins/_template/`, which documents every hook:

```bash
dot-plugin new flutter     # copy the template, then write installed and init
# add "flutter" to .config/dotfiles/plugins.list
dot-plugin run init        # or let dot-init do it
```

- `dot-init` lists the enabled plugins that aren't installed yet and asks before installing them
  (`--yes` skips the question, `--no-plugins` skips plugins; without a terminal it installs only
  with `--yes`). `dot-update` runs `update` for the installed ones. Both accept `--strict`.
- Hooks run as separate processes. A failing plugin is reported and never stops the command
  (`--strict` turns it into exit status 1). There is no time limit.
- A plugin that needs root has an empty `needs-sudo` file; the password is asked for before its
  hook starts. A plugin may ship an `env.sh` (a `PATH` entry, say) that login shells source.
- `dot-backup` also asks installed plugins that have a `backup` hook for their data (stored under
  `.plugin-data/NAME/` in the snapshot, and scanned for secrets); `dot-restore` hands it back to
  each installed plugin's `restore` hook. Both accept `--no-plugins` and `--strict`.
- `dot-doctor` runs each installed plugin's `check` hook and shows its report (a plugin problem is
  a warning, not a failure; `--no-plugins` skips it). `dot-uninstall --remove-plugins` runs
  their `uninstall` hooks to remove the software they installed; without that flag the software
  is left alone.
- Examples ship disabled in `plugins.list`: `flutter`, `docker` and `nvidia-drivers`.
- `plugins.list` is shared by all your machines. A git-ignored `plugins.local` next to it adds
  (`name`) or removes (`-name`) plugins on one machine.

## Claude Code

The repo doubles as a [Claude Code plugin marketplace](https://code.claude.com/docs/en/plugin-marketplaces)
named `dotfiles`: `.claude-plugin/marketplace.json` lists plugins, and `skills/` holds their skills.

| Plugin | Skills |
|--------|--------|
| `dotfiles` | `track-file` (whitelist a file or app config), `new-command` (add a `dot-*` command), `check-portability` (Linux and macOS, bash 3.2), `audit-secrets` (check before a commit or push) |
| `machines` | `set-up-machine` (install on a new machine), `sync-machines` (pull, resolve, per-host differences), `fix-doctor` (fix what `dot-doctor` reports) |
| `dot-plugins` | `new-plugin`, `maintain-plugin` (create, review and debug plugins in `.config/dotfiles/plugins/`) |
| `shtuff` | `write-script` (scripts with shtuff 2), `upgrade-shtuff` (move to a new minor or major release) |
| `marketplace` | `add-skill` (add or change a skill in this marketplace) |
| `release` | `cut-release` (tag a release, publish notes, record the docs version) |

Your dotfiles already register the marketplace in `~/.claude/settings.json` (`dot-init` points it at
your own repo), so in Claude Code you only install the plugins you want:

```text
/plugin install dotfiles@dotfiles
/plugin install dot-plugins@dotfiles
/plugin install shtuff@dotfiles
/plugin install machines@dotfiles
/plugin install marketplace@dotfiles
/plugin install release@dotfiles
```

Without these dotfiles, add the marketplace first: `/plugin marketplace add rmayobre/gityourshtuff`.

`~/.claude/CLAUDE.md` (instructions for every project) and `~/.claude/settings.json` are tracked like
any dotfile, so every machine gets them; the rest of `~/.claude` (credentials, history, the plugin
cache) stays ignored. Claude Code writes to `settings.json` itself when you install a plugin or add a
marketplace, so commit those changes to carry them to your other machines. Keep tokens and API keys out
of it; `dot-doctor` flags common token formats in tracked files.

Installed before the marketplace existed? `dot-doctor` prints the `git sparse-checkout add` command that
keeps `skills/` and `.claude-plugin/` out of your home.

## macOS

The layout works on macOS as well as Linux:

- The installer checks for a working git 2.30+. If it reports git is unusable, run
  `xcode-select --install` and try again.
- Terminal.app starts login shells. `.bash_profile` and `.zprofile` hand off to `.profile` and
  `env.sh`, so your `PATH` and Homebrew (Apple Silicon or Intel) load in both bash and zsh.
- Scripts target the bash 3.2 and BSD tools that ship with macOS. You don't need a newer bash from
  Homebrew: on bash 3.2, shtuff 2 uses its POSIX flavor (it notes this in its log file). `use_shtuff`
  works in zsh, macOS's default shell.

## Shell config

Aliases, functions and variables live in `.config/shell/` (`aliases.sh`, `functions.sh`, `env.sh`)
and are sourced by both `.bashrc` and `.zshrc`, so they're shared between bash and zsh.
Keep them POSIX-compatible; put shell-specific code in the rc files.

shtuff isn't loaded in your interactive shells: it adds startup time and defines functions like
`install` and `update` that would shadow system commands. The `dot-*` commands load it themselves.
Run `use_shtuff` in a bash or zsh session to load it on demand.

## Adding files

`.gitignore` is a whitelist: everything is ignored unless allowed. `dot-add` writes the rules for
you (including every parent directory of a nested path) and stages the result:

```bash
dot-add ~/.vimrc ~/.config/nvim   # allow and stage a file and a directory
dot-add --dry-run ~/.tmux.conf    # show the .gitignore rules without changing anything
git commit -m "Track vim and nvim config"
```

It refuses paths that look like secrets (keys, credentials, `.env` files, private-key blocks)
unless you pass `--force`. If you'd rather edit by hand, the rules look like this:

```gitignore
!/.vimrc
!/.config/
/.config/*
!/.config/nvim/
!/.config/nvim/**
```

Check a path with `git check-ignore -v <path>`.

## Health check

`dot-doctor` checks your git version, the worktree and bare repo, your `origin`, the whitelist,
shtuff, `PATH`, placeholder values in `.gitconfig`, files waiting to be tracked, uncommitted changes
and secrets in tracked files. It prints `[INFO]`, `[WARN]` or `[ERROR]` for each check and exits 1
if anything is broken.

## Updating

Pull your latest changes and sync the submodules with the update command (`~/.local/bin` is on your
`PATH` once `env.sh` has loaded, so open a new shell after installing):

```bash
dot-update                     # back up first, then pull and sync submodules to the pinned commits
dot-update --latest            # also move submodules to their newest patch release (bug fixes only)
dot-update --latest --commit   # ...and commit the bump
dot-update --no-backup         # skip the automatic "before-update" backup
```

Commands live in `~/.local/bin` (prefixed `dot-`) and shared helpers in
`~/.local/share/dotfiles/`. The shtuff submodule is pinned to a release tag (not `main`). `--latest` fetches tags, checks
out the newest patch release of the version it is on (for shtuff v2.0.0, the newest v2.0.x; betas are
ignored) and stages the change. Patch releases only fix bugs. A new minor or major version is reported, not
taken: move to it by hand after reading its release notes. The script refuses
to run with uncommitted changes to tracked files.

## Backup and restore

```bash
dot-backup                        # snapshot your current dotfiles to ~/.dotfiles-backup/<timestamp>/
dot-backup --name before-upgrade  # ...with a label in the folder name
dot-restore --list                # list backups, newest first
dot-restore --dry-run             # show what restoring the newest backup would change
dot-restore [BACKUP] [--yes]      # restore a backup (default: the newest); asks first
```

`dot-backup` copies your tracked files plus any new files the whitelist allows, as they are on disk
(uncommitted edits included), and writes a `MANIFEST.txt` with the date, host, branch and commit.
Submodules are recorded by commit, not copied. `dot-restore` saves your current state to a
`-pre-restore` backup before overwriting anything, so a restore can be undone. It also restores the
files the installer backed up. Move the backup location with `DOTFILES_BACKUP_DIR`.

## Uninstall

```bash
dot-uninstall                          # remove the git plumbing; your files stay as plain files
dot-uninstall --remove-files           # also delete the files the repo checked out
dot-uninstall --restore <backup>       # remove them, then put back a backup (e.g. the installer's)
dot-uninstall --keep-repo              # keep ~/.dotfiles.git so your history survives
```

The installer won't reuse a kept `~/.dotfiles.git`: move it aside before installing again.

It saves a `-pre-uninstall` backup first, warns about uncommitted or unpushed work, and asks before
doing anything. It never touches files the repo doesn't track, and refuses to run unless `~` is a
`dot` install (a link to a bare repo).

## Extra worktrees

Because the repo is bare, you can check out other branches elsewhere, e.g. to edit the docs:

```bash
git --git-dir="$HOME/.dotfiles.git" worktree add ~/dotfiles-docs docs
```

## Documentation

Docs live on the orphan `docs` branch (separate history) so GitHub Actions can build them.
They are not part of `main`.

## License

See [LICENSE](LICENSE).
