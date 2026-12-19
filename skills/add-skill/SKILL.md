---
name: add-skill
description: Add, change or remove a Claude Code skill or plugin in the gityourshtuff marketplace (skills/ and .claude-plugin/marketplace.json at the framework repo's root), or a personal skill kept in the user's dotfiles; validate it and publish it. Use when the user wants a new skill for their dotfiles, wants to edit one of the marketplace's skills, or asks how the dotfiles marketplace works.
---

# Add a skill to the dotfiles marketplace

The gityourshtuff framework repo doubles as a Claude Code plugin marketplace:

```
.claude-plugin/marketplace.json   # the catalog: one entry per installable plugin
skills/NAME/SKILL.md              # one folder per skill, plus any files it needs
```

Each plugin entry has `"source": "./"` and `"strict": false`, and lists the skill folders it
bundles in `"skills"`. A user installs plugins (groups of skills), not single skills, and
invokes a skill as `/PLUGIN:SKILL`. `~/.claude/settings.json` (from the starter) registers it from GitHub
(`rmayobre/gityourshtuff`), so every machine with the dotfiles sees it.

## Where to edit

- **A skill every gityourshtuff user should have:** edit `skills/` and `.claude-plugin/` in a
  normal clone of the framework repo (upstream, or the user's fork of it) and open a pull
  request there. Never edit `~/.local/share/gityourshtuff`: it is a pinned submodule that
  `dot-update` replaces.
- **A skill only this user wants:** make it a personal Claude Code skill in
  `~/.claude/skills/NAME/SKILL.md` and track it with `dot-add ~/.claude/skills/NAME`, so it
  reaches their other machines. It needs no marketplace entry; skip steps 4 and 5 below.
- An old template copy may still carry its own `skills/` and `.claude-plugin/` (repo-only:
  the installer's sparse checkout keeps them out of `$HOME`). Edit those in a second worktree,
  `git --git-dir="$HOME/.dotfiles.git" worktree add --detach ~/dotfiles-full main`.

## Add a skill

1. **Name it** in kebab-case, a verb first where it fits (`track-file`, `new-plugin`). The
   folder name is the skill name.
2. **Write `skills/NAME/SKILL.md`** with frontmatter on the first line:
   ```markdown
   ---
   name: NAME
   description: What it does and when to use it, with the words a user would say. Claude
     picks skills by this text alone, so name the triggers.
   ---

   # Title

   Steps, rules and commands, written for Claude.
   ```
   Keep it under 500 lines; put long reference material in other files in the folder and
   link them from `SKILL.md`. Optional fields include `disable-model-invocation: true`
   (only the user can run it), `allowed-tools` and `argument-hint`. Check the current list
   at https://code.claude.com/docs/en/skills before using one.
3. **Point to real files, not copies.** Skills run in any project, so refer to the user's
   dotfiles by path (`~/.local/share/gityourshtuff/plugins/_template/`, `~/.local/share/gityourshtuff/shtuff/lib/`)
   instead of pasting their contents, which would go stale.
4. **Add it to a plugin** in `.claude-plugin/marketplace.json`: append `"./skills/NAME"` to
   an existing entry's `skills`, or add an entry:
   ```json
   {
     "name": "PLUGIN",
     "source": "./",
     "strict": false,
     "description": "One sentence shown in /plugin.",
     "skills": ["./skills/NAME"]
   }
   ```
   Plugin and marketplace names may not start with `claude-` or `anthropic-` or pass as
   Anthropic's own.
5. **Validate:** `claude plugin validate .` from the repo root (fix errors; read the
   warnings). Then try it in one session: `claude --plugin-dir .` loads every skill in
   `skills/` as one plugin.
6. **Publish:** commit, `git push origin HEAD:main`, then `dot-update` in `~` and remove the
   worktree (`git --git-dir="$HOME/.dotfiles.git" worktree remove ~/dotfiles-full`).
   In Claude Code: `/plugin marketplace update dotfiles`, then `/plugin install
   PLUGIN@dotfiles` for a new plugin, and `/reload-plugins`.

## Versions

Entries carry no `version`, so every pushed commit is a new version and users get it on the
next marketplace update (`autoUpdate` is on in `~/.claude/settings.json`). To release on
your own schedule instead, add `"version": "1.0.0"` to an entry and bump it with every
change: users stay on the old copy until the string changes.

## Change or remove

- Edit the skill, validate, push. Rename a skill folder in both places.
- To remove a plugin, delete its entry (and any skill folders no other entry uses). Add
  `"renames": {"OLD": "NEW"}` (or `"OLD": null`) at the top level when you rename or drop a
  plugin, so installed copies follow.

## Not this

- A personal instruction for every project ("always use tabs") belongs in
  `~/.claude/CLAUDE.md`, not in a skill.
- Settings (`permissions`, `env`, `model`) belong in `~/.claude/settings.json`. Keep tokens
  and keys out of it: it is tracked.
- Software to install on every machine is a dotfiles plugin (`dot-plugins:new-plugin`).
