# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Shows the state of every repository of the workspace

  .DESCRIPTION
    Checks every repository in the repository lists and shows per repository:

      - Branch:  the current branch, or the tag when a tag is checked out
      - Changes: the number of changed and new files which are not committed
      - Ahead:   the number of commits which are not pushed yet
      - Behind:  the number of commits on the remote which are not pulled yet
      - Note:    what needs attention, like a missing repository or a repository which is not on its branch or tag

    Ahead and behind are compared with what git knew at the last fetch, add -Fetch to fetch first. Nothing is pulled, pushed or
    changed, so it is safe to run at any time.

  .PARAMETER Fetch
    Fetches every repository first, so ahead and behind are up to date

  .EXAMPLE
    Get-WorkspaceStatus

    Shows the state of every repository

  .EXAMPLE
    Get-WorkspaceStatus -Fetch

    Fetches every repository first and then shows the state
#>
function Get-WorkspaceStatus {
  [CmdletBinding()]
  [OutputType([WorkspaceRepositoryStatus[]])]
  param (
    [Parameter()]
    [System.Management.Automation.SwitchParameter] $Fetch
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
    foreach ($repository in (Get-WorkspaceRepository -WorkspaceRoot $script:workspaceRoot)) {
      $status = [WorkspaceRepositoryStatus]::new()
      $status.Name = $repository.Name
      $status.Ref = $repository.Ref

      $repositoryPath = Join-Path -Path $script:workspaceRoot -ChildPath $repository.Name
      if (-not (Test-Path -Path (Join-Path -Path $repositoryPath -ChildPath '.git'))) {
        $status.Note = 'Missing, run Initialize-Workspace'
        $status
        continue
      }

      $notes = [System.Collections.Generic.List[System.String]]::new()
      if ($Fetch) {
        try {
          Invoke-WorkspaceGit -ArgumentList @('fetch', '--quiet', '--tags') -Path $repositoryPath > $null
        } catch {
          $notes.Add('Fetch failed')
        }
      }

      #region: branch or tag
      $branch = Invoke-WorkspaceGit -ArgumentList @('branch', '--show-current') -Path $repositoryPath -IgnoreExitCode
      $tag = Invoke-WorkspaceGit -ArgumentList @('describe', '--tags', '--exact-match') -Path $repositoryPath -IgnoreExitCode
      if ($branch) {
        $status.Branch = "$($branch)"
      } elseif ($tag) {
        $status.Branch = "tag $($tag)"
      } else {
        $status.Branch = 'no branch'
      }

      if ($repository.Ref) {
        # the ref in the list can be a branch or a tag, git knows which one it is
        $tagCheckArgs = @{
          ArgumentList   = @('rev-parse', '--verify', '--quiet', "refs/tags/$($repository.Ref)^{commit}")
          IgnoreExitCode = $true
          Path           = $repositoryPath
        }

        $tagCommit = Invoke-WorkspaceGit @tagCheckArgs
        $isTag = [System.Boolean] $tagCommit
        $headCommit = Invoke-WorkspaceGit -ArgumentList @('rev-parse', 'HEAD') -Path $repositoryPath -IgnoreExitCode
        if ($isTag -and ("$($headCommit)" -ne "$($tagCommit)")) {
          $notes.Add("Not on tag [$($repository.Ref)]")
        } elseif ((-not $isTag) -and ("$($branch)" -ne $repository.Ref)) {
          $notes.Add("Not on branch [$($repository.Ref)]")
        }
      }
      #endregion: branch or tag

      #region: changes
      $changes = Invoke-WorkspaceGit -ArgumentList @('status', '--porcelain') -Path $repositoryPath -IgnoreExitCode
      $status.Changes = @($changes).Where{ $_ }.Count
      #endregion: changes

      #region: ahead and behind
      # only a branch with an upstream branch can be ahead or behind
      if ($branch) {
        $counts = Invoke-WorkspaceGit -ArgumentList @('rev-list', '--left-right', '--count', 'HEAD...@{upstream}') -Path $repositoryPath -IgnoreExitCode
        if ($counts) {
          $countParts = "$($counts)".Split([System.Char[]] @("`t", ' '), [System.StringSplitOptions]::RemoveEmptyEntries)
          $status.Ahead = [System.Int32] $countParts[0]
          $status.Behind = [System.Int32] $countParts[1]
        } else {
          $notes.Add('No upstream branch')
        }
      }
      #endregion: ahead and behind

      $status.Note = $notes -join ', '
      $status
    }
  }
}
