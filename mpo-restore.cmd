@echo off
chcp 65001 >nul
rem 还原 MPO 设置（删除 OverlayTestMode）
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

reg delete "HKLM\SOFTWARE\Microsoft\Windows\Dwm" /v OverlayTestMode /f >nul 2>&1
if %errorlevel%==0 (
    echo [OK] MPO 已还原为系统默认，重启后生效。
) else (
    echo [INFO] 该值本来就不存在。
)
timeout /t 3 >nul
