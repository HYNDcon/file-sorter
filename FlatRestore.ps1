# ==========================================
# FileSorter Flat Restore Script
# Purpose: Move files from subdirectories back into the current root directory
# ==========================================

$rootDir = (Get-Location).ProviderPath
Write-Host "[INFO] Preparing to restore files from subdirectories to: $rootDir" -ForegroundColor Cyan

# 1. Get all non-hidden subdirectories under the root directory
$subDirs = @(Get-ChildItem -Path $rootDir -Directory | Where-Object { $_.Name -notlike ".*" })

if ($subDirs.Count -eq 0) {
  Write-Host "[WARN] No subdirectories found in the current directory. Nothing to restore." -ForegroundColor Yellow
  exit 0
}

$restoredCount = 0
$errorCount = 0

# 2. Iterate through each subdirectory
foreach ($dir in $subDirs) {
  $files = @(Get-ChildItem -Path $dir.FullName -File -Recurse)

  foreach ($file in $files) {
    $destPath = Join-Path $rootDir $file.Name

    # 3. Avoid overwriting existing files in the root directory
    if (Test-Path $destPath) {
      $baseName = $file.BaseName
      $ext = $file.Extension
      do {
        $destPath = Join-Path $rootDir "$baseName`_restored_$(Get-Random -Minimum 1000 -Maximum 9999)$ext"
      } while (Test-Path $destPath)
    }

    try {
      # 4. Move the file back to the root directory
      Move-Item -Path $file.FullName -Destination $destPath -Force -ErrorAction Stop
      $restoredCount++
      Write-Host "[OK] Restored: $($file.Name) -> root" -ForegroundColor Gray
    }
    catch {
      $errorCount++
      Write-Host "[ERROR] Failed to restore: $($file.Name) - $($_.Exception.Message)" -ForegroundColor Red
    }
  }

  # 5. Clean up empty subdirectories from deepest to shallowest, then check $dir
  Get-ChildItem -Path $dir.FullName -Directory -Recurse |
  Sort-Object { $_.FullName.Length } -Descending |
  ForEach-Object {
    if (@(Get-ChildItem -Path $_.FullName -Force).Count -eq 0) {
      Remove-Item -Path $_.FullName -Force
    }
  }

  if (@(Get-ChildItem -Path $dir.FullName -Force).Count -eq 0) {
    Remove-Item -Path $dir.FullName -Force
    Write-Host "[CLEAN] Removed empty directory: $($dir.Name)" -ForegroundColor DarkGray
  }
  else {
    Write-Host "[SKIP] Kept non-empty directory: $($dir.Name)" -ForegroundColor Yellow
  }
}

# 6. Print summary report
Write-Host "`n------------------------------------------" -ForegroundColor DarkGray
Write-Host " Restore complete." -ForegroundColor Cyan
Write-Host " Restored: $restoredCount item(s)" -ForegroundColor Green
Write-Host " Errors:   $errorCount item(s)" -ForegroundColor Red
Write-Host "------------------------------------------" -ForegroundColor DarkGray