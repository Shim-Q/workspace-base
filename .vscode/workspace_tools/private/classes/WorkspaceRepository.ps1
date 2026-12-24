# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

class WorkspaceRepository {
  [System.String] $Name
  [System.String] $Ref
  [System.Uri] $Uri

  # the folder name is the last part of the address without '.git', like code-validation for .../code-validation.git
  WorkspaceRepository([System.Uri] $Uri, [System.String] $Ref) {
    $this.Uri = $Uri
    $this.Ref = $Ref
    $this.Name = [System.Uri]::UnescapeDataString($Uri.Segments[-1]).TrimEnd('/') -replace '\.git$'
  }
}
