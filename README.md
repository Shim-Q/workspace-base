<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Shim-Q/.github/main/profile/logo-dark.svg">
  <img alt="Shim-Q" src="https://raw.githubusercontent.com/Shim-Q/.github/main/profile/logo-light.svg" width="200">
</picture>

# Workspace

One folder with all the repositories of the team, set up the same way for every developer. After the first setup you have:

- every repository from the list in `.vscode/repositories.json`, cloned next to each other in this folder;
- the shared PowerShell modules of `pwsh-modules`, built and ready to load by name;
- VS Code with the same editor settings, extensions and code validation as the rest of the team.

## Adopt in your organization

This repository, code-validation and pwsh-modules are a starting point. You copy all three to your own organization once and
maintain them there; nobody commits to the originals. One person does this for the team. Everybody else starts at
"What you need".

1. Copy the three repositories to your organization, with the same names:
   - on GitHub: open each repository and use **Use this template** > **Create a new repository**;
   - on Azure DevOps: Repos > **Import repository**, with the https address of each repository on GitHub.
2. In your copy of this repository, put the addresses of your own copies in `.vscode/repositories.json`. Keep the `ref` of
   code-validation when you tag your own versions of it, or remove it to use the default branch. Leave pwsh-modules without a
   `ref`: the team adds its modules there, so it has to stay on a branch.
3. Fill in `.vscode/module_defaults.json` with the author, company and copyright of your team. `New-LocalModule` stops with an
   error as long as these are placeholders.
4. Set up the validation of pull requests:
   - on GitHub: in the `.github/workflows/code-validation.yml` of your copies of this repository and pwsh-modules, replace
     `Shim-Q` with your organization. Then make the check `validate / validate` (and `validate` in code-validation) required
     in the branch protection of `main`. See "Use it on GitHub" in the README.md of code-validation.
   - on Azure DevOps: the `.github` folders are not used and can be removed. Set up the pipeline of code-validation as pull
     request gate, see "Use it as pull request gate in Azure DevOps" in the README.md of code-validation. Check 'Protect access
     to repositories in YAML pipelines' in the organization settings as well as in the project settings: when it is on in the
     organization, that wins over the project.
5. Commit these changes in your copies, then follow "First time setup" below.

## What you need

Install these first. Start a new PowerShell window after installing, so the new commands are found.

| Tool | Install |
| --- | --- |
| PowerShell 7.4 or later | `winget install -e --id Microsoft.PowerShell` |
| Git | `winget install -e --id Git.Git` |
| VS Code | `winget install -e --id Microsoft.VisualStudioCode` |
| Bicep CLI | `winget install -e --id Microsoft.Bicep` |
| Pester 6.0.0 or later | `Install-PSResource -Name Pester -Scope CurrentUser` |
| PSScriptAnalyzer 1.24.0 or later | `Install-PSResource -Name PSScriptAnalyzer -Scope CurrentUser` |

Pester, PSScriptAnalyzer and the Bicep CLI are only needed for the code validation. `Initialize-Workspace` checks all of them and
tells you what is missing.

## First time setup

1. Clone this repository and open PowerShell 7 (`pwsh`) in its folder.

2. Load the workspace tools in your PowerShell profile. You only do this once per computer:

   ```powershell
   ./.vscode/workspace_tools/Enable-WorkspaceProfile.ps1
   ```

   From now on, every PowerShell session which starts in this folder, or in a folder in it, has the workspace commands. This
   works in the PowerShell console and in the terminal of VS Code.

3. Set up the workspace:

   ```powershell
   Initialize-Workspace
   ```

   This clones the repositories, asks for your name and email for git when git does not know them yet, and builds the modules.

4. Open this folder in VS Code (`code .`). Install the recommended extensions when VS Code asks for it, or find them under
   Extensions with the filter `@recommended`.

## Daily use

| Command | What it does |
| --- | --- |
| `Initialize-Workspace` | Sets up the workspace or repairs it, see below |
| `Initialize-Workspace -Rebuild` | The same, and builds all modules again |
| `Get-WorkspaceStatus -Fetch` | Shows the branch, changes and commits to push or pull of every repository |
| `Build-LocalModule` | Builds all modules of pwsh-modules |
| `Build-LocalModule -Name 'ModuleOne', 'ModuleTwo'` | Builds only these modules |
| `New-LocalModule -Name 'StorageTools' -Description '...'` | Creates a new, empty module in pwsh-modules |
| `Invoke-WorkspaceValidation -Path <file>` | Validates one file against the coding guidelines |
| `Invoke-WorkspaceValidation -Path <folder>` | Validates the whole repository of that folder |

Every command has help, for example `Get-Help Initialize-Workspace -Full`.

After a change in the source of a module, build it again with `Build-LocalModule -Name <module>`. The built modules are in
`pwsh-modules/modules`, which is in the module path of every session in this workspace, so `Import-Module -Name <module>` finds
them. Open a new terminal when a module was already loaded, because PowerShell does not load a module again by itself.

### In VS Code

Under Terminal > Run Task:

- **Validate current file**: validates the file which is open.
- **Validate repository of current file**: validates the whole repository of the file which is open.
- **Initialize workspace**, **Show workspace status** and **Build all modules**: the same as the commands above.

While you type, VS Code already shows the findings of the PowerShell rules of code-validation. Run `Initialize-Workspace` once
first, because it writes the settings VS Code needs for that.

## When something is broken

Run `Initialize-Workspace` again. It is safe to run as often as you like, every step only does something when it is needed:

- A missing repository, for example a deleted `code-validation` folder, is cloned again.
- `bicepconfig.json` and `.vscode/PSScriptAnalyzerSettings.psd1` are written again from code-validation.
- The modules are built again when the last full build failed or the build output is gone.

It never pulls, resets or deletes anything in a repository, so your work is safe. A repository folder which is not a git
repository, or which comes from another address, gets a warning; move or remove that folder yourself and run it again.

## The new module

`New-LocalModule` creates the source of a module in `pwsh-modules/src/modules_raw`, in the layout the build and the code
validation expect:

```text
StorageTools/
  StorageTools.json     version, author, company, copyright and description
  Public/Functions/     the functions a user of the module calls, one function per file
  Private/Functions/    internal functions
  Private/Classes/      classes and enums
```

The author, company and copyright come from `.vscode/module_defaults.json`. Fill that file in once for the team. The rules for
the code in a module are in `code-validation/docs/powershell.md`.

A function in your module can have the same name as a function in another module, for example one of Microsoft, and PowerShell can
then run the wrong one without a warning. Give the module a prefix to prevent this:

```powershell
New-LocalModule -Name 'StorageTools' -Description 'Functions to manage storage accounts' -FunctionPrefix 'Xyz'
```

The prefix is saved as `functionPrefix` in `StorageTools.json`. Every function in the module then starts its noun with it, like
`Get-XyzReport`, and the code validation checks this.

## Configuration

| File | Content |
| --- | --- |
| `.vscode/repositories.json` | The repositories to clone, shared by the team |
| `.vscode/repositories.local.json` | Your own extra repositories, optional and not in git |
| `.vscode/module_defaults.json` | Author, company and copyright for new modules |
| `.vscode/settings.json` | The shared VS Code settings |
| `.vscode/extensions.json` | The recommended VS Code extensions |
| `.vscode/tasks.json` | The VS Code tasks |

### The repository list

`repositories.json` is a list of the https addresses to clone, from any git host, like GitHub or Azure DevOps. Copy the address
from the Clone button of the repository. The folder of a repository is the last part of its address without `.git`.

```json
{
  "repositories": [
    "https://github.com/my-organization/pwsh-modules.git",
    { "url": "https://github.com/my-organization/code-validation.git", "ref": "v1.0.0" },
    "https://dev.azure.com/my-organization/My%20Project/_git/another-repository"
  ]
}
```

- An address on its own clones the default branch.
- An address with a `ref` clones that branch or tag instead. A tag fixes the repository at that version, so everybody works with
  the same version, for example of the code validation. Only use a tag for a repository you do not change yourself, because
  on a tag you are not on a branch.

Run `Initialize-Workspace` after a change to clone the new repositories. A repository which is already cloned is never switched
to another branch or tag; `Get-WorkspaceStatus` tells you when it is not on its `ref`. `pwsh-modules` and `code-validation` are
needed by the workspace itself; leave them in the list. An address with a name between `<` and `>` is a placeholder and is
skipped with a warning until you fill it in.

### Your own extra repositories

Repositories which only you need go in `.vscode/repositories.local.json`, in the same layout as `repositories.json`. Create the
file yourself. It is not in git, so the rest of the team does not get these repositories. `Initialize-Workspace` and
`Get-WorkspaceStatus` read both files.

Your own VS Code preferences go in your user settings of VS Code, not in `.vscode/settings.json`.

## How it works

```text
.vscode/
  workspace_tools/
    Enable-WorkspaceProfile.ps1   adds the loader to your PowerShell profile
    WorkspaceTools.psm1           the module with the workspace commands
    public/functions/             the commands
    private/                      internal functions and classes
  repositories.json
  repositories.local.json         optional, your own extra repositories
  module_defaults.json
  settings.json, extensions.json, tasks.json
<repository>/                     every cloned repository, ignored by git in this repository
```

- `Enable-WorkspaceProfile.ps1` adds a short block to your PowerShell profile (`$PROFILE.CurrentUserAllHosts`), between
  `#region: Load workspace tools` and `#endregion: Load workspace tools`. At the start of a session it looks for
  `.vscode/workspace_tools/WorkspaceTools.psm1` in the current folder and the folders above it, and loads it. Running the script
  again replaces the block; a copy of your previous profile is saved as `.backup`.
- Loading the module adds `pwsh-modules/modules` to the module path of the session. Nothing is cloned, built or changed at the
  start of a session; only the commands do that.
- The repositories are cloned over https with your own git credentials. Git asks you to sign in the first time, once per git host,
  like GitHub or Azure DevOps. Git for Windows comes with Git Credential Manager, which opens the sign-in page in your browser.
- `bicepconfig.json` and `.vscode/PSScriptAnalyzerSettings.psd1` are copies of files in code-validation and are not in git. Bicep
  only finds `bicepconfig.json` in the folder of a file or a folder above it. The script analyzer settings get the full path of
  the custom rules, which is different on every computer.

## Changing the workspace tools

The workspace tools follow the same guidelines as the other repositories. Validate them after a change:

```powershell
Invoke-WorkspaceValidation -Path ./.vscode/workspace_tools
```

A pull request to `main` on GitHub runs the same validation of the workspace tools, with `.github/workflows/code-validation.yml`.
It calls the shared workflow of code-validation; see "Use it on GitHub" in its README.md.

## License

Licensed under the [Apache License 2.0](LICENSE). You may use, change and sell the code. When you pass it on outside your
organization, for example to a client, include `LICENSE` and `NOTICE`, keep the copyright lines in the scripts and state in
every file you changed that you changed it.
