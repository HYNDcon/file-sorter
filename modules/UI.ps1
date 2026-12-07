# folder-pilot/modules/UI.ps1

# ==========================================
# 输出最终整理报告
# ==========================================
function Show-SummaryReport {
  param($Result)

  if ($null -eq $Result) {
    Write-Host "`n⚠️ 未收到整理结果。" -ForegroundColor Yellow
    return
  }

  Write-Host "`n------------------------------------------" -ForegroundColor DarkGray
  Write-Host " 🎉 整理完成！" -ForegroundColor Cyan
  Write-Host " 📦 已归集：$($Result.Moved) 项" -ForegroundColor Green
  Write-Host " ⏭️ 已跳过：$($Result.Skipped) 项" -ForegroundColor Yellow
  Write-Host " ❌ 失败数：$($Result.Errors) 项" -ForegroundColor Red
  Write-Host "------------------------------------------" -ForegroundColor DarkGray

  # 如果有归集成功的，打印明细
  if ($Result.Moved -gt 0) {
    Write-Host "`n✅ 成功移动：" -ForegroundColor Green
    $Result.Details | Where-Object { $_ -like "📦*" } | ForEach-Object {
      Write-Host "   $_" -ForegroundColor Gray
    }
  }

  # 如果有失败的，单独打印明细
  if ($Result.Errors -gt 0) {
    Write-Host "`n❌ 移动失败（可能被占用）：" -ForegroundColor Red
    $Result.Details | Where-Object { $_ -like "❌*" } | ForEach-Object {
      Write-Host "   $_" -ForegroundColor Red
    }
  }

  if ($Result.Skipped -gt 0) {
    Write-Host "`n⏭️ 未匹配规则：" -ForegroundColor DarkGray
    $Result.Details | Where-Object { $_ -like "⏭️*" } | ForEach-Object {
      Write-Host "   $_" -ForegroundColor DarkGray
    }
  }
}

# ==========================================
# 交互菜单：让用户选择规则文件
# ==========================================
function Select-RuleList {
  param([string]$ListDir)

  if (-not (Test-Path $ListDir)) {
    return @{ Success = $false; Message = "找不到 list 规则目录: $ListDir" }
  }

  # 获取目录下所有的 .txt 文件
  $files = Get-ChildItem -Path $ListDir -Filter "*.txt" | Sort-Object Name

  if ($files.Count -eq 0) {
    return @{ Success = $false; Message = "规则目录下没有任何 .txt 规则文件！" }
  }

  # 如果只有一个，直接默认选中
  if ($files.Count -eq 1) {
    return @{ Success = $true; Path = $files[0].FullName }
  }

  # 如果有多个，展示菜单
  Write-Host "`n请选择要使用的整理规则：" -ForegroundColor Cyan
  for ($i = 0; $i -lt $files.Count; $i++) {
    $defaultTag = if ($i -eq 0) { " [默认]" } else { "" }
    Write-Host "  $($i + 1). $($files[$i].Name)$defaultTag"
  }

  while ($true) {
    $choice = Read-Host "输入序号（1-$($files.Count)），直接回车使用默认"
        
    # 如果用户直接回车，选第一个
    if ([string]::IsNullOrWhiteSpace($choice)) {
      return @{ Success = $true; Path = $files[0].FullName }
    }

    $index = 0
    # 验证输入的是不是合法的数字且在范围内
    if ([int]::TryParse($choice, [ref]$index) -and $index -ge 1 -and $index -le $files.Count) {
      return @{ Success = $true; Path = $files[$index - 1].FullName }
    }
    else {
      Write-Host "⚠️ 输入无效，请输入 1 到 $($files.Count) 之间的数字。" -ForegroundColor Yellow
    }
  }
}