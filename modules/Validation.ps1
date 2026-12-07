# folder-pilot/modules/Validation.ps1

# 安检 1：只查 List 内容合法性（带缓存）
function Test-ListRules {
  param([string]$ListPath)
  $currentHash = (Get-FileHash -Path $ListPath -Algorithm MD5).Hash
  $cacheFile = Join-Path ([System.IO.Path]::GetTempPath()) "FolderPilot_$([System.IO.Path]::GetFileNameWithoutExtension($ListPath)).json"
  $skipStrictCheck = $false
  if (Test-Path $cacheFile) {
    try {
      $cache = Get-Content $cacheFile -Raw -Encoding UTF8 | ConvertFrom-Json
      if ($cache.ListHash -eq $currentHash) { $skipStrictCheck = $true }
    }
    catch {}
  }
  if (-not $skipStrictCheck) {
    if ($hasConflict) { return @{ Success = $false; Message = "冲突..." } }
    try {
      @{ ListHash = $currentHash } | ConvertTo-Json | Set-Content $cacheFile -Encoding UTF8
    }
    catch {}
  }
  return @{ Success = $true; Rules = $folderRules; IsCached = $skipStrictCheck }
}

function Test-TargetConflicts {
  param(
    [Parameter(Mandatory = $true)]
    [string]$TargetDir,
    [Parameter(Mandatory = $true)]
    [array]$Rules
  )
  $conflicts = @()
  foreach ($rule in $Rules) {
    $expectedPath = Join-Path $TargetDir $rule.StandardName
    if (Test-Path -Path $expectedPath) { $conflicts += $rule.StandardName }
  }
  if ($conflicts.Count -gt 0) {
    $conflictList = $conflicts -join ', '
    return @{ 
      Success = $false; 
      Message = "目标目录下已存在同名文件或文件夹：[ $conflictList ]" 
    }
  }
  return @{ Success = $true; Message = "目标目录安全，无冲突" }
}