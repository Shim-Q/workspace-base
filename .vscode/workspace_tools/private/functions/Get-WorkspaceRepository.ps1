# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Gets the repositories of the workspace

  .DESCRIPTION
    Reads the repositories from repositories.json in the .vscode folder, and from repositories.local.json next to it when that
    file exists. repositories.json is shared by the team, repositories.local.json is only on your own computer and is not in
    git. Both files have the same layout: a list of clone addresses. An entry is the https address of the repository, or an
    object with the address and a branch or tag to check out on the first clone:

      {
        "repositories": [
          "https://github.com/<owner>/pwsh-modules.git",
          { "url": "https://github.com/<owner>/code-validation.git", "ref": "v1.0.0" }
        ]
      }

    The folder of a repository is the last part of its address without '.git'. An address with a placeholder (a name between
    '<' and '>'), an address which is not https and a second repository with the same folder name are skipped with a warning.

  .PARAMETER WorkspaceRoot
    The root folder of the workspace
#>
function Get-WorkspaceRepository {
  [CmdletBinding()]
  [OutputType([WorkspaceRepository[]])]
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
    $sharedPath = Join-Path -Path $WorkspaceRoot -ChildPath '.vscode' -AdditionalChildPath 'repositories.json'
    if (-not (Test-Path -Path $sharedPath -PathType Leaf)) {
      Write-Error -Message "The repository list [$($sharedPath)] is missing" -ErrorAction Stop
    }

    $localPath = Join-Path -Path $WorkspaceRoot -ChildPath '.vscode' -AdditionalChildPath 'repositories.local.json'
    $names = [System.Collections.Generic.HashSet[System.String]]::new([System.StringComparer]::OrdinalIgnoreCase)

    foreach ($filePath in @($sharedPath, $localPath)) {
      if (-not (Test-Path -Path $filePath -PathType Leaf)) {
        continue
      }

      $fileName = Split-Path -Path $filePath -Leaf
      $configuration = Get-Content -Path $filePath -Raw | ConvertFrom-Json -AsHashtable

      foreach ($entry in @($configuration['repositories']).Where{ $_ }) {
        # an entry is an address, or an object with the address and a branch or tag
        if ($entry -is [System.Collections.IDictionary]) {
          $address = "$($entry['url'])"
          $ref = "$($entry['ref'])"
        } else {
          $address = "$($entry)"
          $ref = ''
        }

        if ($address -match '<.*>') {
          Write-Warning -Message "Skipped [$($address)] in [$($fileName)], fill in the placeholder between '<' and '>' first"
          continue
        }

        $uri = $null
        if ((-not [System.Uri]::TryCreate($address, [System.UriKind]::Absolute, [ref] $uri)) -or ($uri.Scheme -ne 'https')) {
          Write-Warning -Message "Skipped [$($address)] in [$($fileName)], only https addresses are supported"
          continue
        }

        $repository = [WorkspaceRepository]::new($uri, $ref)
        if (-not $names.Add($repository.Name)) {
          Write-Warning -Message "Skipped [$($address)] in [$($fileName)], there is already a repository with the folder [$($repository.Name)]"
          continue
        }

        $repository
      }
    }
  }
}
