# folder-pilot/modules/Validation.ps1

# ==========================================
# 安检 1：只查 List 内容合法性（带缓存）
# ==========================================
function Test-ListRules {
  param([string]$ListPath)

  if (-not (Test-Path $ListPath)) {
    return @{ Success = $false; Message = "找不到名单文件: $ListPath" }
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
  # 不管有没有命中缓存，都要读取并解析文本！
  # ==========================================
  $folderRules = @()
  $rawLines = Get-Content -Path $ListPath -Encoding UTF8 | 
  ForEach-Object { $_.Trim() -replace '\ufeff', '' } | # 清理 BOM 和首尾空格
  Where-Object { $_ -ne "" -and -not $_.StartsWith("#") } # 排除空行和注释

  foreach ($line in $rawLines) {
    # 兼容全角符号，并拆分标准名和别名
    $cleanLine = $line -replace '｜', '|' -replace '，', ','
    $parts = $cleanLine -split '\|', 2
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

  # 如果解析后连一条规则都没有，直接报错退出
  if ($folderRules.Count -eq 0) {
    return @{ Success = $false; Message = "规则文件为空或格式全错，未解析到任何有效规则！" }
  }

  # ==========================================
  # 如果没命中缓存，执行严格的正交性（防真子集）校验
  # ==========================================
  if (-not $skipStrictCheck) {
        
    $conflictDetails = @()

    # 比较不同规则之间是否互相包含
    for ($i = 0; $i -lt $folderRules.Count; $i++) {
      for ($j = 0; $j -lt $folderRules.Count; $j++) {
        if ($i -eq $j) { continue }
        
        $ruleA = $folderRules[$i]
        $ruleB = $folderRules[$j]
        
        # 拿 A 的每一个词，去跟 B 的每一个词比
        foreach ($termA in $ruleA.Patterns) {
          foreach ($termB in $ruleB.Patterns) {
            # 如果 A 的词 包含了 B 的词（且不是自己规则内部的词）
            if ($termA -like "*$termB*") {
              $conflictDetails += "规则 [$($ruleA.StandardName)] 的 '$termA' 包含了规则 [$($ruleB.StandardName)] 的 '$termB'。"
            }
          }
        }
      }
    }

    if ($conflictDetails.Count -gt 0) {
      $msg = "❌ 发现包含关系（真子集）冲突：`n" + (($conflictDetails | Select-Object -Unique) -join "`n")
      return @{ Success = $false; Message = $msg }
    }

    # 校验通过，写入缓存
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
        
    # 如果路径存在，就算冲突
    if (Test-Path -Path $expectedPath) {
      $conflicts += $rule.StandardName
    }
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