#!/bin/sh
# website/snapshot-version.sh: records the docs as they are now as a website version.
# Versions are named by minor line, so 1.1.0 and 1.1.3 share the version 1.1: a patch
# release replaces the snapshot of its line.
#
#   sh website/snapshot-version.sh VERSION      # VERSION is MAJOR.MINOR.PATCH
#
# It writes website/versioned_docs/, website/versioned_sidebars/ and
# website/versions.json; commit them. The "Snapshot docs" workflow
# (.github/workflows/docs-version.yml) runs it and opens a pull request with the result.
# Needs Node and the packages from `npm ci` in website/.
#
# Exit codes: 0 done, 1 a step failed, 64 usage error.

set -eu
version=${1:-}
version=${version#v}
case "$version" in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) echo "usage: snapshot-version.sh MAJOR.MINOR.PATCH" >&2; exit 64 ;;
esac
line=$(printf '%s\n' "$version" | cut -d . -f 1-2)
site=$(unset CDPATH && cd -- "$(dirname -- "$0")" && pwd -P)

# A patch release replaces the snapshot of its line.
if [ -d "$site/versioned_docs/version-$line" ]; then
    rm -rf "$site/versioned_docs/version-$line" "$site/versioned_sidebars/version-$line-sidebars.json"
    node -e '
        const fs = require("fs");
        const file = process.argv[1];
        const versions = JSON.parse(fs.readFileSync(file, "utf8")).filter((v) => v !== process.argv[2]);
        fs.writeFileSync(file, JSON.stringify(versions, null, 2) + "\n");
    ' "$site/versions.json" "$line"
fi
(cd "$site" && npx docusaurus docs:version "$line")
