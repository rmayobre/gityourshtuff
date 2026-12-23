# AGENTS.md — GitYourShtuff

Guidance for AI agents working in this repository.

## What this repo is

A **dotfiles framework**, built on the [shtuff](https://github.com/rmayobre/shtuff) shell
framework, version 2. A user's own dotfiles repo pins this repo as **one git submodule** at
`.local/share/gityourshtuff`, on a release tag (`vX.Y.Z`), and this repo pins shtuff as its
own submodule, so shtuff comes along. The user's repo is installed as a **bare repo + a git
worktree whose path is `$HOME`**, so their tracked files sit where they live in `$HOME`
(`.bashrc`, `.config/...`) and this repo sits at `~/.local/share/gityourshtuff`.

It used to be a GitHub template copied whole into each user's repo, which kept fixes from
reaching them. `install.sh --migrate` and `bin/dot-migrate` convert such copies; see
`MIGRATION.md`.

Keep it minimal: as little scripting as possible, and a small, stable contract with the
user's repo (see "The contract").

## Layout

| Path | Purpose |
|------|---------|
| `shtuff/` | shtuff framework submodule, pinned to a release tag (not `main`). Do not edit; bump by checking out a newer tag (`skills/upgrade-shtuff`). Users never move it. |
| `bin/` | The `dot-*` commands, put on `PATH` by `shell/env.sh` (after `~/.local/bin`, so a user's command wins). Prefixed `dot-` so they don't clash with shtuff functions. `dot-update` takes a `before-update` backup (via `dot-backup`; `--no-backup` skips it), pulls the user's repo, syncs submodules, moves the framework to the newest patch release of its `X.Y` (`--upgrade [vX.Y.Z]` for minor/major; never a branch or commit), refreshes the `.gitignore` block and commits `Update gityourshtuff to vX.Y.Z` (`--no-commit` stages). It runs from `main()` because it checks out the framework it is part of. `dot-backup` / `dot-restore` snapshot and restore dotfiles (`~/.dotfiles-backup`, also where the installer puts replaced files); `dot-add` writes whitelist rules after the managed block; `dot-init` sets the git identity and `origin`; `dot-doctor` health-checks the setup (framework on a release tag, block in sync, shell files load the framework); `dot-uninstall` reverses the installer; `dot-migrate` converts an old template copy (run by `install.sh --migrate`). |
| `lib/` | `common.sh`: sets `GITYOURSHTUFF_HOME`, loads shtuff from `shtuff/`, and holds only repo-specific helpers: `repo_root` (the superproject of this repo, or `DOTFILES_ROOT`), `has_tracked_changes`, `latest_stable_tag`, `is_release_tag`, `framework_version`, `is_template_repo`, the `.gitignore` block helpers (`gitignore_block`, `sync_gitignore_block`), the repo-only path helpers (`repo_only_entries`, `is_repo_only`, `exposed_repo_only_paths`, `hide_repo_only_files`, for old template copies), `template_blobs` and `clean_template_leftovers` (removes what a migrated template copy leaves behind: the old `~/.local/share/shtuff` folder and its `modules/.shtuff` git data, untouched untracked copies of the template's repo-only files, and the sparse checkout once nothing repo-only is tracked; run by `dot-migrate` and `dot-update`), the backup helpers (`backup_root`, `list_dotfiles`, `snapshot_dotfiles`, `restore_snapshot`), the secret checks (`is_sensitive`, `SECRET_PATTERN`) and `run_monitored` (shtuff's `task`). Source it from every command. `plugins.sh` (sourced by `common.sh`) is the plugin runner. `check-update.sh` is the background half of the update check (POSIX sh). Don't add logging or other generic utilities; shtuff already provides them. |
| `shell/` | POSIX defaults the user's startup files source: `env.sh` (Homebrew, `PATH`, plugin `env.sh` files, then the user's `~/.config/shell/env.sh`), `rc.sh` (bash and zsh: `/etc/bashrc` for bash, `env.sh`, `functions.sh`, the user's aliases and functions, `update-check.sh`), `functions.sh` (`use_shtuff`) and `update-check.sh` (at most one background check a day when a terminal opens, at most one notice a day; state in `~/.cache/gityourshtuff`; `GITYOURSHTUFF_UPDATE_CHECK=off`). They run in every shell: fast, silent, no shtuff. They do **not** load shtuff (it adds startup time and defines about 30 functions, such as `install`, `update` and `delete`, that shadow system commands). |
| `plugins/` | `_template/` documents each hook's environment (`DOT_*`) and exit-code contract; shipped plugins (`flutter`, `docker`, `nvidia-drivers`), disabled until a user lists them. Users' own plugins are in `~/.config/dotfiles/plugins/NAME/`; the runner looks there first, so one of theirs replaces a shipped one by name. One executable per hook: `installed` and `init` (required), `update`, `backup`, `restore`, `check`, `uninstall`. `plugins.list` (in the user's repo) enables them; `plugins.local` (per-machine, git-ignored) adds or removes names. `dot-plugin` lists, creates (`new`, into the user's folder) and runs plugins; `dot-init` runs `init` (after a confirmation), `dot-update` runs `update`, `dot-backup` runs `backup` (data lands in the snapshot's `.plugin-data/NAME/`, which the file restore skips and which is secret-scanned), `dot-restore` runs `restore`, `dot-doctor` shows each installed plugin's `check` output and `dot-uninstall --remove-plugins` (opt-in) runs `uninstall`, each in its own process, with no timeout, so a failing plugin is reported without stopping the command. An empty `needs-sudo` file makes the runner ask for the sudo password up front (hooks then use `sudo -n`); an optional `env.sh` is sourced by `shell/env.sh`, so keep it POSIX, fast and guarded. |
| `starter/` | The files a new dotfiles repo starts from (`install.sh --new` copies them): short rc files that source `shell/rc.sh` / `shell/env.sh`, `.config/shell/*.sh`, `.config/dotfiles/plugins.list`, `.gitconfig` (placeholders `Your Name`, `you@example.com`: `dot-init` replaces them and `dot-doctor` warns while they remain, so keep those exact strings), `.claude/CLAUDE.md` and `.claude/settings.json` (registers this repo's marketplace, `extraKnownMarketplaces.dotfiles`, GitHub source `rmayobre/gityourshtuff`), and `.gitignore`, whose `# >>> gityourshtuff >>>` ... `# <<< gityourshtuff <<<` block is the one `dot-update` writes into users' repos. |
| `install.sh` | Remote-runnable installer, self-contained (runs before shtuff exists). Default: clone the user's repo bare, worktree at `$HOME`, back up conflicts, check out with submodules. `--new`: build a first commit from `starter/` with the framework pinned to the newest release (or `GITYOURSHTUFF_VERSION`). `--migrate`: on a new branch, add the framework to an old template copy and run `dot-migrate`. A sparse checkout (`DOTFILES_EXCLUDE`) keeps an old copy's repo-only root files (`README.md`, `LICENSE`, `AGENTS.md`, `CLAUDE.md`, `install.sh`, `.claude-plugin`, `skills`) out of `$HOME`; it writes the patterns file itself (`sparse-checkout set --no-cone` needs git 2.35, the installer supports 2.30) and sets `sparse.expectFilesOutsideOfPatterns`. |
| `tests/` | `lint.sh` (ShellCheck) and `sandbox.sh` (the end-to-end run-through); see "Testing". CI runs both. |
| `MIGRATION.md` | What each release changes for users, newest first, under `## Unreleased` until tagged. Any change that needs a step in users' repos adds an entry and makes the release a minor or major one. |
| `README.md` | Install instructions and the user-facing overview. |
| `.claude-plugin/marketplace.json`, `skills/` | The repo is a Claude Code plugin marketplace named `dotfiles`. `skills/NAME/SKILL.md` holds one skill per folder; each marketplace entry (`dotfiles`, `machines`, `dot-plugins`, `shtuff`, `marketplace`, `release`) has `"source": "./"`, `"strict": false` and lists its skill folders, and carries no `version` (every commit updates). Skills refer to files by path (`~/.local/share/gityourshtuff/plugins/_template/`, `~/.local/share/gityourshtuff/shtuff/lib/`) rather than copying them; when a command, hook contract or convention changes, update the skill that describes it. Check with `claude plugin validate .`. |

## The contract

Users' repos depend on these, so changing one is a breaking change (a major release, with
steps in `MIGRATION.md`):

- the submodule path `.local/share/gityourshtuff` and the entry points `shell/rc.sh` and
  `shell/env.sh`;
- the order `rc.sh` and `env.sh` load things in, and that the user's files load last;
- the `.gitignore` block markers, and what the block allows (allowing more is fine);
- user paths: `~/.config/shell/*.sh`, `~/.config/dotfiles/plugins.list`, `plugins.local`
  and `plugins/`, `~/.local/bin`;
- command names and flags, plugin hook names, exit codes and `DOT_*` variables, and
  `lib/common.sh` with its documented helpers (users' own commands source it).

Releases are `vX.Y.Z` tags on `main` (`skills/cut-release`). Users take patch releases
unattended, so a patch must only fix things.

## Testing

Run both before committing, and show the results:

- `sh tests/lint.sh`: ShellCheck at severity warning on every shell file, in the dialect it
  runs in (bash for commands, libraries, the installer and plugin hooks; POSIX sh for what
  shells source and for the tests). Disable a rule only inline, with the reason. Also
  `zsh -n starter/.zshrc starter/.zprofile` and `claude plugin validate .`.
- `sh tests/sandbox.sh [--keep]`: the end-to-end run-through in a temporary folder (safe on a
  development machine). It tags this repo's committed HEAD as `v1.0.0` in a local copy, adds a
  `v1.0.1` and a `v1.1.0`, and with `HOME` pointed at fresh folders tests a new install, the
  startup files in bash, zsh and dash, the once-a-day update notice, `dot-init`, `dot-add`,
  `dot-plugin`, backup and restore, `dot-update`, `dot-doctor`, a second machine, migrating the
  last template commit (and the cleanup on another machine) and `dot-uninstall`. It needs the
  full history and GitHub (shtuff is fetched from its usual URL). Uncommitted changes aren't
  tested: commit first. Put an older bash first on `PATH` to test it; the commands run with it.
  When a command, flag or behaviour changes, change or add its check here.

CI (`.github/workflows/test.yml`, on pushes to `main` and pull requests) runs the lint job,
then the sandbox on Linux, on Linux with bash 3.2 (copied from the `bash:3.2` image), and on
macOS with its stock bash 3.2 and BSD tools. macOS CI doesn't open a real Terminal login, so
check a change to the login files (`.bash_profile`, `.zprofile`, `.profile`) on a Mac by hand.

## Branches

- `main` — the framework. Checked out as a submodule at `~/.local/share/gityourshtuff` in
  users' dotfiles repos; tagged for releases.
- `docs` — orphan branch holding documentation sources, built by GitHub Actions.
  It shares no history with `main`; never merge them. Docs changes go on `docs`.

## The users' `.gitignore` is a whitelist — critical

A user's worktree is `$HOME`, so their `.gitignore` (starting from `starter/.gitignore`)
starts with `*` and ignores everything. **Anything the framework expects users to track
must be allowed in the managed block** of `starter/.gitignore`, with a `!` rule.

- Allow a top-level file: `!/.vimrc`
- Under `.local/`, only `bin/` and `share/gityourshtuff` are allowed; the rest of `.local`
  (other tools' data) must stay ignored.
- Allow a directory: re-include each level, e.g. `!/.config/`, `/.config/*`,
  then `!/.config/nvim/` and `!/.config/nvim/**`.
- Never remove the leading `*`. Never commit secrets, keys, or machine-specific state.

This repo's own `.gitignore` is an ordinary one: it is no longer checked out into `$HOME`.

## shtuff conventions

- Load shtuff 2 locally from the submodule: set `SHTUFF_HOME` to `shtuff/` and source its root file `shtuff` (shtuff 1's `shtuff.sh` and the `-remote` loaders are gone). Never download it at run time. Commands load it through `common.sh`, which also sets `SHTUFF_LOG_TERMINAL=on` (shtuff 2 otherwise logs only to its log file); never source it from the shell startup files.
- Use shtuff functions (`info`, `warn`, `error`, `confirm`, `install`, ...) rather than reimplementing. Commands in `bin/` log with these, never with `echo`/`printf`; shtuff's `error` doesn't exit, so follow it with `exit 1`.
  See `shtuff/AGENTS.md` for the API.
- **Every command in `bin/` must source `lib/common.sh` (which loads shtuff)** and use
  shtuff for logging, prompts (`confirm`, ...), file operations (`copy`, `move`, `delete`) and
  long-running or network steps (`run_monitored`, which wraps `task`). shtuff 2's API: `copy SRC... --to DEST`, `delete --recursive DIR`, `task --pending M CMD`; prompts return 2 when nobody can answer. See `shtuff/MIGRATION.md`.
- The only exceptions are `install.sh` (it runs via `curl` before the repo or shtuff exist),
  the files sourced by shells (`shell/*.sh`, `lib/check-update.sh`, the starter's startup
  files), which must stay fast and shtuff-free.
- Keep shell files POSIX-safe where possible (`.profile`); Bash-only in `.bashrc`.

## Portability (Linux and macOS)

Everything outside `shtuff/` must run on macOS as well as Linux with BSD userland.
`install.sh` and the shell files must work on macOS's stock bash 3.2. Commands in
`bin/` source shtuff 2, which runs on bash 4.2+ and zsh 5+, and on macOS's bash 3.2
falls back to its POSIX flavor; so the commands must also work on bash 3.2.

- Avoid bash 4+ features (`mapfile`, `declare -A`, `${var,,}`, `&>>`), and under `set -u` don't expand an empty array as `"${a[@]}"` (bash before 4.4 calls it unbound; use `${a[@]+"${a[@]}"}` or check its length first).
- Avoid GNU-only flags: `sed -i` without a suffix argument, `readlink -f`, `sort -V`,
  `date -d`, `grep -P`, `xargs -r`. Prefer git's own options (e.g. `--sort=-v:refname`).
- Login shells matter on macOS: keep the starter's `.bash_profile` and `.zprofile` as thin
  hand-offs to `.profile` and `shell/env.sh`.
- Don't assume a package manager. shtuff's own macOS support is handled in the shtuff repo.

## Keeping docs in sync

The `docs` branch is the user manual. Any change on `main` that affects user-facing
behavior (shell files, the starter, `.gitignore` rules, install steps, commands, shtuff
version) needs a matching change on `docs`.

- Make the docs change on `docs` in a temporary worktree
  (`git worktree add <tmp>/docs docs`), so the `main` checkout is undisturbed.
- When a PR is requested for the `main` change, open a second PR from the docs change
  into `docs` (base `docs`, not `main`). Push the docs change to a branch first; never
  push directly to `docs` when a PR is expected.
- **Link the PRs in both descriptions**: the `main` PR body says
  `Docs: <link or #number of docs PR>`, and the docs PR body says
  `Code: <link or #number of main PR>`. Create the first PR, then create the second
  with the link, then edit the first to add the second's link.
- Keep the two PRs in step: if review feedback changes one, check whether the other
  needs updating. Merge them together.
- Skip the docs PR only when the change has no user-facing effect, and say so in the
  `main` PR description.

## Do / don't

- Do keep files small, commented, and easy to override from a user's own repo.
- Do update `README.md` when install steps change.
- Don't add install scripts that touch the system without a clear need.
- Don't create pull requests or commit unless asked. When asked for a PR on `main`, the docs PR is part of that request (see above).
