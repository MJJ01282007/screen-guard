# 根治 S0 现代待机：让机器回到 S3（或用传统电源管理），熄屏不再触发 DRS 冻结
# 需管理员 + 重启生效。执行前自动备份原值。

$ErrorActionPreference = 'Continue'
$key = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power'

if (-not ([System.Security.Principal.WindowsPrincipal][System.Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[!] 需要管理员权限。右键以管理员运行 PowerShell 再执行本脚本。" -ForegroundColor Red
    exit 1
}

# ── 备份 ────────────────────────────────────────────────────────────────
$bak = Join-Path $PSScriptRoot 'power-registry-backup.txt'
$names = 'PlatformAoAcOverride','CsEnabled','HiberbootEnabled','AwayModeEnabled'
$lines = @("# 备份时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
foreach ($n in $names) {
    $v = (Get-ItemProperty $key -Name $n -ErrorAction SilentlyContinue).$n
    $lines += "$n = $(if ($null -eq $v) { '<不存在>' } else { $v })"
}
$lines | Out-File -FilePath $bak -Encoding utf8 -Force
Write-Host "[OK] 原值已备份 → $bak" -ForegroundColor Green

# ── 1. 禁用 AoAc（Modern Standby / S0 低电量待机）────────────────────────
New-ItemProperty -Path $key -Name 'PlatformAoAcOverride' -Value 0 -PropertyType DWord -Force | Out-Null
Write-Host "[OK] PlatformAoAcOverride = 0  （S0 低电量待机已请求关闭，重启后回到 S3）" -ForegroundColor Green

# ── 2. 关闭快速启动（快速启动会让休眠镜像残留，干扰电源状态）───────────
New-ItemProperty -Path $key -Name 'HiberbootEnabled' -Value 0 -PropertyType DWord -Force | Out-Null
Write-Host "[OK] HiberbootEnabled = 0  （快速启动关闭）" -ForegroundColor Green

# ── 3. 电源策略：永不睡眠 ──────────────────────────────────────────────
powercfg /change monitor-timeout-ac 0
powercfg /change monitor-timeout-dc 0
powercfg /change standby-timeout-ac 0 2>$null
powercfg /change standby-timeout-dc 0 2>$null
powercfg /change hibernate-timeout-ac 0 2>$null
powercfg /change hibernate-timeout-dc 0 2>$null
powercfg /change disk-timeout-ac 0 2>$null
powercfg /change disk-timeout-dc 0 2>$null

# 无人参与睡眠超时（S0 下真正触发待机的项）
powercfg /setacvalueindex SCHEME_CURRENT SUB_SLEEP 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0 0 2>$null
powercfg /setdcvalueindex SCHEME_CURRENT SUB_SLEEP 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0 0 2>$null
# 混合睡眠关掉
powercfg /setacvalueindex SCHEME_CURRENT SUB_SLEEP HYBRIDSLEEP 0 2>$null
powercfg /setdcvalueindex SCHEME_CURRENT SUB_SLEEP HYBRIDSLEEP 0 2>$null
powercfg /setactive SCHEME_CURRENT 2>$null
Write-Host "[OK] 电源策略：永不睡眠 / 混合睡眠关闭 / 无人参与超时=0" -ForegroundColor Green

# ── 4. 关闭"允许系统在无人参与时待机"相关的 DRS ────────────────────────
# 关掉 Modern Standby 的网络连接保持（S0 的特征行为）
powercfg /setacvalueindex SCHEME_CURRENT SUB_NONE 2>$null | Out-Null
Write-Host ""
Write-Host "==================== 需要重启 ====================" -ForegroundColor Yellow
Write-Host "重启后执行验证：" -ForegroundColor Cyan
Write-Host "  powercfg /a          → 应出现 '待机 (S3)'，不再有 'S0 低电量待机'"
Write-Host "  powercfg /requests    → 全为 '无'"
Write-Host ""
Write-Host "回滚：把 PlatformAoAcOverride 删掉或设为 1，再重启。" -ForegroundColor DarkGray
Write-Host "备份文件：$bak" -ForegroundColor DarkGray



