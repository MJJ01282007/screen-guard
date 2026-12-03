# 点亮显示器 —— 黑屏状态下按热键即可恢复画面
Add-Type -Namespace SC -Name Mon -MemberDefinition @'
[DllImport("user32.dll")]
public static extern IntPtr SendMessage(IntPtr hWnd, int Msg, IntPtr wParam, IntPtr lParam);
[DllImport("user32.dll")]
public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, System.UIntPtr dwExtraInfo);
'@ -ErrorAction SilentlyContinue

# SC_MONITORPOWER lParam -1 = 开
[SC.Mon]::SendMessage([IntPtr]0xFFFF, 0x0112, [IntPtr]0xF170, [IntPtr](-1)) | Out-Null

# 再补一次轻微鼠标事件，唤醒某些只在收到输入时才重开背光的显卡/驱动
[SC.Mon]::mouse_event(0x0001, 0, 0, 0, [System.UIntPtr]::Zero)  # MOUSEEVENTF_MOVE



