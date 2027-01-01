@echo off
setlocal
cd /d "%~dp0" || exit /b 1
where pyw.exe >nul 2>nul
if errorlevel 1 (
    echo Clash4K needs Python 3.11 or newer with Tk and the Windows launcher.
    echo Install Python for Windows, then run Clash4K.cmd again.
    pause
    exit /b 1
)
if exist "Clash4K.pyzw" (
    start "" pyw.exe -3 -B "Clash4K.pyzw"
) else (
    start "" pyw.exe -3 -B -m c4k.launcher
)
