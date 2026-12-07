$toolDir = $PSScriptRoot
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")

if ($userPath -split ';' -contains $toolDir) {
  $newPath = ($userPath -split ';' | Where-Object { $_ -ne $toolDir }) -join ';'
  [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
  Write-Host "✅ 已从环境变量中移除: $toolDir" -ForegroundColor Green
}

$batPath = Join-Path $toolDir "fs.bat"
if (Test-Path $batPath) {
  Remove-Item $batPath -Force
  Write-Host "✅ 已删除快捷启动命令: fs.bat" -ForegroundColor Green
}