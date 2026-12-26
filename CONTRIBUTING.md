# Contributing

Contributions of any kind and size are welcome, from typo fixes to new features
(see the [governance principles](GOVERNANCE.md#core-principles) for how the project works).

## Getting started

*   For a small fix, open a pull request directly.
    For a larger change, open an issue first to discuss it, so that no work is wasted.
*   Issues labeled `good first issue` are a good place to begin.
*   The project's README describes how to run it and its checks locally.

## Pull request guidelines

1.  **Keep each pull request to one change.**
    Unrelated changes belong in separate pull requests.
2.  **Make small commits that each stand on their own,**
    with messages that explain why the change was made.
3.  **Keep your branch up to date by rebasing it, not by merging the main branch into it.**
    On GitHub, the "Update branch" button has an "Update with rebase" option.

## What to expect

*   Maintainers aim to reply within the project's usual response time
    (see [GOVERNANCE.md](GOVERNANCE.md#acknowledging-contributions)).
    If that passes without a reply, an automated message will let you know
    that your contribution is welcome and who the active maintainers are.
*   Review comments are about the change, not about you.
    If the work grows more than you wanted, say so,
    and a maintainer can finish it with credit to you.
*   After a few of your pull requests are merged, you'll be invited to become a member,
    with write access to the repository (see [GOVERNANCE.md](GOVERNANCE.md#inviting-new-members)).

## For maintainers

*   **Be welcoming and patient, and avoid excessive nitpicking.**
    Thank every contribution, including the ones that can't be accepted,
    and explain the reasons kindly.
*   **Aim to provide timely feedback** even if just to warn about expectable availability,
    or ask another maintainer to do so.
*   **Every change should go through a pull request**, including changes by maintainers.
    This lets maintainers experience the same processes as other contributors see, and improve them accordingly.
*   **Don't merge your own pull requests** when another maintainer is available.
    If nobody else reviews within the usual response time, or there is no other maintainer,
    PRs can be merged by the author, though time should still be provided for community feedback.
*   **Rebase pull requests before merging, and merge them with a merge commit.**
    This allows for a clean git history graph that groups the commits of each pull request,
    while avoiding crossing branches caused by interlaced merge commits.
    This is as [semi-linear history](https://www.bitsnbites.eu/a-tidy-linear-git-history/).
*   **An abandoned pull request can be taken over by a maintainer.**
    If the author doesn't respond to messages for over a month,
    and assuming the pull request is still valuable and near completion,
    a maintainer can finish it, either in the same pull request or in a new one,
    reusing the original commits where possible to preserve the author's credit.
*   **Nothing should be closed just for being old.**
    Issues or pull requests should only be closed if they are no longer relevant,
    and ideally only with the author's consent.
    Age alone is not a criterion, nor is "staleness".
