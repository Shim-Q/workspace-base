# Copyright 2026 Edwin Goedhart (Shim-Q), https://github.com/Shim-Q
# SPDX-License-Identifier: Apache-2.0

class WorkspaceRepositoryStatus {
  [System.Nullable[System.Int32]] $Ahead
  [System.Nullable[System.Int32]] $Behind
  [System.String] $Branch
  [System.Nullable[System.Int32]] $Changes
  [System.String] $Name
  [System.String] $Note
  [System.String] $Ref
}
