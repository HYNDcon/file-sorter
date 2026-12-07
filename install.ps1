# ==========================================
# FileSorter 一键安装/环境变量配置脚本
# 运行方式：右键 -> 使用 PowerShell 运行，或在终端执行 .\install.ps1
# ==========================================

$ErrorActionPreference = "Stop"
$toolDir = $PSScriptRoot

Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "  FileSorter 环境配置助手" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan

# 1. 获取当前用户的环境变量 PATH
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")

# 2. 检查是否已经添加过
if ($userPath -split ';' -contains $toolDir) {
  Write-Host "`n✅ 检测到工具目录已在环境变量中，无需重复添加。" -ForegroundColor Green
}
else {
  Write-Host "`n📂 正在将工具目录加入用户环境变量..." -ForegroundColor Yellow
  Write-Host "   路径: $toolDir" -ForegroundColor DarkGray
    
  # 拼接新的 PATH（防止原 PATH 为空）
  if ([string]::IsNullOrWhiteSpace($userPath)) {
    $newPath = $toolDir
  }
  else {
    $newPath = $userPath.TrimEnd(';') + ";" + $toolDir
  }
    
  # 写入用户环境变量（不需要管理员权限）
  [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
  Write-Host "✅ 环境变量已更新！" -ForegroundColor Green
}

# 3. 生成 .bat 套壳，绕过执行策略并支持简写 fs
$batPath = Join-Path $toolDir "fs.bat"
$batContent = @"
@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0FileSorter.ps1" %*
"@

if (-not (Test-Path $batPath)) {
  Set-Content -Path $batPath -Value $batContent -Encoding ASCII
  Write-Host "✅ 已生成快捷启动命令: fs.bat" -ForegroundColor Green
}
else {
  Write-Host "✅ 快捷启动命令已存在: fs.bat" -ForegroundColor Green
}

Write-Host "`n🎉 安装完成！" -ForegroundColor Cyan
Write-Host "💡 请重新打开一个终端窗口（让环境变量生效），然后直接输入：" -ForegroundColor Yellow
Write-Host "   fs" -ForegroundColor White
Write-Host "`n就可以在任何文件夹下呼出 FileSorter 了。" -ForegroundColor Yellow