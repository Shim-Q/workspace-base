<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Shim-Q/.github/main/profile/logo-dark.svg">
  <img alt="Shim-Q" src="https://raw.githubusercontent.com/Shim-Q/.github/main/profile/logo-light.svg" width="200">
</picture>

# Workspace

One folder with all the repositories of the team, set up the same way for every developer:

- every repository from `.vscode/repositories.json`, cloned next to each other in this folder;
- the shared PowerShell modules of `pwsh-modules`, built and ready to load by name;
- VS Code with the same settings, extensions and code validation for everyone.

Is this the first time your organization uses it? Start at [Copy to another organization](#copy-to-another-organization).

## First time setup

1. Install these tools and open a new PowerShell 7 window. The last three are only for the code validation.

   | Tool | Install |
   | --- | --- |
   | PowerShell 7.4 or later | `winget install -e --id Microsoft.PowerShell` |
   | Git | `winget install -e --id Git.Git` |
   | VS Code | `winget install -e --id Microsoft.VisualStudioCode` |
   | Bicep CLI | `winget install -e --id Microsoft.Bicep` |
   | Pester 6.0.0 or later | `Install-PSResource -Name Pester -Scope CurrentUser` |
   | PSScriptAnalyzer 1.24.0 or later | `Install-PSResource -Name PSScriptAnalyzer -Scope CurrentUser` |

2. Clone this repository and open its folder in PowerShell 7 (`pwsh`).
3. Load the workspace commands in your PowerShell profile, once per computer. They then work in every session which starts in this folder
   or in a folder in it:

   ```powershell
   ./.vscode/workspace_tools/Enable-WorkspaceProfile.ps1
   ```

4. Clone the repositories and build the modules. Git can ask you to sign in, and you fill in your name and email when git does not
   know them yet:

   ```powershell
   Initialize-Workspace
   ```

5. Open the folder in VS Code (`code .`) and install the recommended extensions.

## Daily use

| Command | What it does |
| --- | --- |
| `Initialize-Workspace` | Sets up the workspace or repairs it. Add `-Rebuild` to build all modules again |
| `Get-WorkspaceStatus -Fetch` | Shows the branch, changes and commits to push or pull of every repository |
| `Build-LocalModule` | Builds all modules. Add `-Name <module>` for one |
| `New-LocalModule` | Creates a new, empty module in `pwsh-modules`. Add `-FunctionPrefix <prefix>` to prevent functions with the same name as in another module |
| `Invoke-WorkspaceValidation -Path <file or folder>` | Validates a file, or the whole repository of a folder |

Every command has help, like `Get-Help Initialize-Workspace -Full`. In VS Code, the most used ones are under Terminal > Run Task.

After a change in a module, build it and open a new terminal. PowerShell does not load a module again by itself.

## When something is broken

Run `Initialize-Workspace` again. It clones a missing repository, writes the settings from `code-validation` again and builds the modules when that is
needed. It never pulls, resets or deletes anything in a repository, so your work is safe.

A warning about a folder which is not a git repository, or has another address? Move or remove that folder yourself and run it again.

## Configuration

| File in `.vscode` | Content |
| --- | --- |
| `repositories.json` | The repositories to clone, for the whole team |
| `repositories.local.json` | Your own extra repositories, in the same layout. Create it yourself, it is not in git |
| `module_defaults.json` | The author, company and copyright for new modules |
| `settings.json`, `extensions.json`, `tasks.json` | The shared settings, extensions and tasks of VS Code. Your own preferences go in your user settings |

The repository list has the https address of each repository, from any git host:

```json
{
  "repositories": [
    "https://github.com/my-organization/pwsh-modules.git",
    { "url": "https://github.com/my-organization/code-validation.git", "ref": "v1.1.0" }
  ]
}
```

- `ref` is a branch or tag. Use a tag to give everybody the same version of a repository which you do not change yourself.
- Run `Initialize-Workspace` after a change. It does not switch a repository which is already cloned, but `Get-WorkspaceStatus` shows when it is not
  on its `ref`.
- `pwsh-modules` and `code-validation` must stay in the list, the workspace needs them.

## Good to know

- `Enable-WorkspaceProfile.ps1` adds a short block to your PowerShell profile (`$PROFILE.CurrentUserAllHosts`) and saves the old profile as `.backup`.
  Starting a session never clones, builds or changes anything.
- `bicepconfig.json` and `.vscode/PSScriptAnalyzerSettings.psd1` are copies from `code-validation` and not in git. Change the original.
- Changed the workspace tools? Validate them with `Invoke-WorkspaceValidation -Path ./.vscode/workspace_tools`.

## Copy to another organization

One person does this once. The copies are yours to maintain, nobody commits to the originals.

1. Copy this repository, `code-validation` and `pwsh-modules`, with the same names. On GitHub, choose **Use this template** in each repository. On
   Azure DevOps, choose **Import repository**.
2. Put the new addresses in `.vscode/repositories.json`. Remove the `ref` of `code-validation`, or use a tag which exists in your
   copy. Give `pwsh-modules` no tag as `ref`, because the team changes it.
3. Fill in `.vscode/module_defaults.json`. `New-LocalModule` stops with an error while it has placeholders.
4. Set up the validation of pull requests, see the README of `code-validation`. On GitHub, also change the organization in
   `.github/workflows/code-validation.yml` of this repository and `pwsh-modules`. On Azure DevOps, the `.github` folders are not used.
5. Commit the changes and follow [First time setup](#first-time-setup).

## License

Licensed under the [Apache License 2.0](LICENSE). You may use, change and sell the code. When you pass it on outside your
organization, for example to a client, include `LICENSE` and `NOTICE`, keep the copyright lines in the scripts and state in
every file you changed that you changed it.
