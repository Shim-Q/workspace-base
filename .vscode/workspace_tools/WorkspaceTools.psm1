# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    The tools of the workspace

  .DESCRIPTION
    Loaded in every PowerShell session which starts in the workspace, see README.md in the root of the workspace. Loads the
    functions in the folders 'private' and 'public', exports the public ones and adds the built modules of pwsh-modules to the
    module path.
#>
#Requires -Version 7.4
$script:workspaceRoot = [System.IO.Path]::GetFullPath((Join-Path -Path $PSScriptRoot -ChildPath '..' -AdditionalChildPath '..'))

foreach ($folder in @('private/classes', 'private/functions', 'public/functions')) {
  foreach ($file in (Get-ChildItem -Path (Join-Path -Path $PSScriptRoot -ChildPath $folder) -Filter '*.ps1' -File)) {
    . $file.FullName
  }
}

Add-WorkspaceModulePath -WorkspaceRoot $script:workspaceRoot
Update-FormatData -PrependPath (Join-Path -Path $PSScriptRoot -ChildPath 'WorkspaceTools.format.ps1xml')

$publicFunctions = (Get-ChildItem -Path (Join-Path -Path $PSScriptRoot -ChildPath 'public/functions') -Filter '*.ps1' -File).BaseName
Export-ModuleMember -Function $publicFunctions
