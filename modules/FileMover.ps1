# file-sorter/modules/FileMover.ps1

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

  # 用于记录操作日志的列表
  $operationLog = @()
  $createdDirs = @()

  if (-not $Rules -or $Rules.Count -eq 0) { return $stats }

  if (-not (Test-Path $TargetDir)) {
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
  }

  $files = Get-ChildItem -Path $SourceDir -File | Where-Object {
    $_.FullName -ne $PSCommandPath 
    $_.Name -ne ".file_sorter_undo.json"
  }

  foreach ($file in $files) {
    $matchedRule = $null
    foreach ($rule in $Rules) {
      foreach ($pattern in $rule.Patterns) {
        if ([string]::IsNullOrWhiteSpace($pattern)) { continue }
        if ($file.Name -like "*$pattern*") {
          $matchedRule = $rule
          break
        }
      }
      if ($matchedRule) { break }
    }

    if ($matchedRule) {
      $destDir = Join-Path $TargetDir $matchedRule.StandardName
            
      # 记录新建的文件夹
      if (-not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        if ($createdDirs -notcontains $destDir) {
          $createdDirs += $destDir
        }
      }

      $destPath = Join-Path $destDir $file.Name

      if (Test-Path $destPath) {
        $baseName = $file.BaseName
        $ext = $file.Extension
        $destPath = Join-Path $destDir "$baseName`_$(Get-Random -Minimum 1000 -Maximum 9999)$ext"
      }

      try {
        Move-Item -Path $file.FullName -Destination $destPath -Force -ErrorAction Stop
        $stats.Moved++
        
        # 记录：原路径 -> 最终路径
        $operationLog += [PSCustomObject]@{
          OriginalPath    = $file.FullName
          DestinationPath = $destPath
        }

        $stats.Details += [PSCustomObject]@{
          Status = "Moved"
          Target = $matchedRule.StandardName
          File   = $file.Name
          Error  = $null
        }
      }
      catch {
        $stats.Errors++
        $stats.Details += [PSCustomObject]@{
          Status = "Failed"
          Target = $matchedRule.StandardName
          File   = $file.Name
          Error  = $_.Exception.Message
        }
      }
    }
    else {
      $stats.Skipped++
      $stats.Details += [PSCustomObject]@{
        Status = "Skipped"
        Target = $null
        File   = $file.Name
        Error  = $null
      }
    }
  }

  # 保存事务日志，供撤销使用
  $undoLogPath = Join-Path $TargetDir ".file_sorter_undo.json"
  $logData = [PSCustomObject]@{
    Timestamp          = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    SourceDir          = $SourceDir
    TargetDir          = $TargetDir
    CreatedDirectories = $createdDirs
    FileOperations     = $operationLog
  }
  $logData | ConvertTo-Json -Depth 5 | Set-Content -Path $undoLogPath -Force -Encoding UTF8

  return $stats
}