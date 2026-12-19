# GitYourShtuff

A dotfiles framework built with the [shtuff](https://github.com/rmayobre/shtuff) shell
framework. Your dotfiles repo holds only your own files; gityourshtuff comes in as **one git
submodule** at `~/.local/share/gityourshtuff`, pinned to a release tag, and brings shtuff with it.
When gityourshtuff ships a fix, `dot-update` takes it: no merging, no copying.

Dotfiles are managed with a **bare repository** plus a **git worktree rooted at `$HOME`**.
Your home directory *is* the checkout, with no symlinks or copy scripts. A whitelist
`.gitignore` ensures only files you explicitly list are ever tracked.

## What is yours and what is the framework's

| Yours (in your repo, edit freely) | The framework's (`~/.local/share/gityourshtuff`, updated by `dot-update`) |
|---|---|
| `.bashrc`, `.zshrc`, `.profile`, `.bash_profile`, `.zprofile` (short files that load the framework's defaults first) | `bin/`: the `dot-*` commands, on your `PATH` |
| `.config/shell/env.sh`, `aliases.sh`, `functions.sh` | `shell/`: defaults (system bashrc, Homebrew, `PATH`, plugin settings, `use_shtuff`, the update check) |
| `.gitconfig`, `.claude/CLAUDE.md`, `.claude/settings.json` | `lib/`: `common.sh` and the plugin runner |
| `.config/dotfiles/plugins.list` and your own plugins in `.config/dotfiles/plugins/` | `plugins/`: the plugin template and the shipped plugins (`flutter`, `docker`, `nvidia-drivers`) |
| `.gitignore`, outside its `# >>> gityourshtuff >>>` block | the rules inside that block |
| your commands in `~/.local/bin` | `shtuff/`: shtuff 2, pinned by the framework |

Don't edit files in `~/.local/share/gityourshtuff`: an update replaces them. Override instead: your
`.config/shell` files load after the framework's defaults, a plugin of yours with a shipped plugin's
name replaces it, and a command in `~/.local/bin` comes first on `PATH`.

## Install

Start new dotfiles (no repo of your own yet):

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --new
```

This makes a first commit from the framework's `starter/` files with the newest release pinned.
Then create an **empty** repo for your dotfiles (on GitHub, say), and run `dot-init` to point
`origin` at it and set your git identity, then push.

Install your dotfiles on another machine:

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh \
  | DOTFILES_URL=https://github.com/<user>/<repo>.git bash
```

The installer:

1. Clones your repo as a bare repo at `~/.dotfiles.git`.
2. Adds a git worktree rooted at `$HOME` (so your home directory *is* the checkout).
3. Moves any existing files it would overwrite to `~/.dotfiles-backup/<timestamp>/`.
4. Checks out your files and the framework submodule (with shtuff inside it).

Open a new shell afterwards. Day-to-day, `git status`, `git add`, `git commit` and
`git push` work from anywhere inside `$HOME` that isn't another repo.

| Variable | Default | Purpose |
|----------|---------|---------|
| `DOTFILES_URL` | _(required, except with `--new` or `--migrate`)_ | Your repo to clone |
| `DOTFILES_GIT` | `~/.dotfiles.git` | Bare repo location |
| `DOTFILES_REF` | `main` | Branch to check out |
| `DOTFILES_EXCLUDE` | `README.md LICENSE AGENTS.md CLAUDE.md install.sh .claude-plugin skills` | Top-level repo files and folders to keep out of `$HOME`, for repos made from the old template (space-separated; empty to check out everything) |
| `GITYOURSHTUFF_URL` | this repo on GitHub | Where the framework comes from (`--new`, `--migrate`), e.g. your fork of it |
| `GITYOURSHTUFF_VERSION` | the newest release | Release tag to pin (`vX.Y.Z`) |

Prefer to read it first? Download and inspect before running:

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh -o install.sh
less install.sh
bash install.sh --new        # or: DOTFILES_URL=https://github.com/<user>/<repo>.git bash install.sh
```

### Made your dotfiles from the old template?

Before the framework became a dependency, "Use this template" gave you a copy of all of it, so
fixes never reached you. Convert your repo, on a new branch, with:

```bash
curl -fsSL https://raw.githubusercontent.com/rmayobre/gityourshtuff/main/install.sh | bash -s -- --migrate
```

It keeps your own changes and tells you what to check. See [MIGRATION.md](MIGRATION.md).

## First-run setup

`dot-init` replaces the starter's placeholder identity in `~/.gitconfig` and makes sure `origin`
points at your own repo, asking only for what is still unset:

```bash
dot-init                                  # asks for your name, email and repo URL
dot-init --name "Ada" --email ada@example.org --origin git@github.com:ada/dotfiles.git --commit
```

It refuses the framework's own URL as `origin`, never pushes, and can be run again safely
(`--reconfigure` asks about everything again). Then `git push -u origin <branch>` and run `dot-doctor`.

## Plugins

Plugins install and maintain things dotfiles can't hold, such as SDKs and editors. Each one is a
folder with a script per hook (`installed`, `init`, `update`, ...): yours in
`.config/dotfiles/plugins/NAME/`, and the shipped ones in the framework's `plugins/`. One of yours
with a shipped plugin's name replaces it. Start from the framework's `plugins/_template/`, which
documents every hook:

```bash
dot-plugin new mytool      # copy the template to .config/dotfiles/plugins/mytool
# write installed and init, then add "mytool" to .config/dotfiles/plugins.list
dot-plugin run init        # or let dot-init do it
dot-plugin list            # every plugin, yours and shipped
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
- Shipped plugins are listed (disabled) in the starter's `plugins.list`: `flutter`, `docker` and
  `nvidia-drivers`. Enable one by adding its name; it updates with the framework.
- `plugins.list` is shared by all your machines. A git-ignored `plugins.local` next to it adds
  (`name`) or removes (`-name`) plugins on one machine.

## Claude Code

This repo doubles as a [Claude Code plugin marketplace](https://code.claude.com/docs/en/plugin-marketplaces)
named `dotfiles`: `.claude-plugin/marketplace.json` lists plugins, and `skills/` holds their skills.

| Plugin | Skills |
|--------|--------|
| `dotfiles` | `track-file` (whitelist a file or app config), `new-command` (add a `dot-*` command), `check-portability` (Linux and macOS, bash 3.2), `audit-secrets` (check before a commit or push) |
| `machines` | `set-up-machine` (install on a new machine), `sync-machines` (pull, resolve, per-host differences), `fix-doctor` (fix what `dot-doctor` reports) |
| `dot-plugins` | `new-plugin`, `maintain-plugin` (create, review and debug plugins in `.config/dotfiles/plugins/`) |
| `shtuff` | `write-script` (scripts with shtuff 2), `upgrade-shtuff` (move the framework to a new shtuff release) |
| `marketplace` | `add-skill` (add or change a skill in this marketplace, or a personal one) |
| `release` | `cut-release` (tag a framework release, publish notes, record the docs version) |

Your dotfiles already register the marketplace in `~/.claude/settings.json` (from the starter), so in
Claude Code you only install the plugins you want:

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

For skills of your own, use Claude Code's personal skills folder, `~/.claude/skills/NAME/SKILL.md`, and
track it with `dot-add ~/.claude/skills/NAME`.

## macOS

The layout works on macOS as well as Linux:

- The installer checks for a working git 2.30+. If it reports git is unusable, run
  `xcode-select --install` and try again.
- Terminal.app starts login shells. `.bash_profile` and `.zprofile` hand off to `.profile` and the
  framework's `shell/env.sh`, so your `PATH` and Homebrew (Apple Silicon or Intel) load in both bash
  and zsh.
- Scripts target the bash 3.2 and BSD tools that ship with macOS. You don't need a newer bash from
  Homebrew: on bash 3.2, shtuff 2 uses its POSIX flavor (it notes this in its log file). `use_shtuff`
  works in zsh, macOS's default shell.

## Shell config

Your `.bashrc` and `.zshrc` start by loading the framework's `shell/rc.sh`, which sources, in order:
the system's `/etc/bashrc` (bash only; Fedora, RHEL and macOS need it), the environment (Homebrew,
`PATH` for `~/.local/bin` and the `dot-*` commands, each plugin's `env.sh`, then your
`.config/shell/env.sh`), `use_shtuff`, your `.config/shell/aliases.sh` and `functions.sh`, and the
update check. `.profile` and `.zprofile` load just the environment. Your files come last, so they
win. Keep the shared ones POSIX-compatible; put shell-specific code in the rc files, after the line
that loads the framework.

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

Your rules go after the `# <<< gityourshtuff <<<` line: the block above it belongs to the framework,
and `dot-update` rewrites it to match each release. It refuses paths that look like secrets (keys, credentials, `.env` files, private-key blocks)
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

`dot-doctor` checks your git version, the worktree and bare repo, your `origin`, the whitelist and its
gityourshtuff block, the framework (on a release tag) and its shtuff, `PATH`, your shell files, placeholder values in `.gitconfig`, files waiting to be tracked, uncommitted changes
and secrets in tracked files. It prints `[INFO]`, `[WARN]` or `[ERROR]` for each check and exits 1
if anything is broken.

## Updating

```bash
dot-update                     # back up, pull your repo, take the framework's newest patch release
dot-update --upgrade           # move the framework to its newest minor or major release
dot-update --upgrade v1.4.0    # ...or to a given release
dot-update --no-commit         # stage the framework bump instead of committing it
dot-update --no-backup         # skip the automatic "before-update" backup
```

The framework is pinned to release tags (`vX.Y.Z`) only, never a branch. `dot-update` moves it to the
newest patch release of the version you're on (for v1.2.0, the newest v1.2.x): patch releases only fix
things. It refreshes the gityourshtuff block of your `.gitignore` to match, and commits both as
`Update gityourshtuff to vX.Y.Z`; push that, and your other machines pick it up with their own
`dot-update`. A newer minor or major release is reported, not taken: read its notes in
[MIGRATION.md](MIGRATION.md), then run `dot-update --upgrade`. shtuff comes with the framework, at the
release it pins. The command refuses to run with uncommitted changes to tracked files.

You don't have to remember to check. When a terminal opens, at most once a day, it asks the framework's
remote for new releases in the background (startup doesn't wait, and nothing changes). If there is one,
the next terminal prints a single line saying so, and other terminals stay quiet for the rest of the day.
Turn it off with `export GITYOURSHTUFF_UPDATE_CHECK=off` in `~/.config/shell/env.sh`.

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

Because your repo is bare, you can check out other branches elsewhere:

```bash
git --git-dir="$HOME/.dotfiles.git" worktree add ~/dotfiles-other some-branch
```

## Working on the framework

Clone this repo normally (not into `$HOME`). `starter/` holds the files a new dotfiles repo starts
from, and its `.gitignore` holds the managed block. Releases are `vX.Y.Z` tags on `main`
([MIGRATION.md](MIGRATION.md) lists what each one breaks). Docs live on the orphan `docs` branch
(separate history) so GitHub Actions can build them; they are not part of `main`.

## License

See [LICENSE](LICENSE).
