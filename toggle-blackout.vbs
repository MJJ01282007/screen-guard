' Ò»¼üºÚÆÁÇÐ»»£¨ÎÞ´°¿ÚÆô¶¯£©
Set sh = CreateObject("WScript.Shell")
base = Left(WScript.ScriptFullName, InStrRev(WScript.ScriptFullName, "\"))
cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & base & "toggle-blackout.ps1"""
sh.Run cmd, 0, False

