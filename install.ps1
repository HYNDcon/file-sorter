# ==========================================
# FileSorter Installer / Environment Setup
# Usage: Right-click -> Run with PowerShell, or execute .\install.ps1 in terminal.
# ==========================================

$ErrorActionPreference = "Stop"
$toolDir = $PSScriptRoot

Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "  FileSorter Environment Setup" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan

# 1. Get current user PATH
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")

# 2. Check if the tool directory is already in PATH
if ($userPath -split ';' -contains $toolDir) {
  Write-Host "`n[OK] Tool directory is already in the user PATH. Skipping." -ForegroundColor Green
}
else {
  Write-Host "`n[INFO] Adding tool directory to user PATH..." -ForegroundColor Yellow
  Write-Host "       Path: $toolDir" -ForegroundColor DarkGray
    
  # Append to PATH (handle empty PATH)
  if ([string]::IsNullOrWhiteSpace($userPath)) {
    $newPath = $toolDir
  }
  else {
    $newPath = $userPath.TrimEnd(';') + ";" + $toolDir
  }
    
  # Set user environment variable (no admin required)
  [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
  Write-Host "[OK] User PATH updated successfully!" -ForegroundColor Green
}

# 3. Generate .bat wrappers to bypass execution policy and support short commands
# 3.1 Generate fs.bat
$batPath = Join-Path $toolDir "fs.bat"
$batContent = @"
@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0FileSorter.ps1" %*
"@

if (-not (Test-Path $batPath)) {
  Set-Content -Path $batPath -Value $batContent -Encoding ASCII
  Write-Host "[OK] Shortcut created: fs.bat" -ForegroundColor Green
}
else {
  Write-Host "[OK] Shortcut already exists: fs.bat" -ForegroundColor Green
}

# 3.2 Generate fs-undo.bat
$undoBatPath = Join-Path $toolDir "fs-undo.bat"
$undoBatContent = @"
@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Undo.ps1" %*
"@

if (-not (Test-Path $undoBatPath)) {
  Set-Content -Path $undoBatPath -Value $undoBatContent -Encoding ASCII
  Write-Host "[OK] Shortcut created: fs-undo.bat" -ForegroundColor Green
}
else {
  Write-Host "[OK] Shortcut already exists: fs-undo.bat" -ForegroundColor Green
}

Write-Host "`n[SUCCESS] Installation complete!" -ForegroundColor Cyan
Write-Host "[TIP] Please open a NEW terminal window to apply the environment changes." -ForegroundColor Yellow
Write-Host "      Run 'fs' to organize files." -ForegroundColor White
Write-Host "      Run 'fs-undo' to rollback the last operation." -ForegroundColor White