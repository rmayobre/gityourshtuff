---
name: audit-secrets
description: Check the user's GitYourShtuff dotfiles for secrets before they are committed or pushed - staged changes, unpushed commits, every tracked file and, on request, history - and help remove and rotate anything found. Use before a commit or push of dotfiles, when adding a config that might hold tokens, or when dot-doctor or dot-backup flags a secret.
---

# Audit the dotfiles for secrets

The dotfiles repo is usually pushed to GitHub, often publicly. A key or token that reaches
it must be treated as leaked. The framework's own checks live in
`~/.local/share/gityourshtuff/lib/common.sh`: `is_sensitive` (file names: `.ssh/`, `.aws/`, `.netrc`,
`.npmrc`, `.env`, `*.pem`, `*.key`, `.claude.json`, ...) and `SECRET_PATTERN` (private key
blocks, GitHub, AWS, Slack and Anthropic tokens). Use them, then look further by hand,
because they only know common formats.

## What to check

Run what fits the moment, and say which checks you ran:

```sh
PATTERN="$(bash -c '. ~/.local/share/gityourshtuff/lib/common.sh >/dev/null 2>&1; printf %s "$SECRET_PATTERN"')"

git -C ~ diff --cached --name-only                           # staged files
git -C ~ diff --cached | grep -nE -e "$PATTERN"              # staged content
git -C ~ log -p origin/main..HEAD | grep -nE -e "$PATTERN"   # commits not pushed yet
git -C ~ grep -nIE -e "$PATTERN"                             # every tracked file
dot-doctor                                                   # file names and content
```

Then read the changed files yourself for things a pattern misses: `password =`, `token`,
`secret`, `api_key`, `Authorization:` headers, `-----BEGIN`, long random strings, URLs with
`user:pass@`, an `env` block in `~/.claude/settings.json`, private hostnames or IP addresses,
and absolute paths that reveal another person's data. Report each finding with file and line,
and show only the first few characters of a value, never the whole secret.

**History** (only when the user asks, or a secret was found in a tracked file):
`git -C ~ log -p --all | grep -nE -e "$PATTERN"`.

## When something is found

- **Not committed yet:** `git -C ~ restore --staged FILE`, move the secret out of the file
  (an environment variable set in an untracked file such as `~/.config/shell/local.sh`, a
  credential helper, a password manager), and if the whole file is secret, remove its
  whitelist rule from `~/.gitignore` so it can't be added again.
- **Committed but not pushed:** remove it from the commit (`git -C ~ commit --amend` for the
  last one, or an interactive history edit) with the user's agreement.
- **Pushed:** rotate the secret first. That is the only real fix, because clones, forks and
  caches may already have it. Then `git -C ~ rm --cached FILE`, commit and push. Rewriting
  history (`git filter-repo`) and force-pushing is optional, affects every machine, and is
  the user's call.

Never print a full secret in your reply, and never commit with `dot-add --force` or
`git add -f` on the user's behalf.

## Prevention (offer, don't impose)

A pre-commit hook in the bare repo runs on every machine where the user installs it. It
isn't tracked, so set it up per machine:

```sh
cat > ~/.dotfiles.git/hooks/pre-commit <<'HOOK'
#!/usr/bin/env bash
. "$HOME/.local/share/gityourshtuff/lib/common.sh" >/dev/null 2>&1 || exit 0
if git diff --cached | grep -qE -e "$SECRET_PATTERN"; then
    echo "pre-commit: the staged changes look like they contain a secret" >&2; exit 1
fi
HOOK
chmod +x ~/.dotfiles.git/hooks/pre-commit
```
