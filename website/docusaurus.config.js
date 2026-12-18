// Docusaurus configuration for the GitYourShtuff user manual.
// The pages are the Markdown files in ../docs, so the docs do not depend on Docusaurus.
// Released versions are snapshots in versioned_docs/ (written by snapshot-version.sh).

const fs = require('fs');
const path = require('path');
const { themes } = require('prism-react-renderer');

// Change these three when you publish the manual for your own copy of the template.
const owner = 'rmayobre';
const repo = 'gityourshtuff';
const title = 'GitYourShtuff';

// Released versions, by minor line, newest first. The newest is served at the site
// root and the docs branch as it is now is "Next". With no versions recorded, the
// docs branch is served at the root and there is no version menu.
const versionsFile = path.join(__dirname, 'versions.json');
const hasVersions =
  fs.existsSync(versionsFile) && JSON.parse(fs.readFileSync(versionsFile, 'utf8')).length > 0;

/** @type {import('@docusaurus/types').Config} */
const config = {
  title,
  tagline: 'Dotfiles in a bare git repo, built on shtuff',
  url: `https://${owner}.github.io`,
  baseUrl: `/${repo}/`,
  organizationName: owner,
  projectName: repo,
  trailingSlash: false,

  onBrokenLinks: 'throw',
  onBrokenAnchors: 'throw',
  onDuplicateRoutes: 'throw',

  // Plain CommonMark for .md files, so text such as <user> or {x} in the docs is not
  // read as JSX.
  markdown: {
    format: 'detect',
    hooks: { onBrokenMarkdownLinks: 'throw' },
  },

  i18n: { defaultLocale: 'en', locales: ['en'] },

  presets: [
    [
      'classic',
      /** @type {import('@docusaurus/preset-classic').Options} */
      ({
        docs: {
          path: '../docs',
          routeBasePath: '/',
          sidebarPath: require.resolve('./sidebars.js'),
          editUrl: ({ version, docPath }) =>
            version === 'current'
              ? `https://github.com/${owner}/${repo}/edit/docs/docs/${docPath}`
              : undefined,
          versions: hasVersions
            ? { current: { label: 'Next', path: 'next', banner: 'unreleased' } }
            : undefined,
        },
        blog: false,
        pages: false,
        theme: { customCss: require.resolve('./src/css/custom.css') },
      }),
    ],
  ],

  themeConfig:
    /** @type {import('@docusaurus/preset-classic').ThemeConfig} */
    ({
      navbar: {
        title,
        items: [
          ...(hasVersions ? [{ type: 'docsVersionDropdown', position: 'right' }] : []),
          { href: 'https://rmayobre.github.io/shtuff/', label: 'shtuff', position: 'right' },
          { href: `https://github.com/${owner}/${repo}`, label: 'GitHub', position: 'right' },
        ],
      },
      footer: {
        style: 'dark',
        copyright: `${title} is released under the license in its repository.`,
      },
      prism: {
        theme: themes.github,
        darkTheme: themes.dracula,
        additionalLanguages: ['bash', 'diff', 'ini'],
      },
    }),
};

module.exports = config;
