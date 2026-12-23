# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Checks the tools the workspace needs

  .DESCRIPTION
    Checks git, the PowerShell modules Pester and PSScriptAnalyzer and the Bicep CLI. Git is needed for everything, so a missing
    git is an error. The others are needed for the code validation; for each missing tool a warning tells how to install it.
    Nothing is installed automatically.

    Returns true when all tools are present.
#>
function Test-WorkspacePrerequisite {
  [CmdletBinding()]
  [OutputType([System.Boolean])]
  param ()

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
    if (-not (Get-Command -Name 'git' -CommandType Application -ErrorAction SilentlyContinue)) {
      Write-Error -Message 'Git is not installed, install it from https://git-scm.com and start a new PowerShell session' -ErrorAction Stop
    }

    $isComplete = $true
    $modules = @(
      @{ Install = 'Install-PSResource -Name Pester -Scope CurrentUser'; MinimumVersion = '6.0.0'; Name = 'Pester' }
      @{ Install = 'Install-PSResource -Name PSScriptAnalyzer -Scope CurrentUser'; MinimumVersion = '1.24.0'; Name = 'PSScriptAnalyzer' }
    )

    foreach ($module in $modules) {
      $available = Get-Module -Name $module.Name -ListAvailable |
        Where-Object -Property 'Version' -GE -Value ([System.Version] $module.MinimumVersion)

      if (-not $available) {
        Write-Warning -Message "The module [$($module.Name)] version [$($module.MinimumVersion)] or later is missing, install it with [$($module.Install)]"
        $isComplete = $false
      }
    }

    if (-not (Get-Command -Name 'bicep' -ErrorAction SilentlyContinue)) {
      Write-Warning -Message 'The Bicep CLI is missing, install it with: winget install -e --id Microsoft.Bicep'
      $isComplete = $false
    }

    $isComplete
  }
}
