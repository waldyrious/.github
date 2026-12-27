# Governance

This project aims to provide a welcoming environment with low participation barriers,
and to establish sustainable processes that account for when contributors get busy or leave.
This is a living document and it can be changed through pull requests, like any other file.

## Core principles

1.  **Everything happens in public.**
    Discussions and decisions take place in issues and pull requests,
    including proposals to change this document or [CONTRIBUTING.md](CONTRIBUTING.md).
    Private or ephemeral communication should only occur to handle privacy or security matters.
2.  **Every kind of contribution counts.**
    Typo fixes, translations, documentation, bug reports, reviews and triage are as welcome as code
    (see the [types of contributions](https://allcontributors.org/docs/en/emoji-key) recognized by All Contributors).
    Assume good faith, ask when something is unclear, and thank the contributors.
3.  **Decisions are made by consensus.**
    Everyone who is interested can weigh in,
    and opinions should be weighed by their merits, not by the clout of the author.
    Silence is not agreement, so consent must be explicit for decisions to be made.
4.  **Roles reflect what people already do.**
    Permissions are granted to empower contributors who have demonstrated constructive work.
    They are neither a reward, nor an obligation (see [Roles](#roles)).
5.  **Routine work is automated, so the project keeps going.**
    Automation takes procedural chores off the maintainers,
    acknowledges contributions when the maintainers are away,
    and makes sure regular contributors aren't overlooked for membership
    (see [Automation](#automation)).

## Roles

*   **Contributor**: anyone who opens an issue or a pull request,
    or comments constructively on existing ones.
*   **Member**: has write access to the repository,
    which allows reviewing and merging pull requests, and labeling and closing issues.
*   **Owner**: has admin access, which allows changing the repository settings,
    including the list of members.

Access is kept once granted,
so that people who step away can come back at any time without having to ask again.

### Active maintainers

Members who did maintenance work
(reviewing, merging or commenting on pull requests, or commenting on issues)
at least twice in the last 90 days are considered active maintainers.
This list is only used for informative purposes,
e.g. to point contributors to the relevant people in automated messages.
It doesn't imply a value judgment;
in fact, it aims precisely to lift expectations from inactive maintainers.

## Automation

The following workflows keep the project responsive and open to new members,
even when the maintainers are busy.
Their numbers follow the project's own activity, with fallbacks for when there's too little history.
They are guidelines, so exceptions can be proposed in an issue.

### Acknowledging contributions

The project's usual response time is how long it took for 9 in 10 issues and pull requests
from contributors to get a first reply from a member, over the last 12 months.
It is kept between 1 and 14 days, and is 7 days while there's too little history to compute it.

When an issue or pull request from a contributor hasn't had a reply by then,
a daily workflow (`.github/workflows/acknowledge.yml`) thanks the author once,
explains that the maintainers may be temporarily unavailable,
and mentions the active maintainers.

### Inviting new members

Members are listed under `collaborators:` in `.github/settings.yml`,
which the [Repository Settings app](https://github.com/apps/settings) applies to the repository
whenever the file changes on the default branch.

A contributor is invited to become a member
after their commits have been merged in a few pull requests,
counting those where their commits change more than 10 lines in total,
regardless of who opened the PRs (to account for co-authorship).
The number is the median that the current members had
when they were added to `.github/settings.yml`,
defaulting to 3 while there are fewer than 3 members to learn from.

Once a week, a workflow (`.github/workflows/propose-members.yml`) opens a pull request
adding each contributor who qualified that week to `.github/settings.yml`.
The contributor must accept by approving the pull request,
and then an owner can merge it, triggering the Settings app to send out the invitation.
The contributor's acceptance is a required check for the PR to be merged
(enforced by `.github/workflows/require-new-member-consent.yml`),
so that the invitation only gets sent out to someone ready to accept it
(otherwise it could expire after the 7-day waiting period, leaving the list out of sync).
Each person is proposed only once, and can decline in the pull request.

Owners are added by the existing owners, usually from among the most active members.
This is the one step that isn't automatic,
since admin access allows changing everything else, including these rules.

## If maintainers disappear

Members keep their access indefinitely,
so they can return to the project after a hiatus,
and can continue reviewing and merging pull requests
if the others become inactive.
For changes that need an owner, anyone can open an issue proposing a successor,
and the project's open source license always allows forking it.
