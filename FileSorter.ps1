# ==========================================
# FileSorter - 极简文件整理工具
# 使用方式：在目标文件夹右键“在终端中打开”，直接运行
# ==========================================

$ErrorActionPreference = "Stop"

# 引入模块
. (Join-Path $PSScriptRoot "modules\Guard.ps1")
. (Join-Path $PSScriptRoot "modules\Validation.ps1")
. (Join-Path $PSScriptRoot "modules\FileMover.ps1")
. (Join-Path $PSScriptRoot "modules\UI.ps1")

# 1. 初始化路径
$sourceDir = (Get-Location).ProviderPath
$targetDir = $sourceDir  # 直出模式：直接在当目录建文件夹
Write-Host "`n📂 当前所在文件夹：$sourceDir" -ForegroundColor Cyan

# 2. 安全检查：拦住危险目录和工具自身目录
$guard = Test-PathSafety -Path $sourceDir -ToolRoot $PSScriptRoot
if (-not $guard.Success) {
  Write-Host "❌ $($guard.Message)" -ForegroundColor Red
  exit 1
}

# 3. 让用户选规则文件
$listDir = Join-Path $PSScriptRoot "list"
$selected = Select-RuleList -ListDir $listDir
if (-not $selected.Success) {
  Write-Host "❌ $($selected.Message)" -ForegroundColor Red
  exit 1
}
$selectedList = $selected.Path
Write-Host "✅ 已选择规则：$(Split-Path $selectedList -Leaf)" -ForegroundColor Green

# 4. 检查规则文件
Write-Host "`n🛡️ 正在检查规则和目标文件夹..." -ForegroundColor Cyan
$check1 = Test-ListRules -ListPath $selectedList
if (-not $check1.Success) {
  Write-Host "❌ 规则检查失败：$($check1.Message)" -ForegroundColor Red
  exit 1
}
if (-not $check1.Rules -or $check1.Rules.Count -eq 0) {
  Write-Host "❌ 规则解析结果为空！" -ForegroundColor Red
  exit 1
}

# 5. 检查目标文件夹冲突
$check2 = Test-TargetConflicts -TargetDir $targetDir -Rules $check1.Rules
if (-not $check2.Success) {
  Write-Host "❌ 目标冲突：$($check2.Message)" -ForegroundColor Red
  Write-Host "💡 请先把上面提到的同名文件夹移走或改名，再重新运行。" -ForegroundColor Yellow
  exit 1
}

# 6. 正式开始整理
Write-Host "`n🚀 开始归集文件..." -ForegroundColor Green
$moveResult = Invoke-FileClassification -SourceDir $sourceDir -TargetDir $targetDir -Rules $check1.Rules

# 7. 输出报告
Show-SummaryReport -Result $moveResult