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

    Each repository calls them from short workflow files,
    so changes made here apply to all of them.
*   `renovate-preset.json5`: shared [Renovate][renovate] configuration,
    which repositories extend in their own `.renovaterc.json5`.

[defaults]: https://docs.github.com/en/communities/setting-up-your-project-for-healthy-contributions/creating-a-default-community-health-file
[composite]: https://docs.github.com/en/actions/tutorials/create-actions/create-a-composite-action
[renovate]: https://docs.renovatebot.com
