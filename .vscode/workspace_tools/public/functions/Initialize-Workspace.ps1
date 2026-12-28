# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Sets up the workspace, or repairs it

  .DESCRIPTION
    Run it after cloning the workspace, and again whenever something is missing or broken. Every step only does something when
    it is needed, so it is safe to run as often as you like:

      1. Checks the tools: git, Pester, PSScriptAnalyzer and the Bicep CLI.
      2. Clones every repository in .vscode/repositories.json and .vscode/repositories.local.json which is missing. An existing
         repository is only checked, it is never pulled, reset or deleted.
      3. Asks for your git name and email when git does not know them yet.
      4. Restores bicepconfig.json and the script analyzer settings from code-validation.
      5. Builds the modules of pwsh-modules when they are not built yet, or when the last full build failed.

  .PARAMETER GitEmail
    The email address for your git commits. Leave it out to keep the current one, or to be asked when there is none.

  .PARAMETER GitName
    The name for your git commits. Leave it out to keep the current one, or to be asked when there is none.

  .PARAMETER Rebuild
    Builds all modules, also when they are already built

  .EXAMPLE
    Initialize-Workspace

    Sets up or repairs the workspace

  .EXAMPLE
    Initialize-Workspace -Rebuild

    Sets up or repairs the workspace and builds all modules again
#>
function Initialize-Workspace {
  [CmdletBinding()]
  [OutputType([System.Void])]
  param (
    [Parameter()]
    [ValidateNotNullOrEmpty()]
    [System.String] $GitEmail,

    [Parameter()]
    [ValidateNotNullOrEmpty()]
    [System.String] $GitName,

    [Parameter()]
    [System.Management.Automation.SwitchParameter] $Rebuild
  )

  begin {
    @('Confirm', 'WhatIf', 'Verbose', 'Debug', 'Information').ForEach{
      $variableName = "$($_)Preference"
      if (-not $PSBoundParameters.ContainsKey($_)) {
        $variableArgs = @{
          Confirm = $false
          Force   = $true
          Name    = $variableName
          Value   = $PSCmdlet.SessionState.PSVariable.GetValue($variableName)
          WhatIf  = $false
        }

        Set-Variable @variableArgs
      }
    }

    if (-not $PSBoundParameters.ContainsKey('InformationAction')) {
      $InformationPreference = 'Continue'
    }

    $ErrorActionPreference = 'Stop'
  }

  process {
    # every warning is collected, so the summary at the end can point to them
    $initializeWarnings = [System.Collections.ArrayList]::new()

    #region: tools
    Write-Information -MessageData 'Checking the tools'
    Test-WorkspacePrerequisite -WarningVariable '+initializeWarnings' > $null
    #endregion: tools

    #region: repositories
    $repositoryPaths = [System.Collections.Generic.List[System.String]]::new()
    foreach ($repository in (Get-WorkspaceRepository -WorkspaceRoot $script:workspaceRoot -WarningVariable '+initializeWarnings')) {
      $repositoryPath = Sync-WorkspaceRepository -Repository $repository -WorkspaceRoot $script:workspaceRoot -WarningVariable '+initializeWarnings'
      if ($repositoryPath) {
        $repositoryPaths.Add($repositoryPath)
      }
    }

    # the workspace itself also gets the identity, when it is a git repository
    if (Invoke-WorkspaceGit -ArgumentList @('rev-parse', '--show-toplevel') -Path $script:workspaceRoot -IgnoreExitCode) {
      $repositoryPaths.Insert(0, $script:workspaceRoot)
    }

    if ($repositoryPaths.Count -gt 0) {
      $identityArgs = @{
        GitEmail = $GitEmail
        GitName  = $GitName
        Path     = $repositoryPaths.ToArray()
      }

      Set-WorkspaceGitIdentity @identityArgs
    }
    #endregion: repositories

    Sync-WorkspaceValidationFile -WorkspaceRoot $script:workspaceRoot -WarningVariable '+initializeWarnings'

    #region: modules
    $moduleRoot = Join-Path -Path $script:workspaceRoot -ChildPath 'pwsh-modules'
    $completePath = Join-Path -Path $moduleRoot -ChildPath 'modules' -AdditionalChildPath '.build_complete'

    if (-not (Test-Path -Path $moduleRoot -PathType Container)) {
      $message = "The modules are not built, [$($moduleRoot)] is missing. Add it to repositories.json, with 'folder' when the repository has another name than pwsh-modules"
      Write-Warning -Message $message -WarningVariable '+initializeWarnings'
    } elseif ($Rebuild -or (-not (Test-Path -Path $completePath -PathType Leaf))) {
      Build-LocalModule
    } else {
      Write-Information -MessageData 'The modules are already built, use -Rebuild to build them again'
    }
    #endregion: modules

    Add-WorkspaceModulePath -WorkspaceRoot $script:workspaceRoot

    if ($initializeWarnings.Count -gt 0) {
      Write-Warning -Message "The workspace is initialized with [$($initializeWarnings.Count)] warning(s), solve them and run Initialize-Workspace again"
    } else {
      Write-Information -MessageData 'The workspace is ready'
    }
  }
}
