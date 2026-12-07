# folder-pilot/modules/FileMover.ps1

function Invoke-FileClassification {
  param(
    [string]$SourceDir,
    [string]$TargetDir,
    [array]$Rules
  )

  $stats = [PSCustomObject]@{ 
    Moved   = 0
    Skipped = 0
    Errors  = 0
    Details = @() 
  }

  if (-not $Rules -or $Rules.Count -eq 0) {
    return $stats
  }

  $fullTarget = [System.IO.Path]::GetFullPath($TargetDir)

  # 核心：按匹配词的长度从长到短排序，防止短词吞噬长词
  $sortedRules = $Rules | Sort-Object -Property @{
    Expression = { ($_.Patterns | Measure-Object -Property Length -Maximum).Maximum }
  } -Descending

  if (-not (Test-Path $TargetDir)) {
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
  }

  # 获取所有文件（只排除目标文件夹内的文件和脚本自身）
  $files = Get-ChildItem -Path $SourceDir -File | Where-Object {
    $_.FullName -ne $PSCommandPath 
  }

  foreach ($file in $files) {
    $matchedRule = $null

    # 遍历排序后的规则进行匹配
    foreach ($rule in $sortedRules) {
      foreach ($pattern in $rule.Patterns) {
        if ([string]::IsNullOrWhiteSpace($pattern)) { continue }
                
        # 使用 -like 匹配文件名
        if ($file.Name -like "*$pattern*") {
          $matchedRule = $rule
          break
        }
      }
      if ($matchedRule) { break }
    }

    if ($matchedRule) {
      $destDir = Join-Path $TargetDir $matchedRule.StandardName
            
      # 按需建目录
      if (-not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
      }

      $destPath = Join-Path $destDir $file.Name

      # 防覆盖机制
      if (Test-Path $destPath) {
        $baseName = $file.BaseName
        $ext = $file.Extension
        $destPath = Join-Path $destDir "$baseName`_$(Get-Random -Minimum 1000 -Maximum 9999)$ext"
      }

      try {
        Move-Item -Path $file.FullName -Destination $destPath -Force -ErrorAction Stop
        $stats.Moved++
        $stats.Details += "📦 [$($matchedRule.StandardName)] $($file.Name)"
      }
      catch {
        $stats.Errors++
        $stats.Details += "❌ [失败] $($file.Name) - $($_.Exception.Message)"
      }
    }
    else {
      $stats.Skipped++
      $stats.Details += "⏭️ [跳过] $($file.Name)"
    }
  }

  return $stats
}