' silent launcher for hotkey-watchdog.ps1 (wscript, no console)
Option Explicit
Dim sh, base, cmd
Set sh = CreateObject("WScript.Shell")
base = Left(WScript.ScriptFullName, InStrRev(WScript.ScriptFullName, "\"))
cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & base & "hotkey-watchdog.ps1"""
sh.Run cmd, 0, False
