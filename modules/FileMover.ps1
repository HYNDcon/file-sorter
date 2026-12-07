# folder-pilot/modules/FileMover.ps1

function Resolve-MatchedRule {
  param(
    [Parameter(Mandatory = $true)]
    [System.IO.FileSystemInfo]$Item,
    [Parameter(Mandatory = $true)]
    [array]$Rules
  )

  $nameLower = $Item.Name.ToLowerInvariant()
  $extLower = if (-not $Item.PSIsContainer) { $Item.Extension.TrimStart('.').ToLowerInvariant() } else { "" }

  foreach ($rule in $Rules) {
    $stdName = [string]$rule.StandardName
    $stdLower = $stdName.ToLowerInvariant()
    $aliases = @($rule.Aliases | ForEach-Object { ([string]$_).ToLowerInvariant() })

    # 1. 有别名：文件优先匹配扩展名，其次匹配名称包含别名
    if ($aliases.Count -gt 0) {
      if ($extLower -and ($aliases -contains $extLower)) {
        return $rule
      }
      foreach ($alias in $aliases) {
        if ($alias -and $nameLower.Contains($alias)) {
          return $rule
        }
      }
    }
    # 2. 无别名独立项：按名称包含标准名匹配
    else {
      if ($stdLower -and $nameLower.Contains($stdLower)) {
        return $rule
      }
    }
  }

  return $null
}

function Invoke-FileClassification {
  param(
    [Parameter(Mandatory = $true)]
    [string]$SourceDir,
    [Parameter(Mandatory = $true)]
    [string]$TargetDir,
    [Parameter(Mandatory = $true)]
    [array]$Rules
  )

  $movedItems = [System.Collections.Generic.List[object]]::new()
  $skippedItems = [System.Collections.Generic.List[object]]::new()
  $failedItems = [System.Collections.Generic.List[object]]::new()

  # 收集规则生成的目标目录全路径，防止误把它们当成待归类源对象
  $reservedTargetPaths = @{}
  foreach ($rule in $Rules) {
    $destFolder = Join-Path -Path $TargetDir -ChildPath $rule.StandardName
    $reservedTargetPaths[[System.IO.Path]::GetFullPath($destFolder).ToLowerInvariant()] = $true
  }

  $items = @(Get-ChildItem -LiteralPath $SourceDir -Force)

  foreach ($item in $items) {
    $itemFullLower = [System.IO.Path]::GetFullPath($item.FullName).ToLowerInvariant()

    # 跳过规则目标文件夹本身
    if ($reservedTargetPaths.ContainsKey($itemFullLower)) {
      $skippedItems.Add([PSCustomObject]@{
          Name   = $item.Name
          Reason = "目标归集目录本身"
        })
      continue
    }

    $matchedRule = Resolve-MatchedRule -Item $item -Rules $Rules
    if ($null -eq $matchedRule) {
      $skippedItems.Add([PSCustomObject]@{
          Name   = $item.Name
          Reason = "未匹配任何规则"
        })
      continue
    }

    $destDir = Join-Path -Path $TargetDir -ChildPath $matchedRule.StandardName
    $destPath = Join-Path -Path $destDir -ChildPath $item.Name

    # 避免把项目移进它自己内部
    if ($destPath.ToLowerInvariant().StartsWith($itemFullLower + "\")) {
      $skippedItems.Add([PSCustomObject]@{
          Name   = $item.Name
          Reason = "目标路径位于当前目录内部，跳过防循环"
        })
      continue
    }

    try {
      if (-not (Test-Path -LiteralPath $destDir -PathType Container)) {
        New-Item -Path $destDir -ItemType Directory -Force | Out-Null
      }

      if (Test-Path -LiteralPath $destPath) {
        $skippedItems.Add([PSCustomObject]@{
            Name   = $item.Name
            Reason = "目标位置已存在同名项目（$($matchedRule.StandardName)）"
          })
        continue
      }

      Move-Item -LiteralPath $item.FullName -Destination $destDir -ErrorAction Stop

      $movedItems.Add([PSCustomObject]@{
          Name       = $item.Name
          TargetRule = $matchedRule.StandardName
          IsDir      = [bool]$item.PSIsContainer
        })
    }
    catch {
      $failedItems.Add([PSCustomObject]@{
          Name   = $item.Name
          Reason = $_.Exception.Message
        })
    }
  }

  return [PSCustomObject]@{
    TotalCount   = $items.Count
    MovedCount   = $movedItems.Count
    SkippedCount = $skippedItems.Count
    FailedCount  = $failedItems.Count
    Moved        = $movedItems.ToArray()
    Skipped      = $skippedItems.ToArray()
    Failed       = $failedItems.ToArray()
  }
}