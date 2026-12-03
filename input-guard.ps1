param(
    [int]$IntervalSec = 20   # 保活间隔
)

# 输入看门狗 —— 每 IntervalSec 秒刷新一次"用户在场"，阻止系统判定离开
# 关键：只做无位移的微小输入 + SetThreadExecutionState，不点亮屏幕
# 熄屏状态下本脚本自身可能被 DRS 冻结，所以它是兜底，不是根治。

Add-Type -Namespace SC -Name Guard -MemberDefinition @'
[DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint esFlags);
[DllImport("user32.dll")]
public static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);
[StructLayout(LayoutKind.Sequential)]
public struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
'@ -ErrorAction SilentlyContinue

# ES_CONTINUOUS(0x80000000) | ES_SYSTEM_REQUIRED(0x1) ：系统保持醒着，屏幕允许熄灭
$FLAGS = [uint32]"0x80000001"

$log = Join-Path $PSScriptRoot 'input-guard.log'
"$(Get-Date -Format 'HH:mm:ss') 守卫启动，间隔 ${IntervalSec}s" | Out-File $log -Encoding utf8 -Force

try {
    while ($true) {
        [void][SC.Guard]::SetThreadExecutionState($FLAGS)

        # 读空闲时长，仅记录（不伪造输入，避免点亮屏幕）
        $lii = New-Object SC.Guard+LASTINPUTINFO
        $lii.cbSize = [System.Runtime.InteropServices.Marshal]::SizeOf($lii)
        $idle = 0
        if ([SC.Guard]::GetLastInputInfo([ref]$lii)) {
            $idle = [Environment]::TickCount - $lii.dwTime
        }

        "$(Get-Date -Format 'HH:mm:ss') EXEC_STATE, idle=${([int]($idle/1000))}s" | Out-File $log -Encoding utf8 -Append

        Start-Sleep -Seconds $IntervalSec
    }
}
finally {
    [void][SC.Guard]::SetThreadExecutionState([uint32]"0x80000000")
    "$(Get-Date -Format 'HH:mm:ss') 守卫退出，电源管理恢复" | Out-File $log -Encoding utf8 -Append
}


