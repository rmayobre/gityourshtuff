---
title: Introduction
sidebar_position: 1
slug: /
---

# GitYourShtuff

GitYourShtuff is a template for your dotfiles, built on the
[shtuff](https://rmayobre.github.io/shtuff/) shell framework (version 2). Your home directory is
a git worktree of a bare repository, and a whitelist `.gitignore` tracks only the files you
choose. A handful of `dot-*` commands install, update, back up, check and remove the setup, and
plugins install the tools your dotfiles expect.

It is made for Linux and macOS. The installer and your shell startup files work with macOS's
stock bash 3.2. The `dot-*` commands need no newer bash either, because shtuff 2 supports bash,
zsh and POSIX shells.

## Contents

- [Creating your own repo](templating.md): start from the template before installing
- [Installation](install.md): one-command remote install (bare repo + worktree)
- First run: `dot-init` sets your git identity and `origin` (see [Creating your own repo](templating.md#4-run-dot-init))
- [Shell configuration](shell-config.md): aliases, functions and variables
- [Whitelisting files](whitelisting.md): track new files and directories with `dot-add`
- [Updating](updating.md): pull changes and update submodules with `dot-update`
- [Moving to shtuff 2](shtuff-2.md): bring a copy made before shtuff 2 up to date
- [Plugins](plugins.md): install SDKs and tools from `dot-init` and keep them updated from `dot-update`
- [Backup and restore](backup-restore.md): snapshot your dotfiles and put them back with `dot-backup` and `dot-restore`
- [Troubleshooting](troubleshooting.md): check your setup with `dot-doctor`
- [Uninstalling](uninstall.md): reverse the install with `dot-uninstall`
- [macOS](macos.md): login shells, Homebrew and script compatibility
- [Publishing the docs site](publishing.md): build, version and deploy this manual with GitHub Actions
- [shtuff manual](https://rmayobre.github.io/shtuff/): the underlying shell framework
