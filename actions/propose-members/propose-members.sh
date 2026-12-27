#!/bin/bash
# Opens a pull request inviting each regular contributor to become a member,
# i.e. a collaborator with write access to the repository.
#
# Members are the people listed under `collaborators:` in .github/settings.yml,
# which is automatically synced to the repository
# by the Repository Settings app (https://github.com/apps/settings).
# Note that the app also *removes* any collaborator who is not listed there,
# so this script only ever adds entries to that list as a precaution.
#
# A contributor qualifies after contributing to a number of (merged) pull requests
# with commits that change more than 10 lines in total (counting added and removed lines),
# regardless of who opened the pull requests (to account for co-authorship).
# The number of PRs is calculated as the median that the current members had
# when they were added to settings.yml (determined via its git history),
# so that it follows the project's own past practice.
# If there are fewer than 3 such members to learn from, the default threshold is 3.
# Note: These numbers are mirrored in GOVERNANCE.md: keep both in sync.
#
# Each contributor is proposed only once: if a previous proposal was closed
# (for example because they declined), it is not automatically opened again.
# Only contributors with a qualifying pull request merged in the last 7 days
# (the interval between scheduled runs of the workflow) are considered,
# so that people who reach the threshold are only proposed while they're active,
# and past contributors are not invited retroactively.
#
# Usage: GITHUB_REPOSITORY=owner/name GH_TOKEN=... actions/propose-members/propose-members.sh [--dry-run]
# Run it from a clone with full history (in GitHub Actions: `fetch-depth: 0`).
# The pull requests link to the repository's own GOVERNANCE.md, if it has one,
# or else to the shared one given in GOVERNANCE_URL.

set -euo pipefail

repo="${GITHUB_REPOSITORY:?Set GITHUB_REPOSITORY to owner/name}"
server="${GITHUB_SERVER_URL:-https://github.com}"
settings=.github/settings.yml
min_lines=10
default_threshold=3
min_samples=3
recent_days=7 # keep in sync with the schedule in .github/workflows/propose-members.yml
dry_run=false
[ "${1:-}" = --dry-run ] && dry_run=true

if [ "$(yq '.collaborators | tag' "$settings")" != '!!seq' ]; then
  echo "::error::$settings has no 'collaborators:' list." \
    "Add one listing all current collaborators first, since the Settings app removes anyone not listed." >&2
  exit 1
fi

owner="${repo%%/*}"
owner_type=$(gh api "repos/$repo" --jq '.owner.type')
default_branch=$(gh api "repos/$repo" --jq '.default_branch')
members=$(yq '.collaborators[].username | downcase' "$settings")

# GitHub looks for GOVERNANCE.md in these three places.
governance_url="${GOVERNANCE_URL:-https://github.com/waldyrious/.github/blob/main/GOVERNANCE.md}"
for path in GOVERNANCE.md .github/GOVERNANCE.md docs/GOVERNANCE.md; do
  if [ -f "$path" ]; then
    governance_url="$server/$repo/blob/$default_branch/$path"
    break
  fi
done

# One entry for each merged pull request and each person whose commits in it
# change more than $min_lines lines in total, i.e. who made a non-trivial contribution to it.
# Credit goes to the commits' authors rather than to whoever opened the pull request,
# since maintainers may open pull requests with commits written by others
# (e.g. when recreating an abandoned PR, or splitting a large PR into smaller ones).
# Co-authors (from `Co-authored-by:` trailers) get the same credit as the commit's author.
# Authors whose email isn't linked to a GitHub account can't be credited, and are left out.
query='
query($owner: String!, $name: String!, $endCursor: String) {
  repository(owner: $owner, name: $name) {
    pullRequests(states: MERGED, first: 50, after: $endCursor) {
      pageInfo { hasNextPage endCursor }
      nodes {
        mergedAt
        commits(first: 100) {
          nodes { commit { additions deletions authors(first: 10) { nodes { user { login } } } } }
        }
      }
    }
  }
}'
prs=$(
  gh api graphql --paginate -f query="$query" -f owner="$owner" -f name="${repo#*/}" \
    --jq '.data.repository.pullRequests.nodes[]' |
    jq -s --argjson min "$min_lines" '[ .[]
      | .mergedAt as $mergedAt
      | [ .commits.nodes[].commit
          | (.additions + .deletions) as $lines
          | .authors.nodes[]
          | select(.user != null)
          | {login: (.user.login | ascii_downcase), lines: $lines} ]
      | group_by(.login)[]
      | select((map(.lines) | add) > $min)
      | select(.[0].login | endswith("[bot]") | not)
      | {mergedAt: $mergedAt, login: .[0].login} ]'
)

# For each current member, the number of such pull requests they had when they
# were first listed in settings.yml (members added in the file's first version count too).
counts_at_promotion=()
for member in $members; do
  added=$(git log --reverse --format=%cI -i -S "username: $member" -- "$settings" | head -n 1)
  [ -n "$added" ] || continue
  count=$(echo "$prs" | jq --arg who "$member" --arg before "$added" \
    '[ .[] | select(.login == $who and .mergedAt < $before) ] | length')
  counts_at_promotion+=("$count")
done

if [ "${#counts_at_promotion[@]}" -ge "$min_samples" ]; then
  threshold=$(printf '%s\n' "${counts_at_promotion[@]}" | jq -s 'sort | .[(length - 1) / 2 | floor] | [., 1] | max')
  echo "Threshold: $threshold pull requests (median of ${#counts_at_promotion[@]} members)" >&2
else
  threshold=$default_threshold
  echo "Threshold: $threshold pull requests (default, with ${#counts_at_promotion[@]} members to learn from)" >&2
fi

candidates=$(
  echo "$prs" | jq -r --argjson n "$threshold" --arg owner "${owner,,}" --arg members "$members" \
    --arg recent "$(date -u -d "$recent_days days ago" +%Y-%m-%dT%H:%M:%SZ)" '
    ($members | split("\n")) as $existing
    | group_by(.login)
    | map(select(length >= $n and .[0].login != $owner and (.[0].login | IN($existing[]) | not)))
    | map(select(map(.mergedAt) | max >= $recent))
    | .[][0].login'
)

for login in $candidates; do
  nontrivial_prs=$(echo "$prs" | jq --arg who "$login" '[ .[] | select(.login == $who) ] | length')
  branch="propose-member/$login"
  if [ -n "$(gh pr list --repo "$repo" --state all --head "$branch" --json number --jq '.[].number')" ]; then
    echo "$login: already proposed, skipping" >&2
    continue
  fi

  # The login with its original capitalization, skipping accounts that aren't ordinary users.
  # (GitHub credits commits by some apps to special accounts, e.g. `Copilot` for its coding agent.)
  if ! display=$(gh api "users/$login" --jq 'select(.type == "User") | .login' 2>/dev/null) ||
    [ -z "$display" ]; then
    echo "$login: not an ordinary user account, skipping" >&2
    continue
  fi

  # Skip people who already have write access in some other way (e.g. through an organization team).
  permission=$(gh api "repos/$repo/collaborators/$login/permission" --jq '.permission' 2>/dev/null || true)
  if [ "$permission" = admin ] || [ "$permission" = write ] || [ "$permission" = maintain ]; then
    echo "$login: already has $permission access, skipping" >&2
    continue
  fi

  if $dry_run; then
    echo "Would propose @$display ($nontrivial_prs non-trivial pull requests merged)"
    continue
  fi

  # Organization-owned repositories can set the access level; user-owned ones always get write access.
  if [ "$owner_type" = Organization ]; then
    entry="{\"username\": \"$display\", \"permission\": \"push\"}"
  else
    entry="{\"username\": \"$display\"}"
  fi

  git switch --quiet -c "$branch" "origin/$default_branch"
  yq ".collaborators += [$entry]" "$settings" > "$settings.new"
  mv "$settings.new" "$settings"
  git add "$settings"
  git -c user.name="github-actions[bot]" \
    -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
    commit --quiet -m "Add $display as a member" \
    -m "Proposed automatically according to the criteria in GOVERNANCE.md."
  git push --quiet origin "$branch"
  git switch --quiet "$default_branch"

  gh pr create --repo "$repo" --base "$default_branch" --head "$branch" \
    --title "Add @$display as a member" --body-file - <<EOF
Hi @$display! 👋 Thank you for your contributions to this project. Having contributed to [$nontrivial_prs merged non-trivial pull requests]($server/$repo/commits?author=$display), and in accordance with the [governance guidelines]($governance_url#inviting-new-members), you are invited to become a member of the project, with write access to the repository.

This pull request adds you to \`.github/settings.yml\`. If you'd like to join, please **approve this pull request** (under "Files changed" → "Review changes" → "Approve"). Once it's merged, GitHub will send you an invitation to accept. Membership is only a reflection of the work you're already doing, and comes with no obligations or expectations: you're welcome to keep contributing in whatever way suits you.

If you'd rather not join, that's fine too — just say so and this pull request will be closed. Your contributions (past and future) will still be appreciated, and if at any point you change your mind, you are always welcome to request to join later.
EOF
done
