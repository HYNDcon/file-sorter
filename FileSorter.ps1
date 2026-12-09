# ==========================================
# FileSorter - Minimalist File Organization Tool
# Usage: Right-click "Open in Terminal" inside the target folder, then run this script.
# ==========================================

$ErrorActionPreference = "Stop"

# Import modules
. (Join-Path $PSScriptRoot "modules\Guard.ps1")
. (Join-Path $PSScriptRoot "modules\Validation.ps1")
. (Join-Path $PSScriptRoot "modules\FileMover.ps1")
. (Join-Path $PSScriptRoot "modules\UI.ps1")

# 1. Initialize paths
$sourceDir = (Get-Location).ProviderPath
$targetDir = $sourceDir  # Flat mode: create categorized folders in the current directory
Write-Host "`n📂 Current Directory: $sourceDir" -ForegroundColor Cyan

# 2. Safety Check: Block dangerous directories and the tool's own root directory
$guard = Test-PathSafety -Path $sourceDir -ToolRoot $PSScriptRoot
if (-not $guard.Success) {
  Write-Host "❌ $($guard.Message)" -ForegroundColor Red
  exit 1
}

# 3. Prompt user to select a rule file
$listDir = Join-Path $PSScriptRoot "list"
$selected = Select-RuleList -ListDir $listDir
if (-not $selected.Success) {
  Write-Host "❌ $($selected.Message)" -ForegroundColor Red
  exit 1
}
$selectedList = $selected.Path
Write-Host "✅ Selected rule: $(Split-Path $selectedList -Leaf)" -ForegroundColor Green

# 4. Validate the rule file
Write-Host "`n🛡️ Validating rules and target folders..." -ForegroundColor Cyan
$check1 = Test-ListRules -ListPath $selectedList
if (-not $check1.Success) {
  Write-Host "❌ Rule validation failed: $($check1.Message)" -ForegroundColor Red
  exit 1
}
if (-not $check1.Rules -or $check1.Rules.Count -eq 0) {
  Write-Host "❌ Rule parsing resulted in an empty set!" -ForegroundColor Red
  exit 1
}

# 6. Start organizing files
Write-Host "`n🚀 Starting file organization..." -ForegroundColor Green
$moveResult = Invoke-FileClassification -SourceDir $sourceDir -TargetDir $targetDir -Rules $check1.Rules

# 7. Output report
Show-SummaryReport -Result $moveResult