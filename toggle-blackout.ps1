param(
    [switch]$NoDim    # 不灭背光，只盖黑幕
)

# ── 一键黑屏 / 一键恢复（同一个键来回切）────────────────────────────────
# 第一次按：进入黑屏（黑幕 + 背光归零），显示器信号照常输出，对话继续跑
# 再按一次：退出黑屏，恢复画面与亮度
# 也可以直接按任意键 / 点鼠标退出

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$mutexName = 'Global\DSH_Blackout'
$eventName = 'Global\DSH_BlackoutExit'

$created = $false
$mutex = New-Object System.Threading.Mutex($false, $mutexName, [ref]$created)

# ── 已经有实例在跑 → 说明现在是黑屏状态，通知它退出 ──────────────────────
if (-not $created) {
    try {
        $ev = [System.Threading.EventWaitHandle]::OpenExisting($eventName)
        [void]$ev.Set()
        $ev.Dispose()
    } catch { }
    $mutex.Dispose()
    return
}

# ── 成为黑屏实例 ─────────────────────────────────────────────────────────
$exitEv = New-Object System.Threading.EventWaitHandle(
    $false, [System.Threading.EventResetMode]::AutoReset, $eventName)

function Get-Brightness {
    try { (Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightness -ErrorAction Stop).CurrentBrightness }
    catch { $null }
}
function Set-Brightness([int]$v) {
    try {
        $m = Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightnessMethods -ErrorAction Stop
        foreach ($x in $m) {
            Invoke-CimMethod -InputObject $x -MethodName WmiSetBrightness `
                -Arguments @{ Timeout = 1; Brightness = $v } -ErrorAction Stop | Out-Null
        }
    } catch { }
}

$savedBrightness = $null
if (-not $NoDim) {
    $savedBrightness = Get-Brightness
    if ($null -ne $savedBrightness) { Set-Brightness 0 }
}

[System.Windows.Forms.Application]::EnableVisualStyles()
$forms = New-Object System.Collections.ArrayList

foreach ($scr in [System.Windows.Forms.Screen]::AllScreens) {
    $f = New-Object System.Windows.Forms.Form
    $f.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $f.StartPosition   = [System.Windows.Forms.FormStartPosition]::Manual
    $f.Bounds          = $scr.Bounds
    $f.BackColor       = [System.Drawing.Color]::Black
    $f.TopMost         = $true
    $f.ShowInTaskbar   = $false
    $f.KeyPreview      = $true
    $f.Cursor          = [System.Windows.Forms.Cursors]::Default

    # 任意键 / 任意鼠标键 → 退出（黑屏看不见也不会卡死）
    $f.Add_KeyDown({ param($s, $e) [System.Windows.Forms.Application]::Exit() })
    $f.Add_KeyPress({ param($s, $e) [System.Windows.Forms.Application]::Exit() })
    $f.Add_MouseDown({ param($s, $e) [System.Windows.Forms.Application]::Exit() })

    [void]$forms.Add($f)
}

# 监听"再按一次热键"的退出信号
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 150
$timer.Add_Tick({ if ($exitEv.WaitOne(0)) { [System.Windows.Forms.Application]::Exit() } })
$timer.Start()

foreach ($f in $forms) { $f.Show() }
foreach ($f in $forms) { $f.TopMost = $true }
if ($forms.Count -gt 0) { $forms[0].Activate() | Out-Null; $forms[0].Focus() | Out-Null }

try {
    [System.Windows.Forms.Application]::Run()
}
finally {
    $timer.Stop()
    if (-not $NoDim -and $null -ne $savedBrightness -and $savedBrightness -gt 0) {
        Set-Brightness $savedBrightness
    }
    foreach ($f in $forms) { $f.Dispose() }
    $exitEv.Dispose()
    try { $mutex.ReleaseMutex() } catch { }
    $mutex.Dispose()
}

