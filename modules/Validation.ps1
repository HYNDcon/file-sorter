# file-sorter/modules/Validation.ps1

# ==========================================
# Gate 1: Validate list content only (cached)
# ==========================================
function Test-ListRules {
  param([string]$ListPath)

  if (-not (Test-Path $ListPath)) {
    return @{ Success = $false; Message = "list no found: $ListPath" }
  }

  $currentHash = (Get-FileHash -Path $ListPath -Algorithm MD5).Hash
  $listName = [System.IO.Path]::GetFileNameWithoutExtension($ListPath)
  $cacheFile = Join-Path ([System.IO.Path]::GetTempPath()) "FileSorter_$listName.json"
    
  $skipStrictCheck = $false
  if (Test-Path $cacheFile) {
    try {
      $cache = Get-Content $cacheFile -Raw -Encoding UTF8 | ConvertFrom-Json
      if ($cache.ListHash -eq $currentHash) { $skipStrictCheck = $true }
    }
    catch {}
  }

  # ==========================================
  # Read and parse text regardless of cache hit
  # ==========================================
  $folderRules = @()
  # 读取并解析文本
  $rawLines = Get-Content -Path $ListPath -Encoding UTF8 | 
  ForEach-Object { $_.Trim() -replace '\ufeff', '' } | 
  Where-Object { $_ -ne "" -and -not $_.StartsWith("#") }

  foreach ($line in $rawLines) {
    $parts = $line -split ':', 2
    $standardName = $parts[0].Trim()
        
    if ([string]::IsNullOrWhiteSpace($standardName)) { continue }

    $aliases = @()
    if ($parts.Count -gt 1) {
      $aliases = $parts[1] -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
    }
        
    $folderRules += [PSCustomObject]@{
      StandardName = $standardName
      Patterns     = @($standardName) + $aliases
    }
  }

  # Fail immediately if no valid rules were parsed
  if ($folderRules.Count -eq 0) {
    return @{ Success = $false; Message = "rule file is empty or invalid" }
  }

  # ==========================================
  # Run strict orthogonality (subset) check on cache miss
  # ==========================================
  if (-not $skipStrictCheck) {
    $allPatterns = foreach ($rule in $folderRules) {
      foreach ($pattern in $rule.Patterns) {
        [PSCustomObject]@{
          RuleName = $rule.StandardName
          Pattern  = $pattern
        }
      }
    }

    $conflictSet = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)

    # Scan the full pattern list once for each keyword
    foreach ($current in $allPatterns) {
      foreach ($candidate in $allPatterns) {
        if ($candidate.RuleName -eq $current.RuleName) { continue }
        if ($current.Pattern.Length -lt $candidate.Pattern.Length) { continue }
        if ($current.Pattern.IndexOf($candidate.Pattern, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
          [void]$conflictSet.Add("Rule [$($current.RuleName)] pattern '$($current.Pattern)' contains rule [$($candidate.RuleName)] pattern '$($candidate.Pattern)'.")
        }
      }
    }

    if ($conflictSet.Count -gt 0) {
      $msg = "❌ subset (containment) conflict detected:`n" + ($conflictSet -join "`n")
      return @{ Success = $false; Message = $msg }
    }

    # Persist validation result to cache
    try {
      @{ ListHash = $currentHash } | ConvertTo-Json | Set-Content $cacheFile -Encoding UTF8
    }
    catch {}
  }

  return @{ 
    Success  = $true; 
    Rules    = $folderRules; 
    IsCached = $skipStrictCheck 
  }
}