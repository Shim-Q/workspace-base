# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Loads the workspace tools in every PowerShell session which starts in a workspace

  .DESCRIPTION
    Run it once on your machine. It adds a small block of code to your personal PowerShell profile (CurrentUserAllHosts, so both
    the PowerShell console and VS Code use it). When PowerShell starts in a workspace, or in a folder in it, that code loads the
    workspace tools of .vscode/workspace_tools. In any other folder it does nothing.

    The block is placed between '#region: Load workspace tools' and '#endregion: Load workspace tools'. Running the script again
    replaces the block, the rest of your profile stays as it is. A copy of the previous profile is saved next to it with the
    extension '.backup'.

    The tools are also loaded in the current session right away.

  .EXAMPLE
    ./.vscode/workspace_tools/Enable-WorkspaceProfile.ps1
#>
#Requires -Version 7.4
[CmdletBinding(SupportsShouldProcess)]
[OutputType([System.Void])]
param ()

begin {
  $ErrorActionPreference = 'Stop'
  $InformationPreference = 'Continue'
}

process {
  $profilePath = $PROFILE.CurrentUserAllHosts

  # the code below is written into the profile as text, it runs at the start of every session
  $loader = @'
#region: Load workspace tools
# loads the tools of a workspace when PowerShell starts in it, added by Enable-WorkspaceProfile.ps1 of the workspace
if ($PWD.Provider.Name -eq 'FileSystem') {
  $workspaceFolder = [System.IO.DirectoryInfo]::new($PWD.Path)
  while ($workspaceFolder) {
    $workspaceTools = Join-Path -Path $workspaceFolder.FullName -ChildPath '.vscode/workspace_tools/WorkspaceTools.psm1'
    if (Test-Path -Path $workspaceTools -PathType Leaf) {
      Import-Module -Name $workspaceTools -Global
      break
    }

    $workspaceFolder = $workspaceFolder.Parent
  }

  Remove-Variable -Name 'workspaceFolder', 'workspaceTools' -ErrorAction SilentlyContinue
}
#endregion: Load workspace tools
'@

  $content = (Test-Path -Path $profilePath -PathType Leaf) ? (Get-Content -Path $profilePath -Raw) : ''
  $content = "$($content)" -replace '(?s)\r?\n?#region: Load workspace tools.*?#endregion: Load workspace tools\r?\n?', [System.Environment]::NewLine
  $newContent = "$($content.TrimEnd())$([System.Environment]::NewLine)$([System.Environment]::NewLine)$($loader)$([System.Environment]::NewLine)".TrimStart()

  if ($PSCmdlet.ShouldProcess($profilePath, 'Add the loader of the workspace tools')) {
    if (Test-Path -Path $profilePath -PathType Leaf) {
      Copy-Item -Path $profilePath -Destination "$($profilePath).backup" -Force
    } else {
      New-Item -Path (Split-Path -Path $profilePath -Parent) -ItemType 'Directory' -Force > $null
    }

    Set-Content -Path $profilePath -Value $newContent -Encoding 'utf8NoBOM' -NoNewline
    Write-Information -MessageData "Added the loader of the workspace tools to [$($profilePath)]"

    Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath 'WorkspaceTools.psm1') -Global -Force
    Write-Information -MessageData 'The workspace tools are loaded. Next step: Initialize-Workspace'
  }
}
