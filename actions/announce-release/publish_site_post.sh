#!/bin/bash
# Publishes a release announcement post to the utplsql.github.io website.
# Creates a new post file in directory docs/announcements/posts/[year]
#
# Required environment variables:
#   API_TOKEN_GITHUB - GitHub token with write access to SITE_REPO
#   PROJECT_NAME     - e.g. utPLSQL-cli
#   SITE_CATEGORY    - website category of the project, e.g. utplsql-cli
#                      (one of utplsql-core, utplsql-cli, utplsql-maven-plugin, utplsql-java-api, ...)
#   RELEASE_TAG      - e.g. v3.2.3
#   RELEASE_REPO     - e.g. utPLSQL/utPLSQL-cli
# Optional environment variables:
#   RELEASE_BODY, RELEASE_URL, RELEASE_DATE - when not set, they are read from the GitHub release (see lib.sh)
#   READ_TOKEN       - token used to read the release, defaults to GH_TOKEN
#   SITE_REPO        - owner/name of the website repository, default utPLSQL/utPLSQL.github.io
#   SITE_BRANCH      - branch of the website repository, default main

set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

: "${API_TOKEN_GITHUB:?API_TOKEN_GITHUB is required}"
: "${PROJECT_NAME:?PROJECT_NAME is required}"
: "${SITE_CATEGORY:?SITE_CATEGORY is required}"
SITE_REPO="${SITE_REPO:-utPLSQL/utPLSQL.github.io}"
SITE_BRANCH="${SITE_BRANCH:-main}"

load_release

# The utPLSQL core release tags were created both as v3.2.2 and as v.3.2.3
VERSION="${RELEASE_TAG#v}"
VERSION="${VERSION#.}"
POST_DATE=$(echo "${RELEASE_DATE}" | cut -c1-10)
# utplsql-core -> "", utplsql-cli -> "cli-", utplsql-maven-plugin -> "maven-plugin-" (as in existing post names)
PROJECT_SLUG="${SITE_CATEGORY#utplsql-}"
if [[ "${PROJECT_SLUG}" == "core" ]]; then
  PROJECT_SLUG=""
else
  PROJECT_SLUG="${PROJECT_SLUG}-"
fi
POST_FILENAME="${POST_DATE}-${PROJECT_SLUG}version${VERSION}-released.md"
POST_TITLE="${PROJECT_NAME} v${VERSION} released"
POST_PATH="docs/announcements/posts/${POST_DATE:0:4}"

WORK_DIR=$(mktemp -d)
cd "${WORK_DIR}"
git clone --quiet --depth 1 "https://x-access-token:${API_TOKEN_GITHUB}@github.com/${SITE_REPO}" -b "${SITE_BRANCH}" site
cd site

if [[ -f "${POST_PATH}/${POST_FILENAME}" ]]; then
  echo "Release post already exists, nothing to do: ${POST_PATH}/${POST_FILENAME}"
  exit 0
fi

# Make sure that the post directory exists
mkdir -p "${POST_PATH}"

# Format the release body for the post:
#   1. Convert bare GitHub issue/PR URLs to [#NUMBER](URL)
#      e.g.  https://github.com/utPLSQL/utPLSQL/pull/1320
#         -> [#1320](https://github.com/utPLSQL/utPLSQL/pull/1320)
#   2. Convert the auto-generated "Full Changelog" bare URL to a labelled link
#      e.g.  **Full Changelog**: https://.../compare/v3.2.01...v3.2.2
#         -> **Full Changelog**: [v3.2.01...v3.2.2](https://.../compare/v3.2.01...v3.2.2)
FORMATTED_BODY=$(echo "${RELEASE_BODY}" \
  | sed -E 's@https://github\.com/([^/]+)/([^/]+)/(pull|issues)/([0-9]+)@[#\4](https://github.com/\1/\2/\3/\4)@g' \
  | sed -E 's@\*\*Full Changelog\*\*: (https://[^ ]+/compare/([^ ]+))@\*\*Full Changelog\*\*: [\2](\1)@g')

# Create the post file
cat > "${POST_PATH}/${POST_FILENAME}" <<POSTEOF
---
layout: post
title:  "${POST_TITLE}"
date:
  created: ${POST_DATE}
categories:
  - "releases"
  - "${SITE_CATEGORY}"
---

${FORMATTED_BODY}

----------------------------
[Download ${PROJECT_NAME} v${VERSION} here](https://github.com/${RELEASE_REPO}/releases/tag/${RELEASE_TAG})
POSTEOF

git add "${POST_PATH}/${POST_FILENAME}"
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
  commit --quiet -m "Release announcement for ${PROJECT_NAME} ${RELEASE_TAG}"

# The website repository may receive other posts at the same time
git push --quiet origin "${SITE_BRANCH}" \
  || { git pull --quiet --rebase origin "${SITE_BRANCH}" && git push --quiet origin "${SITE_BRANCH}"; }

echo "Release post published: ${POST_PATH}/${POST_FILENAME}"
