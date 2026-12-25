# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Creates a new module in pwsh-modules

  .DESCRIPTION
    Creates the source of a new module in pwsh-modules/src/modules_raw, in the layout the module build and the code validation
    expect:

      <Name>/
        <Name>.json            module information, from .vscode/module_defaults.json and the description
        Public/Functions/      the functions a user of the module calls
        Private/Functions/     internal functions
        Private/Classes/       classes and enums

    Every folder gets a placeholder.txt, so it is kept in git while it is still empty. Remove it when you add the first file.
    Build the module with Build-LocalModule -Name <Name>.

  .PARAMETER Description
    A short description of the module

  .PARAMETER FunctionPrefix
    The prefix for the noun of every function in the module, in PascalCase like 'Xyz' for 'Get-XyzReport'. It prevents that a
    function has the same name as a function of another module. The prefix is saved in the module information and checked by
    the code validation.

  .PARAMETER Name
    The name of the module, in PascalCase like 'StorageTools'

  .EXAMPLE
    New-LocalModule -Name 'StorageTools' -Description 'Functions to manage storage accounts'

  .EXAMPLE
    New-LocalModule -Name 'StorageTools' -Description 'Functions to manage storage accounts' -FunctionPrefix 'Xyz'
#>
function New-LocalModule {
  [CmdletBinding(SupportsShouldProcess)]
  [OutputType([System.Void])]
  param (
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [System.String] $Description,

    [Parameter()]
    [ValidatePattern('^([A-Z][a-z0-9]+)+$', ErrorMessage = '[{0}] is not a PascalCase prefix, like Xyz', Options = 'None')]
    [System.String] $FunctionPrefix,

    [Parameter(Mandatory)]
    [ValidatePattern('^([A-Z][a-z0-9]+)+$', ErrorMessage = '[{0}] is not a PascalCase name, like StorageTools', Options = 'None')]
    [System.String] $Name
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
    $defaultsPath = Join-Path -Path $script:workspaceRoot -ChildPath '.vscode' -AdditionalChildPath 'module_defaults.json'
    $defaults = Get-Content -Path $defaultsPath -Raw | ConvertFrom-Json -AsHashtable
    $placeholders = @('author', 'companyName', 'copyright').Where{ (-not $defaults[$_]) -or ($defaults[$_] -match '^<.*>$') }

    if ($placeholders) {
      Write-Error -Message "Fill in [$($placeholders -join ', ')] in [$($defaultsPath)] first" -ErrorAction Stop
    }

    $sourceRoot = Join-Path -Path $script:workspaceRoot -ChildPath 'pwsh-modules' -AdditionalChildPath 'src', 'modules_raw'
    if (-not (Test-Path -Path $sourceRoot -PathType Container)) {
      Write-Error -Message "The folder [$($sourceRoot)] is missing, run Initialize-Workspace first" -ErrorAction Stop
    }

    $modulePath = Join-Path -Path $sourceRoot -ChildPath $Name
    if (Test-Path -Path $modulePath) {
      Write-Error -Message "The module [$($Name)] already exists in [$($modulePath)]" -ErrorAction Stop
    }

    if (-not $PSCmdlet.ShouldProcess($modulePath, 'Create module')) {
      return
    }

    foreach ($folder in @('Public/Functions', 'Private/Functions', 'Private/Classes')) {
      $folderPath = Join-Path -Path $modulePath -ChildPath $folder
      New-Item -Path $folderPath -ItemType 'Directory' -Force > $null
      $placeholderArgs = @{
        Encoding = 'utf8NoBOM'
        Path     = Join-Path -Path $folderPath -ChildPath 'placeholder.txt'
        Value    = 'Keeps this folder in git, remove it when you add a file.'
      }

      Set-Content @placeholderArgs
    }

    $moduleInfo = [ordered]@{
      majorVersion = 1
      author       = $defaults['author']
      companyName  = $defaults['companyName']
      copyright    = $defaults['copyright']
      description  = $Description
      releaseNotes = @('Initial release')
    }

    if ($FunctionPrefix) {
      $moduleInfo['functionPrefix'] = $FunctionPrefix
    }

    $moduleInfo | ConvertTo-Json | Set-Content -Path (Join-Path -Path $modulePath -ChildPath "$($Name).json") -Encoding 'utf8NoBOM'
    Write-Information -MessageData "Created the module [$($Name)] in [$($modulePath)], build it with [Build-LocalModule -Name $($Name)]" -InformationAction 'Continue'
  }
}
