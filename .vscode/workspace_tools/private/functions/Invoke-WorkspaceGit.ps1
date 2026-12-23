# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Runs git in a folder

  .DESCRIPTION
    Runs git with the given arguments in the given folder and returns the output as text. A git error stops the caller, unless
    IgnoreExitCode is given; then nothing is returned when git fails.

  .PARAMETER ArgumentList
    The arguments for git, like @('remote', 'get-url', 'origin')

  .PARAMETER IgnoreExitCode
    Return nothing instead of an error when git fails

  .PARAMETER Path
    The folder to run git in
#>
function Invoke-WorkspaceGit {
  [CmdletBinding()]
  [OutputType([System.String[]])]
  param (
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [System.String[]] $ArgumentList,

    [Parameter()]
    [System.Management.Automation.SwitchParameter] $IgnoreExitCode,

    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path -Path $_ -PathType Container }, ErrorMessage = '[{0}] is not an existing folder')]
    [System.String] $Path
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
    # git writes progress to stderr, so a native error is only detected with the exit code
    $PSNativeCommandUseErrorActionPreference = $false
    $gitArgs = $ArgumentList
    $output = & git -C $Path @gitArgs 2>&1
    $exitCode = $LASTEXITCODE

    if ($exitCode -eq 0) {
      return $output.ForEach{ "$($_)" }
    }

    if (-not $IgnoreExitCode) {
      Write-Error -Message "Git [$($ArgumentList -join ' ')] failed in [$($Path)] with exit code [$($exitCode)]: [$($output -join ' ')]" -ErrorAction Stop
    }
  }
}
