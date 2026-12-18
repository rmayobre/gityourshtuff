# GitYourShtuff docs

This orphan branch holds the user manual for GitYourShtuff. It shares no history with `main`;
never merge the two.

- `docs/`: the pages, in Markdown. Each page sets `title` and `sidebar_position` in its front
  matter, and the sidebar follows them.
- `website/`: the [Docusaurus](https://docusaurus.io/) site that reads `docs/`, plus recorded
  versions (`versions.json`, `versioned_docs/`, `versioned_sidebars/`).
- `.github/workflows/docs.yml`: builds the site on every push and pull request (a broken link
  fails it) and deploys it to GitHub Pages from this branch.
- `.github/workflows/docs-version.yml`: records the docs as a version for a release and opens a
  pull request with it.

Preview locally with Node.js 20 or newer:

```bash
cd website
npm ci
npm start
```

See `docs/publishing.md` for publishing your own copy and for recording versions.
