# waldyrious/.github

Shared files for my GitHub repositories,
establishing a baseline, highly collaborative setup
that each project can adapt to its needs.

## Contents

*   `CONTRIBUTING.md` and `FUNDING.yml`: [default community health files][defaults],
    which GitHub shows for every repository of mine that doesn't have its own.
*   `GOVERNANCE.md`: how the projects are run.
    GitHub doesn't support it as a default file,
    so the default `CONTRIBUTING.md` links to it.
*   `actions/`: [composite actions][composite] for the community automation described in `GOVERNANCE.md`:
    * `acknowledge/` — welcome contributions that haven't had a reply from a maintainer
    * `propose-members/` — propose promotion of regular contributors to project members
    * `require-new-member-consent/` — ensure proposed members approve the PR that adds them

    Each repository calls them from short workflow files (see the template below),
    so changes made here apply to all of them.
*   `renovate-preset.json5`: shared [Renovate][renovate] configuration,
    which repositories extend in their own `.renovaterc.json5`.

The files that each repository needs its own copy of are in the template repository,
[waldyrious/repo-template](https://github.com/waldyrious/repo-template).

## How to use

### Setting up a new repository

The [Repository Settings app][settings-app] and the [Renovate app][renovate-app]
are installed for all my repositories, so they apply to new ones without further setup.

1.  Create the repository from the template,
    on the [web interface](https://github.com/waldyrious/repo-template/generate) or with
    `gh repo create waldyrious/NAME --public --template waldyrious/repo-template`.
2.  Fill in the project's details:
    *   In `LICENSE.md`, replace `<YEAR>` and `<PROJECT-NAME>`.
        The copyright year is the year of first publication, and isn't updated later.
    *   In `README.md`, replace the title, and the example text that follows each HTML comment,
        (which initially describes the template itself), with the project's own content.
3.  Turn on "Allow GitHub Actions to create and approve pull requests",
    under Settings → Actions → General → Workflow permissions,
    so that the `propose-members` workflow can open its pull requests.
    The setting is per repository, and off by default for personal repositories.
    The equivalent command is
    `gh api -X PUT repos/waldyrious/NAME/actions/permissions/workflow -f default_workflow_permissions=read -F can_approve_pull_request_reviews=true`.
4.  Afterwards, whenever a workflow is added with checks that all pull requests must pass,
    its job name should be added to the `contexts:` list in the repo's `.github/settings.yml`.

### Setting up an existing repository

To apply this setup to an _existing_ repository, copy the template's files into it,
and first list everyone who currently has access under `collaborators:` in `.github/settings.yml`:
otherwise, the Settings app would remove any collaborator who isn't listed there.
Also manually check the repository's existing settings and add them to that file,
since the app doesn't import them, and its sync would reset any settings not included in it.

**Note:**
The template assumes the default branch is called `main`
(in the branch protection in `.github/settings.yml`,
and in the `branches:` filter of `.github/workflows/git-history-check.yml`),
so either rename the repository's default branch, or adjust those two files.

[defaults]: https://docs.github.com/en/communities/setting-up-your-project-for-healthy-contributions/creating-a-default-community-health-file
[composite]: https://docs.github.com/en/actions/tutorials/create-actions/create-a-composite-action
[renovate]: https://docs.renovatebot.com
[settings-app]: https://github.com/apps/settings
[renovate-app]: https://github.com/apps/renovate
