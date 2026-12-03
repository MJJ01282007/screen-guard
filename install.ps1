# 极简安装：桌面上只留一个按钮
$ErrorActionPreference = 'Stop'

$root    = Split-Path -Parent $MyInvocation.MyCommand.Path
$desktop = [Environment]::GetFolderPath('Desktop')
$ws      = New-Object -ComObject WScript.Shell

# 清掉之前建的所有旧快捷方式
$oldNames = '熄灭屏幕','点亮屏幕','全屏黑幕(ESC退出)','保持唤醒(防睡眠)',
            '推荐-全黑挡屏(灭背光)','全黑挡屏(仅遮罩)','熄灭屏幕-有风险','输入看门狗'
Get-ChildItem $desktop -Filter '*.lnk' -ErrorAction SilentlyContinue |
    Where-Object { $_.BaseName -in $oldNames } |
    Remove-Item -Force -ErrorAction SilentlyContinue

$vbs = Join-Path $root 'toggle-blackout.vbs'
$lnk = Join-Path $desktop '黑屏切换.lnk'

$sc = $ws.CreateShortcut($lnk)
$sc.TargetPath       = "$env:SystemRoot\System32\wscript.exe"
$sc.Arguments        = '"' + $vbs + '"'
$sc.WorkingDirectory = $root
$sc.WindowStyle      = 7
$sc.IconLocation     = "$env:SystemRoot\System32\shell32.dll,27"
$sc.Description      = '按一次黑屏，再按一次恢复'
$sc.Hotkey           = 'CTRL+ALT+B'
$sc.Save()

Write-Host "[OK] $lnk" -ForegroundColor Green
Write-Host "[OK] 热键 Ctrl+Alt+B  —— 按一次黑屏，再按一次恢复" -ForegroundColor Green

