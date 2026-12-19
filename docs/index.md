---
title: Introduction
sidebar_position: 1
slug: /
---

# GitYourShtuff

GitYourShtuff is a framework for your dotfiles, built on the
[shtuff](https://rmayobre.github.io/shtuff/) shell framework (version 2). Your dotfiles repo holds
only your own files and pins GitYourShtuff as one git submodule, on a release tag, so its fixes
reach you with `dot-update` instead of a merge. Your home directory is a git worktree of a bare
repository, and a whitelist `.gitignore` tracks only the files you choose. A handful of `dot-*` commands install, update, back up, check and remove the setup, and
plugins install the tools your dotfiles expect.

It is made for Linux and macOS. The installer and your shell startup files work with macOS's
stock bash 3.2. The `dot-*` commands need no newer bash either, because shtuff 2 supports bash,
zsh and POSIX shells.

## Contents

- [Starting your dotfiles](templating.md): start a repo of your own, and what is yours and what is the framework's
- [Installation](install.md): one-command remote install (bare repo + worktree)
- First run: `dot-init` sets your git identity and `origin` (see [Starting your dotfiles](templating.md#3-run-dot-init))
- [Shell configuration](shell-config.md): aliases, functions and variables
- [Whitelisting files](whitelisting.md): track new files and directories with `dot-add`
- [Updating](updating.md): pull changes and take framework releases with `dot-update`, and the once-a-day check
- [Moving from the template](migrating.md): convert a repo made from the old template to the framework as a dependency
- [Moving to shtuff 2](shtuff-2.md): what changed in shtuff 2 for your own scripts
- [Plugins](plugins.md): install SDKs and tools from `dot-init` and keep them updated from `dot-update`
- [Backup and restore](backup-restore.md): snapshot your dotfiles and put them back with `dot-backup` and `dot-restore`
- [Troubleshooting](troubleshooting.md): check your setup with `dot-doctor`
- [Uninstalling](uninstall.md): reverse the install with `dot-uninstall`
- [macOS](macos.md): login shells, Homebrew and script compatibility
- [Publishing the docs site](publishing.md): build, version and deploy this manual (for the framework or a fork of it)
- [shtuff manual](https://rmayobre.github.io/shtuff/): the underlying shell framework
