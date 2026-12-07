# folder-pilot/modules/UI.ps1

# folder-pilot/modules/UI.ps1

function Show-Banner {
  Write-Host ""
  Write-Host "==========================================" -ForegroundColor Cyan
  Write-Host "   FolderPilot - 文件归集小工具" -ForegroundColor White
  Write-Host "==========================================" -ForegroundColor Cyan
}

function Select-RuleList {
  param(
    [Parameter(Mandatory = $true)]
    [string]$ListDir,
    [string]$DefaultName = "example.txt"
  )

  if (-not (Test-Path -LiteralPath $ListDir -PathType Container)) {
    return @{ Success = $false; Message = "找不到规则文件夹：$ListDir" }
  }

  $files = @(Get-ChildItem -LiteralPath $ListDir -Filter "*.txt" -File | Sort-Object Name)
  if ($files.Count -eq 0) {
    return @{ Success = $false; Message = "规则文件夹里没有任何 .txt 文件：$ListDir" }
  }

  $defaultIndex = 0
  for ($i = 0; $i -lt $files.Count; $i++) {
    if ($files[$i].Name -ieq $DefaultName) {
      $defaultIndex = $i
      break
    }
  }

  Write-Host ""
  Write-Host "请选择要使用的整理规则：" -ForegroundColor Cyan
  for ($i = 0; $i -lt $files.Count; $i++) {
    $tag = if ($i -eq $defaultIndex) { " [默认]" } else { "" }
    Write-Host "  $($i + 1). $($files[$i].Name)$tag"
  }

  while ($true) {
    $inputVal = (Read-Host "输入序号（1-$($files.Count)），直接回车使用默认").Trim()

    if ([string]::IsNullOrWhiteSpace($inputVal)) {
      return @{ Success = $true; Path = $files[$defaultIndex].FullName }
    }

    $idx = 0
    if ([int]::TryParse($inputVal, [ref]$idx) -and $idx -ge 1 -and $idx -le $files.Count) {
      return @{ Success = $true; Path = $files[$idx - 1].FullName }
    }

    Write-Host "输入不对，请输入 1 到 $($files.Count) 的数字，或直接回车。" -ForegroundColor Yellow
  }
}

function Show-SummaryReport {
  param(
    [Parameter(Mandatory = $true)]
    $Result
  )

  $moved = @($Result.Moved)
  $skipped = @($Result.Skipped)
  $failed = @($Result.Failed)

  Write-Host ""
  Write-Host "------------------------------------------" -ForegroundColor DarkGray
  Write-Host "整理完成！" -ForegroundColor Green
  Write-Host "  已归集：$($moved.Count) 项" -ForegroundColor Green
  Write-Host "  已跳过：$($skipped.Count) 项" -ForegroundColor Yellow
  Write-Host "  失败数：$($failed.Count) 项" -ForegroundColor $(if ($failed.Count -gt 0) { "Red" } else { "Gray" })
  Write-Host "------------------------------------------" -ForegroundColor DarkGray

  if ($moved.Count -gt 0) {
    $byFolder = $moved | Group-Object -Property TargetRule | Sort-Object Name
    Write-Host "归集去向：" -ForegroundColor Cyan
    foreach ($g in $byFolder) {
      Write-Host "  · $($g.Name)：$($g.Count) 项"
    }
  }

  if ($failed.Count -gt 0) {
    Write-Host ""
    Write-Host "未能移动的项目（通常是因为文件正被占用）：" -ForegroundColor Red
    foreach ($f in ($failed | Select-Object -First 10)) {
      Write-Host "  · $($f.Name) — $($f.Reason)" -ForegroundColor Red
    }
    if ($failed.Count -gt 10) {
      Write-Host "  · 还有 $($failed.Count - 10) 项未逐条列出..." -ForegroundColor Red
    }
  }

  if ($skipped.Count -gt 0) {
    $userSkipped = @($skipped | Where-Object { $_.Reason -ne "目标归集目录本身" })
    if ($userSkipped.Count -gt 0) {
      Write-Host ""
      Write-Host "部分项目未移动（最多显示 8 条）：" -ForegroundColor Yellow
      foreach ($s in ($userSkipped | Select-Object -First 8)) {
        Write-Host "  · $($s.Name)（$($s.Reason)）" -ForegroundColor Yellow
      }
      if ($userSkipped.Count -gt 8) {
        Write-Host "  · 还有 $($userSkipped.Count - 8) 项已跳过..." -ForegroundColor Yellow
      }
    }
  }

  Write-Host ""
}