param(
    [string]$Action = (Join-Path $PSScriptRoot 'toggle-blackout.vbs'),
    [string]$Log    = (Join-Path $PSScriptRoot 'hotkey-daemon.log'),
    [switch]$NoRegister
)

$ErrorActionPreference = 'Stop'

function Write-Log([string]$m) {
    try {
        if ((Test-Path $Log) -and ((Get-Item $Log).Length -gt 262144)) {
            Move-Item $Log "$Log.1" -Force -ErrorAction SilentlyContinue
        }
        "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $m" | Add-Content -Path $Log -Encoding UTF8
    } catch { }
}

try {
    Write-Log "start pid=$PID"

    $created = $false
    $mutex = New-Object System.Threading.Mutex($false, 'Global\DSH_HotkeyDaemon', [ref]$created)
    if (-not $created) { Write-Log 'another instance already running, exit'; return }

    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    $src = @'
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class DshHotkeyForm : Form
{
    [DllImport("user32.dll", SetLastError = true)]
    static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

    [DllImport("user32.dll", SetLastError = true)]
    static extern bool UnregisterHotKey(IntPtr hWnd, int id);

    const int WM_HOTKEY = 0x0312;

    public bool Registered = false;
    public int LastError = 0;
    public string ActionPath = "";
    public Action<string> LogFn = null;

    DateTime lastFire = DateTime.MinValue;
    int fireCount = 0;

    public DshHotkeyForm()
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual;
        Bounds = new System.Drawing.Rectangle(-32000, -32000, 1, 1);
        Opacity = 0;
        Load += OnLoad;
    }

    public void TryRegister()
    {
        if (Registered) return;
        // MOD_ALT(1) | MOD_CONTROL(2) | MOD_NOREPEAT(0x4000) , B key
        Registered = RegisterHotKey(Handle, 1, 0x4003, 0x42);
        if (Registered) { LastError = 0; if (LogFn != null) LogFn("register ok handle=0x" + Handle.ToInt64().ToString("X")); }
        else { LastError = Marshal.GetLastWin32Error(); if (LogFn != null) LogFn("register FAILED err=" + LastError); }
    }

    void OnLoad(object sender, EventArgs e) { TryRegister(); }

    protected override void WndProc(ref Message m)
    {
        if (m.Msg == WM_HOTKEY && m.WParam.ToInt32() == 1)
        {
            // debounce: ignore repeats within 800ms
            var now = DateTime.UtcNow;
            if ((now - lastFire).TotalMilliseconds >= 800)
            {
                lastFire = now;
                fireCount++;
                try
                {
                    var psi = new ProcessStartInfo("wscript.exe", "\"" + ActionPath + "\"");
                    psi.UseShellExecute = true;
                    psi.WindowStyle = ProcessWindowStyle.Hidden;
                    Process.Start(psi);
                    if (LogFn != null && (fireCount <= 5 || fireCount % 20 == 0)) LogFn("fired #" + fireCount);
                }
                catch (Exception ex) { if (LogFn != null) LogFn("fire failed: " + ex.Message); }
            }
        }
        base.WndProc(ref m);
    }
}
'@

    Add-Type -TypeDefinition $src -ReferencedAssemblies 'System.Windows.Forms', 'System.Drawing'

    $form = New-Object DshHotkeyForm
    $form.ActionPath = $Action
    $form.LogFn = { param($s) Write-Log $s }.GetNewClosure()

    if ($NoRegister) {
        $form.Show()
        Write-Log "selftest window=0x$($form.Handle.ToInt64().ToString('X'))"
        Start-Sleep -Seconds 15
        $form.Close()
        return
    }

    $form.Show()
    Write-Log ("READY pid=$PID handle=0x$($form.Handle.ToInt64().ToString('X')) registered=$($form.Registered) err=$($form.LastError)")

    # self-check every 20s
    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 20000
    $timer.Add_Tick({ $form.TryRegister() })
    $timer.Start()

    [System.Windows.Forms.Application]::Run($form)
    Write-Log 'daemon stopped'
}
catch {
    Write-Log ("EXCEPTION: " + $_.Exception.Message)
}
