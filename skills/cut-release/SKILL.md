---
name: cut-release
description: Cut a release of the gityourshtuff framework (or a fork of it) - pick the version, check main and the docs branch are ready, write release notes and MIGRATION.md, tag and publish the GitHub release, then run the Snapshot docs workflow so the docs site gets a matching version. Use when the user wants to release, tag or version the framework.
---

# Cut a release

A release is a `vX.Y.Z` tag on `main` with a GitHub release, plus a matching version of the
manual on the docs site. Dotfiles repos pin the framework to these tags only: `dot-update`
takes new patch releases (same `X.Y`) by itself and every machine's terminal mentions them
within a day, while a minor or major release waits for `dot-update --upgrade`. So the version
number is a promise: a patch must be safe to take unattended. A dotfiles repo of the user's
own needs no releases. Docs versions are named by minor line (`1.2.0` and `1.2.3` share
`1.2`), and are recorded by the **Snapshot docs** workflow on the `docs` branch.

Tagging, publishing and running the workflow are visible to everyone and hard to undo:
**get the user's go-ahead for the version and the notes before step 4.**

Run the GitHub steps with `gh api` (REST). `OWNER/REPO` is the repo's origin.

## 1. Pick the version

```sh
git fetch origin --tags
git tag --list 'v*' --sort=-v:refname | head -3
git log --oneline "$(git describe --tags --abbrev=0 origin/main 2>/dev/null || git rev-list --max-parents=0 origin/main)"..origin/main
```

- First release: `v1.0.0` (unless the user picks another).
- Breaking for people's dotfiles (a command removed or renamed, a flag changed, a hook
  contract or `DOT_*` variable changed, a path in the starter or the shell defaults moved,
  the `.gitignore` block stops allowing something, a shtuff major bump): major, with the
  steps in `MIGRATION.md`.
- New commands, flags, plugins, skills, or a shtuff minor bump: minor. Only fixes: patch.
  A change to the `.gitignore` block that only allows more is fine in a minor release.

## 2. Check it is ready

- `main` has everything: no open pull requests that should go in
  (`gh api 'repos/OWNER/REPO/pulls?state=open&base=main'`).
- The docs describe this release: docs pull requests merged into `docs`
  (`gh api 'repos/OWNER/REPO/pulls?state=open&base=docs'`), and every user-facing change
  since the last tag has a docs change.
- shtuff is on a release tag: `git -C shtuff describe --tags --exact-match`.
- `MIGRATION.md` has a section for this version (its `## Unreleased` heading renamed to
  `## vX.Y.Z`) when anything in it breaks or needs a step.
- CI on `main` and `docs` is green, if the repo has any.
- `claude plugin validate .` passes, if the repo has the marketplace.

Report anything missing and stop until it is sorted.

## 3. Write the notes

Group the merged pull requests since the last tag
(`gh api 'repos/OWNER/REPO/pulls?state=closed&base=main&per_page=100'`, filtered to
`merged_at` after the last tag's date) into **Breaking changes** (with what to do),
**New**, **Fixes** and **Docs**. Mention the shtuff version. Show the notes to the user.

## 4. Tag and publish (after the go-ahead)

```sh
gh api repos/OWNER/REPO/releases -f tag_name=vX.Y.Z -f target_commitish=main \
  -f name=vX.Y.Z -F body=@notes.md
```

This creates the tag on the current `main` and publishes the release. Add `-F draft=true`
to let the user review it on GitHub first.

## 5. Record the docs version

The **Snapshot docs** workflow (`.github/workflows/docs-version.yml` on the `docs` branch)
runs by hand:

```sh
gh api -X POST repos/OWNER/REPO/actions/workflows/docs-version.yml/dispatches \
  -f ref=docs -f 'inputs[version]=X.Y.Z'
```

(or **Actions → Snapshot docs → Run workflow** on `docs`). It opens a pull request named
`Docs: version X.Y for release X.Y.Z`. Merging it deploys the site with the new version.
It needs **Settings → Actions → General → Allow GitHub Actions to create and approve pull
requests**. If the run fails on that, tell the user where the setting is.

## 6. Report

Link the release, the docs pull request and the workflow run, and say what is left for the
user (merging the docs pull request).
