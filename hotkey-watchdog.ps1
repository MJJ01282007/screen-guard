# 看门狗：守护进程不在就静默拉起（供每分钟的计划任务调用）
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$log  = Join-Path $root 'watchdog.log'
$ps1  = Join-Path $root 'hotkey-daemon.ps1'

$alive = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
         Where-Object { $_.CommandLine -match 'hotkey-daemon\.ps1' -and $_.CommandLine -notmatch 'NonInteractive' }

if ($alive) { exit 0 }

"$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  daemon missing -> restart" | Add-Content -Path $log -Encoding UTF8

Start-Process -FilePath 'powershell.exe' `
    -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-File',"`"$ps1`"" `
    -WindowStyle Hidden
