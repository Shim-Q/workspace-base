# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Validates code against the guidelines of code-validation

  .DESCRIPTION
    Runs code-validation/Invoke-CodeValidation.ps1 for the repository of the given file or folder. A file is validated on its
    own, a folder validates its whole repository. The validation runs in its own PowerShell process, so this session is not
    affected, and it ends with an error when the validation fails.

    For a file of the workspace itself, the workspace tools in .vscode/workspace_tools are validated.

  .PARAMETER Path
    The file, or a folder in the repository, to validate. Defaults to the current folder.

  .EXAMPLE
    Invoke-WorkspaceValidation -Path ./pwsh-modules/src/modules_raw/StorageTools/Public/Functions/Get-Storage.ps1

    Validates one file

  .EXAMPLE
    Invoke-WorkspaceValidation -Path ./pwsh-modules

    Validates the whole pwsh-modules repository
#>
function Invoke-WorkspaceValidation {
  [CmdletBinding()]
  [OutputType([System.Void])]
  param (
    [Parameter()]
    [ValidateScript({ Test-Path -Path $_ }, ErrorMessage = '[{0}] does not exist')]
    [System.String] $Path = $PWD.Path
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
  }

  process {
    $validationScript = Join-Path -Path $script:workspaceRoot -ChildPath 'code-validation' -AdditionalChildPath 'Invoke-CodeValidation.ps1'
    if (-not (Test-Path -Path $validationScript -PathType Leaf)) {
      Write-Error -Message "The code validation [$($validationScript)] is missing, run Initialize-Workspace first" -ErrorAction Stop
    }

    $item = Get-Item -Path $Path
    $folder = $item.PSIsContainer ? $item.FullName : $item.DirectoryName
    $repositoryRoot = Invoke-WorkspaceGit -ArgumentList @('rev-parse', '--show-toplevel') -Path $folder -IgnoreExitCode

    if (-not $repositoryRoot) {
      Write-Error -Message "[$($item.FullName)] is not in a git repository" -ErrorAction Stop
    }

    $validationPath = [System.IO.Path]::GetFullPath($repositoryRoot)
    if ($validationPath -eq [System.IO.Path]::GetFullPath($script:workspaceRoot)) {
      # the root of the workspace holds the other repositories, so only the workspace tools are validated
      $validationPath = Join-Path -Path $validationPath -ChildPath '.vscode' -AdditionalChildPath 'workspace_tools'
    }

    $validationArgs = @('-NoProfile', '-File', $validationScript, '-ValidationPath', $validationPath)
    if ((-not $item.PSIsContainer) -and $item.FullName.StartsWith($validationPath, [System.StringComparison]::OrdinalIgnoreCase)) {
      $validationArgs += @('-Path', $item.FullName)
    }

    $pwshPath = (Get-Process -Id $PID).Path
    & $pwshPath @validationArgs

    if ($LASTEXITCODE -ne 0) {
      Write-Error -Message "The validation of [$($validationPath)] found problems, see the results above" -ErrorAction Stop
    }
  }
}
