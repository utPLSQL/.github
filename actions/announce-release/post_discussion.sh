#!/bin/bash
# Posts a release announcement to the Announcements category of an organization's
# discussions (by default the utPLSQL/.github repository).
#
# Required environment variables:
#   GH_TOKEN      - GitHub token allowed to create discussions in DISCUSSION_REPO
#   PROJECT_NAME  - e.g. utPLSQL-cli
#   RELEASE_TAG   - e.g. v3.2.3
#   RELEASE_REPO  - e.g. utPLSQL/utPLSQL-cli
# Optional environment variables:
#   RELEASE_BODY, RELEASE_URL - when not set, they are read from the GitHub release (see lib.sh)
#   READ_TOKEN          - token used to read the release, defaults to GH_TOKEN
#   DISCUSSION_REPO     - owner/name of the repository holding discussions, default utPLSQL/.github
#   DISCUSSION_CATEGORY - discussion category name, default Announcements

set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

: "${GH_TOKEN:?GH_TOKEN is required}"
: "${PROJECT_NAME:?PROJECT_NAME is required}"
DISCUSSION_REPO="${DISCUSSION_REPO:-utPLSQL/.github}"
DISCUSSION_CATEGORY="${DISCUSSION_CATEGORY:-Announcements}"

load_release

OWNER="${DISCUSSION_REPO%%/*}"
REPO_NAME="${DISCUSSION_REPO#*/}"

# Get repository node ID and the discussion category ID
REPO_DATA=$(gh api graphql -f query='query($owner: String!, $name: String!) {
  repository(owner: $owner, name: $name) {
    id
    discussionCategories(first: 20) {
      nodes { id name }
    }
  }
}' -f owner="$OWNER" -f name="$REPO_NAME")
REPO_ID=$(jq -r '.data.repository.id' <<<"$REPO_DATA")
CATEGORY_ID=$(jq -r --arg name "$DISCUSSION_CATEGORY" \
  '.data.repository.discussionCategories.nodes[] | select(.name == $name) | .id' <<<"$REPO_DATA")

if [[ -z "$CATEGORY_ID" ]]; then
  echo "Discussion category '${DISCUSSION_CATEGORY}' not found in ${DISCUSSION_REPO}" >&2
  exit 1
fi

BODY="${RELEASE_BODY}

<hr /><em>This discussion was created from the release <a href='${RELEASE_URL}'>${RELEASE_TAG}</a>.</em>"

DISCUSSION_URL=$(gh api graphql -f query='mutation($repoId: ID!, $categoryId: ID!, $title: String!, $body: String!) {
  createDiscussion(input: {
    repositoryId: $repoId,
    categoryId: $categoryId,
    title: $title,
    body: $body
  }) {
    discussion { url }
  }
}' \
  -f repoId="$REPO_ID" \
  -f categoryId="$CATEGORY_ID" \
  -f title="${PROJECT_NAME} ${RELEASE_TAG} released" \
  -f body="$BODY" \
  --jq '.data.createDiscussion.discussion.url')

echo "Announcement posted: $DISCUSSION_URL"
