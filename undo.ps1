# ==========================================
# FileSorter Undo Script
# Usage: Run this script in the directory you just organized.
# ==========================================

$ErrorActionPreference = "Stop"
$currentDir = (Get-Location).ProviderPath
$undoLogPath = Join-Path $currentDir ".file_sorter_undo.json"

# 1. Check if the undo log exists
if (-not (Test-Path $undoLogPath)) {
  Write-Host "`n[ERROR] Undo log not found. The directory may not have been organized, or the log has been removed." -ForegroundColor Red
  exit 1
}

Write-Host "`n[INFO] Reading undo log and preparing to rollback..." -ForegroundColor Cyan

# 2. Read the undo log
try {
  $log = Get-Content $undoLogPath -Raw -Encoding UTF8 | ConvertFrom-Json
}
catch {
  Write-Host "[ERROR] Undo log is corrupted and cannot be read." -ForegroundColor Red
  exit 1
}

$restoredCount = 0
$errorCount = 0
$deletedDirsCount = 0

# 3. Move files back to their original locations
if ($log.FileOperations) {
  foreach ($op in $log.FileOperations) {
    $finalPath = $op.DestinationPath
    $originalPath = $op.OriginalPath
        
    if (Test-Path $finalPath) {
      try {
        if (Test-Path $originalPath) {
          $baseName = [System.IO.Path]::GetFileNameWithoutExtension($originalPath)
          $ext = [System.IO.Path]::GetExtension($originalPath)
          $originalPath = Join-Path (Split-Path $originalPath -Parent) "$baseName`_undo_$(Get-Random -Minimum 1000 -Maximum 9999)$ext"
        }
        Move-Item -Path $finalPath -Destination $originalPath -Force -ErrorAction Stop
        $restoredCount++
        Write-Host "[MOVED] Restored: $([System.IO.Path]::GetFileName($finalPath))" -ForegroundColor Gray
      }
      catch {
        $errorCount++
        Write-Host "[ERROR] Failed to restore: $([System.IO.Path]::GetFileName($finalPath)) - $($_.Exception.Message)" -ForegroundColor Red
      }
    }
    else {
      Write-Host "[WARN] File not found (may have been moved manually): $([System.IO.Path]::GetFileName($finalPath))" -ForegroundColor Yellow
    }
  }
}

# 4. Remove directories created by the sorting script
if ($log.CreatedDirectories) {
  foreach ($dir in $log.CreatedDirectories) {
    if (Test-Path $dir) {
      # Only delete if the directory is empty
      $remainingItems = Get-ChildItem -Path $dir -Recurse -Force -ErrorAction SilentlyContinue
      if ($remainingItems.Count -eq 0) {
        Remove-Item -Path $dir -Force -Recurse
        $deletedDirsCount++
        Write-Host "[CLEAN] Removed empty directory: $([System.IO.Path]::GetFileName($dir))" -ForegroundColor DarkGray
      }
      else {
        Write-Host "[SKIP] Directory not empty, skipped removal: $([System.IO.Path]::GetFileName($dir))" -ForegroundColor Yellow
      }
    }
  }
}

# 5. Delete the undo log to prevent duplicate rollbacks
Remove-Item -Path $undoLogPath -Force -ErrorAction SilentlyContinue

# 6. Output the summary report
Write-Host "`n------------------------------------------" -ForegroundColor DarkGray
Write-Host " Rollback complete." -ForegroundColor Cyan
Write-Host " Restored files:  $restoredCount item(s)" -ForegroundColor Green
Write-Host " Removed dirs:    $deletedDirsCount item(s)" -ForegroundColor Green
Write-Host " Errors:          $errorCount item(s)" -ForegroundColor Red
Write-Host "------------------------------------------" -ForegroundColor DarkGray