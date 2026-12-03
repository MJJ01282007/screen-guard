param(
    [switch]$Dim,          # 同时把内置屏背光压到 0（看起来全黑，但画面信号仍在输出）
    [switch]$ExitOnMove,   # 鼠标一动就退出（临时挡屏用）
    [switch]$NoHint        # 不显示角落提示
)

# 全屏黑幕 —— 屏幕全黑、看起来像关机，但显示器仍在输出信号，
# 系统不判定"用户离开"，不会触发 DRS 冻结，对话/任务继续跑。
# 按 ESC 或单击退出，亮度自动恢复。

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ── 背光控制 ────────────────────────────────────────────────────────────
function Get-Brightness {
    try { (Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightness -ErrorAction Stop).CurrentBrightness }
    catch { $null }
}
function Set-Brightness([int]$v) {
    try {
        $m = Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorBrightnessMethods -ErrorAction Stop
        foreach ($x in $m) {
            Invoke-CimMethod -InputObject $x -MethodName WmiSetBrightness -Arguments @{ Timeout = 1; Brightness = $v } -ErrorAction Stop | Out-Null
        }
        return $true
    } catch { return $false }
}

$savedBrightness = $null
if ($Dim) {
    $savedBrightness = Get-Brightness
    if ($null -ne $savedBrightness) {
        $ok = Set-Brightness 0
        if ($ok) { Write-Verbose "背光已压到 0（原值 $savedBrightness）" }
    }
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

    # 任意键退出（黑屏看不见时也不会卡死）
    $f.Add_KeyDown({ param($src, $e) [System.Windows.Forms.Application]::Exit() })
    $f.Add_KeyPress({ param($src, $e) [System.Windows.Forms.Application]::Exit() })
    $f.Add_MouseDown({ param($src, $e) [System.Windows.Forms.Application]::Exit() })

    if ($ExitOnMove) {
        $script:lastPt = [System.Windows.Forms.Cursor]::Position
        $f.Add_MouseMove({
            param($src, $e)
            $p = [System.Windows.Forms.Cursor]::Position
            if ([math]::Abs($p.X - $script:lastPt.X) -gt 8 -or [math]::Abs($p.Y - $script:lastPt.Y) -gt 8) {
                [System.Windows.Forms.Application]::Exit()
            }
        })
    }

    if (-not $NoHint) {
        $lbl = New-Object System.Windows.Forms.Label
        $lbl.Text      = 'ESC'
        $lbl.ForeColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
        $lbl.BackColor = [System.Drawing.Color]::Black
        $lbl.Font      = New-Object System.Drawing.Font('Consolas', 9)
        $lbl.AutoSize  = $true
        $lbl.Location  = New-Object System.Drawing.Point(12, 10)
        $f.Controls.Add($lbl) | Out-Null
    }

    [void]$forms.Add($f)
}

foreach ($f in $forms) { $f.Show() }
foreach ($f in $forms) { $f.TopMost = $true }
if ($forms.Count -gt 0) { $forms[0].Activate() | Out-Null; $forms[0].Focus() | Out-Null }

try {
    [System.Windows.Forms.Application]::Run()
}
finally {
    # 无论如何都恢复亮度
    if ($Dim -and $null -ne $savedBrightness -and $savedBrightness -gt 0) {
        [void](Set-Brightness $savedBrightness)
    }
    foreach ($f in $forms) { $f.Dispose() }
}



