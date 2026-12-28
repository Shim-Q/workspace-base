# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Restores the files the code validation needs in the workspace

  .DESCRIPTION
    Two files in the workspace are copies of files in the code-validation repository and are not in git:

      bicepconfig.json                       Bicep only reads it from the folder of a file or a folder above it. The code
                                             validation fails when the copy differs from the original.
      .vscode/PSScriptAnalyzerSettings.psd1  The script analyzer settings for VS Code, with the full path of the custom rules.
                                             The original has a path relative to a repository next to code-validation, which
                                             does not work when the workspace folder itself is opened.

    Both are written when they are missing or out of date.

  .PARAMETER WorkspaceRoot
    The root folder of the workspace
#>
function Sync-WorkspaceValidationFile {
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
    $validationRoot = Join-Path -Path $WorkspaceRoot -ChildPath 'code-validation'
    if (-not (Test-Path -Path (Join-Path -Path $validationRoot -ChildPath 'Invoke-CodeValidation.ps1') -PathType Leaf)) {
      Write-Warning -Message "The code validation is missing in [$($validationRoot)], add it to repositories.json. Use 'folder' when the repository has another name than code-validation"
      return
    }

    #region: bicepconfig.json
    $bicepSource = Join-Path -Path $validationRoot -ChildPath 'bicep' -AdditionalChildPath 'bicepconfig.json'
    $bicepTarget = Join-Path -Path $WorkspaceRoot -ChildPath 'bicepconfig.json'
    $isBicepCurrent = (Test-Path -Path $bicepTarget -PathType Leaf) -and
    ((Get-FileHash -Path $bicepSource).Hash -eq (Get-FileHash -Path $bicepTarget).Hash)

    if (-not $isBicepCurrent) {
      Write-Information -MessageData "Copying [$($bicepSource)] to [$($bicepTarget)]"
      Copy-Item -Path $bicepSource -Destination $bicepTarget -Force
    }
    #endregion: bicepconfig.json

    #region: script analyzer settings
    $analyzerSource = Join-Path -Path $validationRoot -ChildPath 'powershell' -AdditionalChildPath 'PSScriptAnalyzerSettings.psd1'
    $analyzerTarget = Join-Path -Path $WorkspaceRoot -ChildPath '.vscode' -AdditionalChildPath 'PSScriptAnalyzerSettings.psd1'
    $rulePath = Join-Path -Path $validationRoot -ChildPath 'powershell' -AdditionalChildPath 'ScriptAnalyzerRules.psm1'

    # only the list of custom rules is replaced, the other settings stay as they are in code-validation
    $content = Get-Content -Path $analyzerSource -Raw
    $escapedPath = $rulePath.Replace("'", "''")
    $content = $content -replace '(?s)(CustomRulePath\s*=\s*@\().*?(\))', { "$($_.Groups[1].Value)'$($escapedPath)'$($_.Groups[2].Value)" }
    $current = (Test-Path -Path $analyzerTarget -PathType Leaf) ? (Get-Content -Path $analyzerTarget -Raw) : ''

    if ($content -cne $current) {
      Write-Information -MessageData "Writing the script analyzer settings to [$($analyzerTarget)]"
      Set-Content -Path $analyzerTarget -Value $content -Encoding 'utf8NoBOM' -NoNewline
    }
    #endregion: script analyzer settings
  }
}
