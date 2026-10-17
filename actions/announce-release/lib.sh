#!/bin/bash
# Shared helpers, sourced by the other scripts of the announce-release action.

# Loads RELEASE_BODY, RELEASE_URL and RELEASE_DATE (published_at) from the GitHub release RELEASE_TAG
# of repository RELEASE_REPO, unless all three are already provided in the environment.
#
# Required environment variables:
#   RELEASE_TAG   - e.g. v3.2.3
#   RELEASE_REPO  - e.g. utPLSQL/utPLSQL-cli
#   READ_TOKEN    - token allowed to read releases of RELEASE_REPO (needed only when values are loaded)
load_release() {
  : "${RELEASE_TAG:?RELEASE_TAG is required}"
  if [[ -n "${RELEASE_BODY:-}" && -n "${RELEASE_URL:-}" && -n "${RELEASE_DATE:-}" ]]; then
    return 0
  fi
  : "${RELEASE_REPO:?RELEASE_REPO is required}"
  local release_json
  release_json=$(GH_TOKEN="${READ_TOKEN:-${GH_TOKEN:-}}" \
    gh release view "${RELEASE_TAG}" --repo "${RELEASE_REPO}" --json body,url,publishedAt)
  RELEASE_BODY=$(jq -r '.body // ""' <<<"${release_json}")
  RELEASE_URL=$(jq -r '.url' <<<"${release_json}")
  RELEASE_DATE=$(jq -r '.publishedAt' <<<"${release_json}")
}
