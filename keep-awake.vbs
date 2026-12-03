' ????????????????????? + ???????
Set sh = CreateObject("WScript.Shell")
base = Left(WScript.ScriptFullName, InStrRev(WScript.ScriptFullName, "\"))
cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & base & "keep-awake.ps1"" -Apply -Watch"
sh.Run cmd, 0, False



