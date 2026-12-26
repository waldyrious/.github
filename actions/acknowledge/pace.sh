#!/bin/bash
# Prints the project's "response window" in whole days:
# how long a newcomer's issue or pull request usually waits for a first reply
# from a maintainer.
#
# It is the 90th percentile of the first-reply times of the items
# opened in the last 12 months (at most the 300 most recent),
# so that it adapts to how busy the project is.
# Only items opened by people without write access are counted,
# since a maintainer's own items don't wait for a reply,
# and items that never got a reply are left out.
#
# The result is kept bounded between 1 and 14 days,
# and defaults to 7 days when there are fewer than 10 samples to learn from.
# These numbers are mirrored in GOVERNANCE.md: keep both in sync.
#
# Usage: GITHUB_REPOSITORY=owner/name GH_TOKEN=... actions/acknowledge/pace.sh

set -euo pipefail

repo="${GITHUB_REPOSITORY:?Set GITHUB_REPOSITORY to owner/name}"
default_days=7
min_days=1
max_days=14
min_samples=10
max_pages=3 # of 100 items each

since=$(date -u -d '365 days ago' +%Y-%m-%d)

# GraphQL is used because, unlike `gh issue list --json`, it says whether each
# item's author has write access (`authorAssociation`), and whether an author is a bot.
query='
query($search: String!, $cursor: String) {
  search(query: $search, type: ISSUE, first: 100, after: $cursor) {
    pageInfo { hasNextPage endCursor }
    nodes {
      ... on Issue {
        createdAt authorAssociation author { __typename login }
        comments(first: 20) { nodes { createdAt authorAssociation author { __typename login } } }
      }
      ... on PullRequest {
        createdAt authorAssociation author { __typename login }
        comments(first: 20) { nodes { createdAt authorAssociation author { __typename login } } }
        reviews(first: 20) { nodes { submittedAt authorAssociation author { __typename login } } }
      }
    }
  }
}'

# Fetch up to $max_pages pages of results, and join them into one JSON array.
items='[]'
cursor=''
for _ in $(seq "$max_pages"); do
  page=$(gh api graphql -f query="$query" -f search="repo:$repo created:>=$since sort:created-desc" \
    ${cursor:+-f cursor="$cursor"} --jq '.data.search')
  items=$(jq -s '.[0] + .[1].nodes' <(echo "$items") <(echo "$page"))
  [ "$(echo "$page" | jq '.pageInfo.hasNextPage')" = true ] || break
  cursor=$(echo "$page" | jq -r '.pageInfo.endCursor')
done

# One number per item: days between its creation and the first reply from a
# person with write access other than the item's author.
delays=$(
  echo "$items" | jq '
    def has_write: . == "OWNER" or . == "MEMBER" or . == "COLLABORATOR";
    [ .[]
      | select(.author != null and .author.__typename != "Bot")
      | select(.authorAssociation | has_write | not)
      | .author.login as $author
      | ( [ (.comments.nodes[]?, .reviews.nodes[]?)
            | select(.author != null and .author.__typename != "Bot")
            | select(.authorAssociation | has_write)
            | select(.author.login != $author)
            | (.createdAt // .submittedAt) ]
          | map(select(. != null) | fromdateiso8601)
          | min ) as $first_reply
      | select($first_reply != null)
      | ($first_reply - (.createdAt | fromdateiso8601)) / 86400
    ]'
)

samples=$(echo "$delays" | jq 'length')

if [ "$samples" -lt "$min_samples" ]; then
  echo "Only $samples replied items in the last 12 months: using the default of $default_days days" >&2
  echo "$default_days"
  exit 0
fi

echo "Computed from $samples replied items in the last 12 months" >&2
echo "$delays" | jq --argjson min "$min_days" --argjson max "$max_days" '
  sort as $s
  | $s[((($s | length) * 0.9) | ceil) - 1]
  | ceil
  | [., $min] | max
  | [., $max] | min'
