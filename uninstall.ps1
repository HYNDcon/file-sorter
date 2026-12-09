# ==========================================
# FileSorter Uninstaller
# Usage: Right-click -> Run with PowerShell, or execute .\uninstall.ps1 in terminal.
# ==========================================

$ErrorActionPreference = "Stop"
$toolDir = $PSScriptRoot

Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "  FileSorter Environment Cleanup" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan

# 1. Get current user PATH
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")

# 2. Remove tool directory from PATH
if ($userPath -split ';' -contains $toolDir) {
  $newPath = ($userPath -split ';' | Where-Object { $_ -ne $toolDir }) -join ';'
  [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
  Write-Host "`n[OK] Removed from user PATH: $toolDir" -ForegroundColor Green
}
else {
  Write-Host "`n[INFO] Tool directory is not in user PATH. Skipping PATH cleanup." -ForegroundColor Yellow
}

# 3. Remove fs.bat
$batPath = Join-Path $toolDir "fs.bat"
if (Test-Path $batPath) {
  Remove-Item $batPath -Force
  Write-Host "[OK] Removed shortcut: fs.bat" -ForegroundColor Green
}
else {
  Write-Host "[INFO] Shortcut not found: fs.bat" -ForegroundColor Yellow
}

# 4. Remove fs-undo.bat
$undoBatPath = Join-Path $toolDir "fs-undo.bat"
if (Test-Path $undoBatPath) {
  Remove-Item $undoBatPath -Force
  Write-Host "[OK] Removed shortcut: fs-undo.bat" -ForegroundColor Green
}
else {
  Write-Host "[INFO] Shortcut not found: fs-undo.bat" -ForegroundColor Yellow
}

# 5. Done
Write-Host "`n[SUCCESS] Uninstallation complete!" -ForegroundColor Cyan
Write-Host "[TIP] Please open a NEW terminal window to apply the environment changes." -ForegroundColor Yellow