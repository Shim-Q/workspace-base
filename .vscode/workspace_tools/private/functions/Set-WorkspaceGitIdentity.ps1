# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

<#
  .SYNOPSIS
    Makes sure git knows the name and email of the developer

  .DESCRIPTION
    A commit needs a git user name and email. A value which is given is set in every repository of the workspace. A value which
    is not given is taken from a repository which already has it, also from the global git configuration. Only when no
    repository has it, it is asked for. An existing configuration is kept when nothing is given.

  .PARAMETER GitEmail
    The email address for the commits

  .PARAMETER GitName
    The name for the commits

  .PARAMETER Path
    The folders of the repositories to configure
#>
function Set-WorkspaceGitIdentity {
  [CmdletBinding(SupportsShouldProcess)]
  [OutputType([System.Void])]
  param (
    [Parameter()]
    [AllowEmptyString()]
    [System.String] $GitEmail,

    [Parameter()]
    [AllowEmptyString()]
    [System.String] $GitName,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [System.String[]] $Path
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
    $identity = [ordered]@{
      'user.name'  = @{ Prompt = 'Your name for git commits'; Value = $GitName }
      'user.email' = @{ Prompt = 'Your email address for git commits'; Value = $GitEmail }
    }

    foreach ($key in $identity.Keys) {
      $value = $identity[$key].Value
      $missingPaths = $Path

      if ($value) {
        Write-Verbose -Message "Taking the given value for [$($key)]"
      } else {
        # git config --get also returns the global value, only the repositories without any value need one
        $values = @{}
        foreach ($repositoryPath in $Path) {
          $values[$repositoryPath] = Invoke-WorkspaceGit -ArgumentList @('config', '--get', $key) -Path $repositoryPath -IgnoreExitCode
        }

        $missingPaths = $Path.Where{ -not $values[$_] }
        if ($missingPaths) {
          # a repository which is cloned again gets the value of the other repositories, it is only asked when there is none
          $value = "$(@($values.Values).Where({ $_ }, 'First'))"
          if (-not $value) {
            $value = Read-Host -Prompt $identity[$key].Prompt
          }
        }
      }

      if ($missingPaths -and [System.String]::IsNullOrWhiteSpace($value)) {
        Write-Error -Message "Git needs a value for [$($key)], run Initialize-Workspace again and fill it in" -ErrorAction Stop
      }

      foreach ($repositoryPath in $missingPaths) {
        if ($PSCmdlet.ShouldProcess($repositoryPath, "Set git [$($key)]")) {
          Invoke-WorkspaceGit -ArgumentList @('config', '--local', $key, $value) -Path $repositoryPath > $null
        }
      }
    }
  }
}
