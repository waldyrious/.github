#!/bin/bash
# Only succeeds if everyone that a pull request adds to the `collaborators:` list
# in .github/settings.yml has approved the pull request.
# This ensures that membership invitations only go out
# to people who have explicitly agreed to them.
# That's necessary because GitHub invitations expire after 7 days,
# and the Repository Settings app sends them when settings.yml changes,
# so an invitation to someone who isn't ready to accept it
# would leave settings.yml out of sync,
# listing a member that doesn't actually have access.
#
# Anyone can approve a pull request in a public repository,
# including people without write access.
# If someone agreed through another channel (e.g. by email),
# an admin can merge regardless by bypassing the checks in the PR.
# Pull requests that don't add anyone to the list pass straight away.
#
# Usage: GITHUB_REPOSITORY=owner/name GH_TOKEN=... PR_NUMBER=N BASE_SHA=... HEAD_SHA=... \
#   actions/require-new-member-consent/require-new-member-consent.sh

set -euo pipefail

repo="${GITHUB_REPOSITORY:?Set GITHUB_REPOSITORY to owner/name}"
pr="${PR_NUMBER:?Set PR_NUMBER}"
base="${BASE_SHA:?Set BASE_SHA}"
head="${HEAD_SHA:?Set HEAD_SHA}"
settings=.github/settings.yml

# The usernames listed in settings.yml at a given commit (none if the file doesn't exist there).
collaborators_at() {
  gh api -H 'Accept: application/vnd.github.raw' "repos/$repo/contents/$settings?ref=$1" 2>/dev/null |
    yq '.collaborators[].username | downcase' 2>/dev/null || true
}

added=$(comm -13 <(collaborators_at "$base" | sort -u) <(collaborators_at "$head" | sort -u))
if [ -z "$added" ]; then
  echo "This pull request doesn't add anyone to the collaborators list."
  exit 0
fi

# Each reviewer's latest review that approves or requests changes (plain comments don't count).
approvers=$(
  gh api --paginate "repos/$repo/pulls/$pr/reviews" --jq '.[]' |
    jq -rs '
      map(select(.state == "APPROVED" or .state == "CHANGES_REQUESTED" or .state == "DISMISSED"))
      | group_by(.user.login | ascii_downcase)
      | map(max_by(.submitted_at))
      | map(select(.state == "APPROVED") | .user.login | ascii_downcase)
      | .[]'
)

missing=0
for login in $added; do
  if grep -qx "$login" <<<"$approvers"; then
    echo "@$login has approved this pull request."
  else
    echo "::error::@$login hasn't approved this pull request yet." \
      "Approving it confirms that they'd like to become a member (see GOVERNANCE.md)."
    missing=1
  fi
done
exit "$missing"
