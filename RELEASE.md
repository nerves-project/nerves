<!--
  SPDX-FileCopyrightText: None
  SPDX-License-Identifier: CC0-1.0
-->
# Nerves Release Procedure

* Bump `nerves_system_*` releases first, if needed (e.g. make sure they support
  the intended `nerves` version)
* Create a branch/PR for the Nerves release (e.g. `0.5.x`)
  * Set the release version in `mix.exs`
  * Review commits since previous release and make sure `CHANGELOG.md` is
    accurate
* Obtain review approval from at least one other Nerves team member
* Merge the release PR into `main` (with `--no-ff`) and tag the merge commit
  as `vX.Y.Z`
* After CircleCI checks pass, push the tag. The GitHub Actions `Release` workflow
  publishes the package and documentation to Hex.pm using workload identity,
  then creates a GitHub release with the matching `CHANGELOG.md` section.
  Versions with a prerelease suffix are marked as GitHub prereleases.
* On the `main` branch, bump the revision to the next planned release number
  and append `-dev` (e.g. `0.5.1-dev` or `0.6.0-dev` after a `0.5.0` release)

## Release automation setup

* Create a GitHub environment named `release`, restrict it to release tags, and
  configure any required reviewers.
* In the Hex.pm `nerves` package settings, add a workload identity with repository
  owner `nerves-project`, repository `nerves`, workflow `release.yml`, and
  environment `release`.
* Do not configure `HEX_API_KEY` or other Hex credentials in the workflow.
  `mix hex.publish` obtains a short-lived token using GitHub's OIDC identity.

CircleCI continues to run checks; it does not need publishing credentials.
