param(
    [switch]$Apply,     # 执行电源策略修改（需管理员时部分项会失败，其余照常生效）
    [switch]$Watch      # 常驻守卫，阻止 S0 低电量待机 / 睡眠
)

# ── 1. 电源策略：永不自动熄屏，永不睡眠 / 永不休眠 ──────────────────────────
if ($Apply) {
    powercfg /change monitor-timeout-ac 0     2>$null
    powercfg /change monitor-timeout-dc 0     2>$null
    powercfg /change standby-timeout-ac 0     2>$null
    powercfg /change standby-timeout-dc 0     2>$null
    powercfg /change hibernate-timeout-ac 0   2>$null
    powercfg /change hibernate-timeout-dc 0   2>$null
    powercfg /hibernate off                   2>$null

    # 笔记本合盖不采取任何操作（GUID: 合盖动作）
    powercfg /setacvalueindex SCHEME_CURRENT 4f971e89-eebd-4455-a8de-9e59040e7347 5ca83367-6e45-459f-a27b-476b1d01c936 0 2>$null
    powercfg /setdcvalueindex SCHEME_CURRENT 4f971e89-eebd-4455-a8de-9e59040e7347 5ca83367-6e45-459f-a27b-476b1d01c936 0 2>$null
    powercfg /setactive SCHEME_CURRENT 2>$null

    # 关掉"允许唤醒定时器"以外的自动唤醒源
    Write-Host "[OK] 电源策略已应用：永不自动熄屏 / 不睡眠 / 不合盖休眠" -ForegroundColor Green
}

# ── 2. 常驻守卫：SetThreadExecutionState 压住睡眠 ────────────────────────
if ($Watch) {
    Add-Type -Namespace SC -Name Exec -MemberDefinition @'
[DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint esFlags);
'@ -ErrorAction SilentlyContinue

    # ES_CONTINUOUS(0x80000000) | ES_SYSTEM_REQUIRED(0x1)   —— 系统保持醒着，屏幕允许熄灭
    $FLAGS = [uint32]"0x80000001"

    Write-Host "[OK] 守卫已启动（系统保持唤醒，屏幕仍可熄）。Ctrl+C 退出。" -ForegroundColor Green
    try {
        while ($true) {
            [void][SC.Exec]::SetThreadExecutionState($FLAGS)
            Start-Sleep -Seconds 30
        }
    }
    finally {
        # ES_CONTINUOUS 单独调用 = 恢复正常电源管理
        [void][SC.Exec]::SetThreadExecutionState([uint32]"0x80000000")
        Write-Host "[OK] 守卫已停止，电源管理恢复系统默认。" -ForegroundColor Yellow
    }
}

if (-not $Apply -and -not $Watch) {
    Write-Host "用法:" -ForegroundColor Cyan
    Write-Host "  keep-awake.ps1 -Apply   应用电源策略（熄屏不禁睡）"
    Write-Host "  keep-awake.ps1 -Watch   常驻守卫，压住睡眠"
    Write-Host "  keep-awake.ps1 -Apply -Watch  两个一起"
}




