# file-sorter/modules/UI.ps1

function Show-SummaryReport {
  param($Result)

  if ($null -eq $Result) {
    Write-Host "`n[WARN] No organization result received." -ForegroundColor Yellow
    return
  }

  Write-Host "`n------------------------------------------" -ForegroundColor DarkGray
  Write-Host " Organization complete." -ForegroundColor Cyan
  Write-Host " Moved:   $($Result.Moved) item(s)" -ForegroundColor Green
  Write-Host " Skipped: $($Result.Skipped) item(s)" -ForegroundColor DarkGray
  Write-Host " Errors:  $($Result.Errors) item(s)" -ForegroundColor Red
  Write-Host "------------------------------------------" -ForegroundColor DarkGray

  # 打印成功明细
  if ($Result.Moved -gt 0) {
    Write-Host "`n[MOVED] Successful items:" -ForegroundColor Green
    $Result.Details | Where-Object { $_.Status -eq "Moved" } | ForEach-Object {
      Write-Host "   [$($_.Target)] $($_.File)" -ForegroundColor Gray
    }
  }

  # 打印失败明细
  if ($Result.Errors -gt 0) {
    Write-Host "`n[FAILED] Items could not be moved:" -ForegroundColor Red
    $Result.Details | Where-Object { $_.Status -eq "Failed" } | ForEach-Object {
      Write-Host "   $($_.File) - Reason: $($_.Error)" -ForegroundColor Red
    }
  }

  # 打印跳过明细
  if ($Result.Skipped -gt 0) {
    Write-Host "`n[SKIPPED] Unmatched items:" -ForegroundColor DarkGray
    $Result.Details | Where-Object { $_.Status -eq "Skipped" } | ForEach-Object {
      Write-Host "   $($_.File)" -ForegroundColor DarkGray
    }
  }
}

function Select-RuleList {
  param([string]$ListDir)

  if (-not (Test-Path $ListDir)) {
    return @{ Success = $false; Message = "Rule list directory not found: $ListDir" }
  }

  $files = Get-ChildItem -Path $ListDir -Filter "*.yaml" | Sort-Object Name

  if ($files.Count -eq 0) {
    return @{ Success = $false; Message = "No .yaml rule files found in the rule directory." }
  }

  if ($files.Count -eq 1) {
    return @{ Success = $true; Path = $files[0].FullName }
  }

  Write-Host "`nSelect a rule list to use:" -ForegroundColor Cyan
  for ($i = 0; $i -lt $files.Count; $i++) {
    $defaultTag = if ($i -eq 0) { " [Default]" } else { "" }
    Write-Host "  $($i + 1). $($files[$i].Name)$defaultTag"
  }

  while ($true) {
    $choice = Read-Host "Enter number (1-$($files.Count)), or press Enter for default"

    if ([string]::IsNullOrWhiteSpace($choice)) {
      return @{ Success = $true; Path = $files[0].FullName }
    }

    $index = 0
    if ([int]::TryParse($choice, [ref]$index) -and $index -ge 1 -and $index -le $files.Count) {
      return @{ Success = $true; Path = $files[$index - 1].FullName }
    }
    else {
      Write-Host "[WARN] Invalid input. Enter a number between 1 and $($files.Count)." -ForegroundColor Yellow
    }
  }
}