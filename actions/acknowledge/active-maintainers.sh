#!/bin/bash
# Prints the logins of the "active maintainers": the people with write access
# who did maintenance work at least twice in the last 90 days,
# meaning they reviewed or merged a pull request, or commented on an issue or pull request.
# What counts is when each of those actions happened, not when the item was
# last updated, so that an old reply on a recently updated item doesn't count.
# At most 3 logins are printed, starting with the one with the most actions.
# If nobody qualifies, nothing is printed: naming someone who isn't active
# would mislead contributors (the owner of a repository gets notified anyway).
#
# GitHub App bots are recognized by their account type,
# but some services (e.g. coverage reports) comment from ordinary user accounts,
# which can have write access too (see is_service_account below).
# More accounts to leave out can be given in IGNORE_ACCOUNTS, separated by spaces.
#
# Usage: GITHUB_REPOSITORY=owner/name GH_TOKEN=... actions/acknowledge/active-maintainers.sh

set -euo pipefail

repo="${GITHUB_REPOSITORY:?Set GITHUB_REPOSITORY to owner/name}"
period_days=90
min_actions=2
max_people=3

# Services that comment from ordinary user accounts, but which is_service_account
# doesn't recognize because they also open pull requests.
known_services="k8s-ci-robot pep8speaks travisbot ${IGNORE_ACCOUNTS:-}"

# Succeeds if a user account looks like it belongs to a service rather than a person:
# it has never opened an issue or a pull request, follows nobody,
# and owns at most one public repository.
# Checking the activity as well as the profile matters, because GitHub doesn't report
# any activity for some people's accounts (e.g. ones hidden from search),
# while the profile alone also matches people who simply have a sparse profile.
is_service_account() {
  local result
  result=$(gh api graphql -f login="$1" -f query='
    query($login: String!) {
      user(login: $login) {
        issues { totalCount }
        pullRequests { totalCount }
        following { totalCount }
        repositories(privacy: PUBLIC, ownerAffiliations: OWNER) { totalCount }
      }
    }' --jq '.data.user
      | .issues.totalCount == 0 and .pullRequests.totalCount == 0
        and .following.totalCount == 0 and .repositories.totalCount <= 1')
  [ "$result" = true ]
}

since=$(date -u -d "$period_days days ago" +%Y-%m-%dT%H:%M:%SZ)

# The items updated in the period (at most 100), with their most recent comments and reviews.
query='
query($search: String!) {
  search(query: $search, type: ISSUE, first: 100) {
    nodes {
      ... on Issue {
        comments(last: 30) { nodes { createdAt authorAssociation author { __typename login } } }
      }
      ... on PullRequest {
        mergedAt mergedBy { __typename login }
        comments(last: 30) { nodes { createdAt authorAssociation author { __typename login } } }
        reviews(last: 30) { nodes { submittedAt authorAssociation author { __typename login } } }
      }
    }
  }
}'

# Everyone with enough maintenance actions, starting with the one with the most.
candidates=$(
  gh api graphql -f query="$query" -f search="repo:$repo updated:>=${since%%T*} sort:updated-desc" \
    --jq '.data.search.nodes' |
    jq -r --arg since "$since" --argjson min "$min_actions" '
      def has_write: . == "OWNER" or . == "MEMBER" or . == "COLLABORATOR";
      # One entry per maintenance action: who did it, and when.
      [ .[]
        | ( (.comments.nodes[]?, .reviews.nodes[]?)
              | select(.authorAssociation | has_write)
              | {author, at: (.createdAt // .submittedAt)} ),
          (select(.mergedBy != null) | {author: .mergedBy, at: .mergedAt})
        | select(.author != null and .author.__typename != "Bot")
        | select(.at >= $since)
        | .author.login ]
      | group_by(.) | map({login: .[0], actions: length})
      | map(select(.actions >= $min))
      | sort_by(-.actions) | .[].login'
)

count=0
for login in $candidates; do
  [ "$count" -lt "$max_people" ] || break
  if [[ " ${known_services,,} " == *" ${login,,} "* ]] || is_service_account "$login"; then
    echo "$login: looks like a service account, leaving it out" >&2
    continue
  fi
  echo "$login"
  count=$((count + 1))
done
