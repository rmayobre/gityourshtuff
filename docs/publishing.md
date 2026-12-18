---
title: Publishing the docs site
sidebar_position: 12
---

# Publishing the docs site

The documentation lives on an orphan `docs` branch, separate from the dotfiles on `main`. It is
a [Docusaurus](https://docusaurus.io/) site: the pages are the Markdown files in `docs/`, and
`website/` holds the Docusaurus setup. A GitHub Actions workflow builds the site on every push
and publishes it to GitHub Pages whenever `docs` changes. Each release can be recorded as a
version, so readers can pick the manual that matches their copy of the template.

## 1. Get the `docs` branch into your repo

GitHub's **Use this template** copies only the default branch unless you ask for more.

- **Creating a new repo:** tick **Include all branches** on the *Create a new repository
  from template* page. A fork copies all branches already.
- **Already created without it?** Add the branch from the template yourself:

```bash
git clone https://github.com/<user>/<repo>.git && cd <repo>
git remote add template https://github.com/rmayobre/gityourshtuff.git
git fetch template docs
git push origin template/docs:refs/heads/docs
```

Skip the docs site entirely if you don't want one. The dotfiles don't depend on it.

## 2. Update the site settings

On the `docs` branch, edit the three constants at the top of `website/docusaurus.config.js` so
the links point at your repo:

```js
const owner = '<user>';
const repo = '<repo>';
const title = 'My Dotfiles';
```

They set the site URL (`https://<user>.github.io/<repo>/`), the GitHub link and the
**Edit this page** links. Then replace the page content in `docs/` with your own. The sidebar
is built from the files in `docs/`, ordered by the `sidebar_position` in each page's front
matter, so there is no list to keep in step. If your copy has recorded versions you don't want,
delete `website/versions.json`, `website/versioned_docs/` and `website/versioned_sidebars/`.
Commit and push to `docs`.

## 3. Turn on GitHub Pages

1. In your repo, open **Settings → Pages**.
2. Under **Build and deployment**, set **Source** to **GitHub Actions**.

No branch or folder is selected here. The workflow uploads the built site itself. If you skip
this step, the deploy job fails.

## 4. Allow the `docs` branch to deploy

Open **Settings → Environments → `github-pages`**. If **Deployment branches and tags**
restricts which branches can deploy, add `docs`. The environment appears after the first
workflow run.

## 5. Run the workflow

Pushing to `docs` starts the **Docs** workflow (`.github/workflows/docs.yml`). To start it by
hand, open **Actions → Docs → Run workflow**, select the `docs` branch, and run it.

| Job | What it does |
|-----|--------------|
| `build` | Installs Docusaurus with `npm ci` and runs `npm run build` in `website/`. Runs on every push and pull request. |
| `deploy` | Publishes the built site to GitHub Pages. Runs only for the `docs` branch itself. |

The build fails on a broken link or anchor, so a pull request into `docs` shows the problem
before it is merged. When the deploy job finishes, the site is at
`https://<user>.github.io/<repo>/`. The URL also appears in the job summary.

## Versions

The site can hold one version of the manual per release. Versions are named by minor line, so
the releases `1.2.0` and `1.2.3` share the version `1.2`, and a patch release replaces the
snapshot of its line.

- With no versions recorded, the `docs` branch is served at the site root and there is no
  version menu.
- Once a version is recorded, the newest one is served at the site root, older ones under
  their number (`/<repo>/1.0/`), and the `docs` branch as it is now under `/<repo>/next/`,
  labelled **Next** with a banner that says it is unreleased. A menu in the top bar switches
  between them.

### Record a version

Tag the release on `main` first, then record the docs that match it. In Claude Code, the
`release:cut-release` skill does both, and asks before it publishes anything
([Claude Code](claude-code.md)).

1. Make sure the `docs` branch describes that release (merge its docs pull requests).
2. Open **Actions → Snapshot docs → Run workflow**, select the `docs` branch, and enter the
   release number, such as `1.0.0`.
3. The workflow copies `docs/` into `website/versioned_docs/version-1.0/`, adds `1.0` to
   `website/versions.json`, and opens a pull request into `docs`. Merging it deploys the site.

The workflow needs permission to open pull requests: turn on **Settings → Actions → General →
Allow GitHub Actions to create and approve pull requests**. You can also record a version
yourself and commit the result:

```bash
cd website
npm ci
npm run snapshot -- 1.0.0
git add versions.json versioned_docs versioned_sidebars
```

### Fix an old version

A recorded version is a plain copy in `website/versioned_docs/version-X.Y/`. Edit the files
there to fix a mistake in that version only. Pages in `docs/` are **Next**, and become a
version the next time you record one.

## Preview locally

You need Node.js 20 or newer.

```bash
cd website
npm ci
npm start
```

Open <http://localhost:3000/gityourshtuff/> (your `repo` name in place of `gityourshtuff`).
Pages reload as you edit. `npm start` shows **Next** only; run `npm run build` and then
`npm run serve` to see every version and to check for the same errors the workflow reports.

## Writing pages

- Pages are plain Markdown (CommonMark), so text such as `<user>` doesn't need escaping.
- Give each page a `title` and a `sidebar_position` in its front matter.
- Link to other pages by file name, such as `[Updating](updating.md)`. The build fails on a
  link to a page or heading that doesn't exist.
- Callouts use Docusaurus admonitions:

```md
:::warning[Title]

Text of the warning.

:::
```

## Working on the docs

Don't edit the docs on `main`, and don't merge `docs` into it. The two branches share no
history. Check out `docs` in a separate worktree so your home directory stays untouched:

```bash
git --git-dir="$HOME/.dotfiles.git" worktree add ~/dotfiles-docs docs
```

`website/node_modules/` and the build output are ignored on the `docs` branch.

## Troubleshooting

- **Deploy job fails with "Pages not enabled" or a 404:** set **Source** to **GitHub Actions**
  (step 3).
- **Deploy is blocked by "branch not allowed":** add `docs` to the `github-pages`
  environment's deployment branches (step 4).
- **Build fails with a broken link:** the log names the page and the link. Fix it and push
  again.
- **Workflow doesn't start:** check that the workflow file exists on the branch you pushed, and
  that Actions are enabled under **Settings → Actions**.
- **Site loads without styling, or every page is a 404:** `owner` or `repo` in
  `website/docusaurus.config.js` doesn't match the real Pages URL.
- **Snapshot docs fails to open the pull request:** allow GitHub Actions to create pull requests
  (see [Record a version](#record-a-version)). The snapshot is already pushed to a
  `docs-version/<version>` branch, so you can open the pull request by hand.
