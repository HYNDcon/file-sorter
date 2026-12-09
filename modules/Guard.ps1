# file-sorter/modules/Guard.ps1

function Test-PathSafety {
  param(
    [string]$Path,
    [string]$ToolRoot = $PSScriptRoot
  )

  if ([string]::IsNullOrWhiteSpace($Path)) {
    return @{ Success = $false; Message = "path empty" }
  }

  try {
    $full = [System.IO.Path]::GetFullPath([System.Environment]::ExpandEnvironmentVariables($Path.Trim()))
  }
  catch {
    return @{ Success = $false; Message = "path invalid" }
  }

  $norm = $full.TrimEnd('\')
  $userProfile = [System.Environment]::GetFolderPath('UserProfile').TrimEnd('\')
  $usersDir = if ($userProfile) { Split-Path $userProfile -Parent } else { $null }
  $sysDir = if ($env:SystemRoot) { [System.IO.Path]::GetFullPath($env:SystemRoot).TrimEnd('\') } else { $null }
  $toolDir = if ($ToolRoot) { try { [System.IO.Path]::GetFullPath($ToolRoot).TrimEnd('\') } catch { $null } } else { $null }

  $blocked = @($userProfile, $usersDir, $sysDir, $toolDir) | Where-Object { $_ }

  if ($norm -match '^[A-Za-z]:$' -or $norm -match '^\\\\[^\\]+\\[^\\]+$' -or ($blocked -contains $norm)) {
    return @{ Success = $false; Message = "path forbidden: $norm" }
  }

  return @{ Success = $true; Message = "path ok" }
}