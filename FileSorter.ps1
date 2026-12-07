# ==========================================
# FolderPilot - 智能文件归集小工具
# 使用方式：在目标文件夹右键“在终端中打开”，直接运行本脚本
# ==========================================

. (Join-Path $PSScriptRoot "modules\Guard.ps1")
. (Join-Path $PSScriptRoot "modules\Validation.ps1")
. (Join-Path $PSScriptRoot "modules\FileMover.ps1")
. (Join-Path $PSScriptRoot "modules\UI.ps1")

# 自动把“当前打开终端所在的文件夹”当成要整理的目录
$currentDir = (Get-Location).ProviderPath
$sourceDir = $currentDir
$targetDir = $currentDir

Write-Host "📂 当前所在文件夹：$sourceDir" -ForegroundColor Cyan

# 1. 安全检查：拦住危险目录和工具自身目录
$guard = Test-PathSafety -Path $sourceDir -ToolRoot $PSScriptRoot
if (-not $guard.Success) {
  Write-Host "❌ $($guard.Message)" -ForegroundColor Red
  exit 1
}

# 2. 让用户选规则文件（输序号，或直接回车用默认）
$listDir = Join-Path $PSScriptRoot "list"
$selected = Select-RuleList -ListDir $listDir
if (-not $selected.Success) {
  Write-Host "❌ $($selected.Message)" -ForegroundColor Red
  exit 1
}
$selectedList = $selected.Path
Write-Host "✅ 已选择规则：$(Split-Path $selectedList -Leaf)" -ForegroundColor Green

# 3. 检查规则文件有没有写错 / 冲突（带 MD5 缓存）
Write-Host "`n🛡️ 正在检查规则和目标文件夹..." -ForegroundColor Cyan
$check1 = Test-ListRules -ListPath $selectedList
if (-not $check1.Success) {
  Write-Host "❌ 规则检查失败：$($check1.Message)" -ForegroundColor Red
  exit 1
}

# 4. 检查当前目录下是否已经有同名文件夹，防止误覆盖
$check2 = Test-TargetConflicts -TargetDir $targetDir -Rules $check1.Rules
if (-not $check2.Success) {
  Write-Host "❌ 目标冲突：$($check2.Message)" -ForegroundColor Red
  Write-Host "💡 请先把上面提到的同名文件夹移走或改名，再重新运行。" -ForegroundColor Yellow
  exit 1
}

# 5. MD5 跳过检查：规则和目录都没变，直接跳过，避免重复折腾
$runMd5 = Get-RunStateMd5 -SourceDir $sourceDir -TargetDir $targetDir -ListHash $check1.ListHash
$stateKey = ([System.BitConverter]::ToString(
    [System.Security.Cryptography.MD5]::Create().ComputeHash(
      [System.Text.Encoding]::UTF8.GetBytes(
        "$([System.IO.Path]::GetFullPath($sourceDir).ToLowerInvariant())|$([System.IO.Path]::GetFullPath($targetDir).ToLowerInvariant())"
      )
    )
  ) -replace '-', '')
$stateFile = Join-Path ([System.IO.Path]::GetTempPath()) "FolderPilot_Run_$stateKey.txt"

$lastMd5 = if (Test-Path -LiteralPath $stateFile -PathType Leaf) {
  (Get-Content -LiteralPath $stateFile -Raw).Trim()
}
else {
  ""
}

if ($lastMd5 -eq $runMd5) {
  Write-Host "`n⏭️ 规则和当前文件夹内容都没变化（MD5 一致），已自动跳过整理。" -ForegroundColor Yellow
  $rerun = (Read-Host "如果刚才手动改过文件想再跑一遍，输入 y 回车，其他键直接退出").Trim()
  if ($rerun -notin @("y", "Y")) {
    exit 0
  }
}

# 6. 正式开始整理
Write-Host "`n🚀 开始归集文件..." -ForegroundColor Green
$moveResult = Invoke-FileClassification -SourceDir $sourceDir -TargetDir $targetDir -Rules $check1.Rules
Set-Content -LiteralPath $stateFile -Value $runMd5 -Encoding ASCII
Show-SummaryReport -Result $moveResult