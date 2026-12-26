#!/bin/bash
# Thanks contributors whose issue or pull request hasn't had a reply from a
# maintainer within the project's usual response window (see pace.sh),
# and lets them know that the maintainers may be temporarily unavailable.
# Mentioning the active maintainers (see active-maintainers.sh) in the message
# also sends them a notification, without explicitly demanding their response.
#
# Each item gets at most one such message, which is tracked via a hidden HTML comment.
# Only items opened in the last 90 days are considered,
# so that adding this workflow to a project with an old backlog
# doesn't flood old issues or pull requests with untimely comments.
#
# Usage: GITHUB_REPOSITORY=owner/name GH_TOKEN=... actions/acknowledge/acknowledge.sh [--dry-run]

set -euo pipefail

repo="${GITHUB_REPOSITORY:?Set GITHUB_REPOSITORY to owner/name}"
scripts_dir=$(dirname "$0")
marker='<!-- acknowledgment -->'
max_age_days=90
dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true

window=$("$scripts_dir/pace.sh")
# The mentions, joined as "@a", "@a and @b", or "@a, @b and @c".
maintainers=$("$scripts_dir/active-maintainers.sh" | jq -R -s -r '
  split("\n") | map(select(length > 0) | "@" + .)
  | if length > 1 then (.[:-1] | join(", ")) + " and " + .[-1] else join("") end')

newest=$(date -u -d "$window days ago" +%Y-%m-%dT%H:%M:%SZ)
oldest=$(date -u -d "$max_age_days days ago" +%Y-%m-%d)

query='
query($search: String!) {
  search(query: $search, type: ISSUE, first: 100) {
    nodes {
      ... on Issue {
        __typename number authorAssociation author { __typename login }
        comments(first: 50) { nodes { body authorAssociation author { __typename login } } }
      }
      ... on PullRequest {
        __typename number authorAssociation author { __typename login }
        comments(first: 50) { nodes { body authorAssociation author { __typename login } } }
        reviews(first: 50) { nodes { authorAssociation author { __typename login } } }
      }
    }
  }
}'

# Open items opened by someone without write access, between 90 days and one response window ago,
# with no reply from a maintainer and no previous message.
items=$(
  gh api graphql -f query="$query" -f search="repo:$repo is:open created:$oldest..$newest" \
    --jq '.data.search.nodes' |
    jq -c --arg marker "$marker" '
      def has_write: . == "OWNER" or . == "MEMBER" or . == "COLLABORATOR";
      .[]
      | select(.author != null and .author.__typename != "Bot")
      | select(.authorAssociation | has_write | not)
      | select([ (.comments.nodes[]?, .reviews.nodes[]?)
                 | select(.author != null and .author.__typename != "Bot")
                 | select(.authorAssociation | has_write) ] | length == 0)
      | select([ .comments.nodes[]? | select(.body | contains($marker)) ] | length == 0)
      | {number, login: .author.login, kind: (if .__typename == "PullRequest" then "pull request" else "issue" end)}'
)

echo "$items" | while read -r item; do
  [ -n "$item" ] || continue
  number=$(echo "$item" | jq -r '.number')
  login=$(echo "$item" | jq -r '.login')
  kind=$(echo "$item" | jq -r '.kind')

  if [ -n "$maintainers" ]; then
    who=" (recently $maintainers)"
  else
    who=""
  fi
  body="Thank you for opening this $kind, @$login! 🙏 This project is maintained by volunteers$who, who may be temporarily unavailable, so a reply might take a while. Your contribution is welcome, and it will get a response as soon as someone is able to look at it.

$marker"

  if $dry_run; then
    echo "Would comment on #$number:"
    echo "$body"
  else
    gh issue comment "$number" --repo "$repo" --body "$body"
  fi
done
