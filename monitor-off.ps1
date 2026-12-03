# 熄灭显示器 —— 只断显示链路，主机与所有进程继续全速运行
Add-Type -Namespace SC -Name Mon -MemberDefinition @'
[DllImport("user32.dll")]
public static extern IntPtr SendMessage(IntPtr hWnd, int Msg, IntPtr wParam, IntPtr lParam);
'@ -ErrorAction SilentlyContinue

# WM_SYSCOMMAND = 0x0112, SC_MONITORPOWER = 0xF170, lParam 2 = 关闭
[SC.Mon]::SendMessage([IntPtr]0xFFFF, 0x0112, [IntPtr]0xF170, [IntPtr]2) | Out-Null



