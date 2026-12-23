# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Adds the built modules of pwsh-modules to the module path

  .DESCRIPTION
    Adds the 'modules' folder of the pwsh-modules repository to PSModulePath of this session, so the built modules can be loaded
    by name. Nothing happens when the modules are not built yet or the folder is already in the path.

  .PARAMETER WorkspaceRoot
    The root folder of the workspace
#>
function Add-WorkspaceModulePath {
  [CmdletBinding()]
  [OutputType([System.Void])]
  param (
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [System.String] $WorkspaceRoot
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
    $modulePath = Join-Path -Path $WorkspaceRoot -ChildPath 'pwsh-modules' -AdditionalChildPath 'modules'
    $paths = $ENV:PSModulePath -split [System.IO.Path]::PathSeparator

    if ((Test-Path -Path $modulePath -PathType Container) -and ($paths -notcontains $modulePath)) {
      Write-Verbose -Message "Adding [$($modulePath)] to the module path"
      $ENV:PSModulePath = $ENV:PSModulePath + [System.IO.Path]::PathSeparator + $modulePath
    }
  }
}
