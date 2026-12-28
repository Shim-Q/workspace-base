# Changelog

All notable changes to workspace-base. Add one line under Unreleased in every pull request. On a release, rename Unreleased to the
version and date, and start a new, empty Unreleased section.

Versions follow semantic versioning:

- patch (v1.0.1): a fix;
- minor (v1.1.0): something new, which works with existing setups;
- major (v2.0.0): a change which breaks existing setups.

## Unreleased

## 1.2.0 - 2026-12-28

- The logo in the README is a plain Markdown image, so Azure DevOps does not show the HTML as text.
- A repository in `repositories.json` can have an optional `folder`, the name of the folder to clone it into. Your copies can have
  their own names, and the same repository can be in the list twice, for example for two branches.
- The warnings about a missing `pwsh-modules` or `code-validation` mention `folder`, for a repository which was cloned with another name.

## 1.1.1 - 2026-12-28

- The README is shorter, and starts with the first time setup.
- New workspaces use code-validation v1.1.1, which has clearer messages for failed tests.

## 1.1.0 - 2026-12-25

- `New-LocalModule` has an optional `FunctionPrefix` parameter, which sets the `functionPrefix` of the new module.
- `New-LocalModule` refuses a name which is not PascalCase, like `storagetools`. The code validation already rejected such a module.
- New workspaces use code-validation v1.1.0, which checks the `functionPrefix` of a module.

## 1.0.0 - 2026-12-24

- First version, under the Apache-2.0 license. Copies taken before this release stay under MIT.
