# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Clones a repository of the workspace when it is missing

  .DESCRIPTION
    Clones the repository into a folder with its name in the root of the workspace when that folder is missing or empty, at its
    branch or tag when the repository list gives one. An existing folder is checked: it has to be a git repository with the
    expected origin. Nothing in an existing repository is changed, also not the branch, so local work is never lost. A problem
    is reported as a warning, so the other repositories are still processed.

    Returns the folder of the repository when it is present and correct.

  .PARAMETER Repository
    The repository to clone or check

  .PARAMETER WorkspaceRoot
    The root folder of the workspace
#>
function Sync-WorkspaceRepository {
  [CmdletBinding()]
  [OutputType([System.String])]
  param (
    [Parameter(Mandatory)]
    [ValidateNotNull()]
    [WorkspaceRepository] $Repository,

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
    $repositoryPath = Join-Path -Path $WorkspaceRoot -ChildPath $Repository.Name
    $isEmpty = (-not (Test-Path -Path $repositoryPath)) -or
    ((Test-Path -Path $repositoryPath -PathType Container) -and (-not (Get-ChildItem -Path $repositoryPath -Force)))

    if ($isEmpty) {
      # a branch or tag in the list is checked out instead of the default branch, a tag gives a detached HEAD
      $gitArgs = [System.Collections.Generic.List[System.String]]::new([System.String[]] @('clone'))
      if ($Repository.Ref) {
        Write-Information -MessageData "Cloning [$($Repository.Name)] from [$($Repository.Uri.AbsoluteUri)] at [$($Repository.Ref)]"
        $gitArgs.AddRange([System.String[]] @('--branch', $Repository.Ref))
      } else {
        Write-Information -MessageData "Cloning [$($Repository.Name)] from [$($Repository.Uri.AbsoluteUri)]"
      }

      $gitArgs.AddRange([System.String[]] @('--', $Repository.Uri.AbsoluteUri, $repositoryPath))
      $cloneArgs = @{
        ArgumentList = $gitArgs.ToArray()
        Path         = $WorkspaceRoot
      }

      Invoke-WorkspaceGit @cloneArgs > $null
    }

    # an existing folder has to be the root of its own repository, not a folder in the workspace repository
    $gitRoot = Invoke-WorkspaceGit -ArgumentList @('rev-parse', '--show-toplevel') -Path $repositoryPath -IgnoreExitCode
    if ((-not $gitRoot) -or ([System.IO.Path]::GetFullPath($gitRoot) -ne [System.IO.Path]::GetFullPath($repositoryPath))) {
      Write-Warning -Message "The folder [$($repositoryPath)] is not a git repository. Move or remove the folder and run Initialize-Workspace again"
      return
    }

    # credentials in the address and a '.git' at the end do not matter, only the host and the path are compared
    $origin = Invoke-WorkspaceGit -ArgumentList @('config', '--get', 'remote.origin.url') -Path $repositoryPath -IgnoreExitCode
    $originUri = $null
    $originPath = $null
    if ([System.Uri]::TryCreate("$($origin)", [System.UriKind]::Absolute, [ref] $originUri)) {
      $originPath = [System.Uri]::UnescapeDataString($originUri.AbsolutePath).TrimEnd('/') -replace '\.git$'
    }

    $expectedPath = [System.Uri]::UnescapeDataString($Repository.Uri.AbsolutePath).TrimEnd('/') -replace '\.git$'
    $isExpected = ($originUri.Host -eq $Repository.Uri.Host) -and ($originPath -eq $expectedPath)

    if (-not $isExpected) {
      Write-Warning -Message "The repository [$($repositoryPath)] has origin [$($origin)] instead of [$($Repository.Uri.AbsoluteUri)], it was not changed"
      return
    }

    $repositoryPath
  }
}
