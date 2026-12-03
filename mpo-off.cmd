@echo off
chcp 65001 >nul
rem 关闭 MPO（Multi-Plane Overlay）—— 全屏游戏闪黑/闪烁的常见元凶
rem 需要管理员权限，会自动提权；改完重启生效；恢复用 mpo-restore.cmd

net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

reg add "HKLM\SOFTWARE\Microsoft\Windows\Dwm" /v OverlayTestMode /t REG_DWORD /d 5 /f >nul
if %errorlevel%==0 (
    echo [OK] MPO 已关闭，重启后生效。
) else (
    echo [FAIL] 写入失败。
)
timeout /t 3 >nul
