# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Builds the modules of the pwsh-modules repository

  .DESCRIPTION
    Runs the module build of pwsh-modules (.build/Build-Module.ps1) as a pre-release. The source in src/modules_raw is built
    into the 'modules' folder of pwsh-modules, which is in the module path of every session in this workspace.

    Without Name all modules are built. Run it again after a change in the source of a module.

  .PARAMETER Name
    The name(s) of the module(s) to build. Leave it out to build all modules.

  .EXAMPLE
    Build-LocalModule

    Builds all modules

  .EXAMPLE
    Build-LocalModule -Name 'ModuleOne', 'ModuleTwo'

    Builds two modules
#>
function Build-LocalModule {
  [CmdletBinding()]
  [OutputType([System.Void])]
  param (
    [Parameter()]
    [ValidateNotNullOrEmpty()]
    [System.String[]] $Name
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
    $moduleRoot = Join-Path -Path $script:workspaceRoot -ChildPath 'pwsh-modules'
    $buildFile = Join-Path -Path $moduleRoot -ChildPath '.build' -AdditionalChildPath 'Build-Module.ps1'
    $completePath = Join-Path -Path $moduleRoot -ChildPath 'modules' -AdditionalChildPath '.build_complete'

    if (-not (Test-Path -Path $buildFile -PathType Leaf)) {
      Write-Error -Message "The module build [$($buildFile)] is missing, run Initialize-Workspace first" -ErrorAction Stop
    }

    $buildArgs = @{
      PreRelease = $true
    }

    if ($Name) {
      $knownNames = (Get-ChildItem -Path (Join-Path -Path $moduleRoot -ChildPath 'src' -AdditionalChildPath 'modules_raw') -Directory).Name
      $unknownNames = $Name.Where{ $_ -notin $knownNames }
      if ($unknownNames) {
        Write-Error -Message "The module(s) [$($unknownNames -join ', ')] do not exist in pwsh-modules/src/modules_raw" -ErrorAction Stop
      }

      # the build expects the names as one comma separated text
      $buildArgs['ModuleToBuild'] = $Name -join ','
    } else {
      # a full build which fails halfway is detected by Initialize-Workspace, because this marker is missing
      Remove-Item -Path $completePath -Force -ErrorAction SilentlyContinue
    }

    & $buildFile @buildArgs > $null

    if (-not $Name) {
      Set-Content -Path $completePath -Value 'The last full build of Build-LocalModule completed' -Encoding 'utf8NoBOM'
    }

    Add-WorkspaceModulePath -WorkspaceRoot $script:workspaceRoot
    Write-Information -MessageData 'The modules are built'
  }
}
