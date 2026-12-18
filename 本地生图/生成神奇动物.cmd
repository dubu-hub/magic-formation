@echo off
setlocal
if not defined COMFY_ZXT set "COMFY_ZXT=E:\ComfyUI\ZXT"
set "PYTHONPATH=%COMFY_ZXT%\ComfyUI\.venv\Lib\site-packages"
set "PYTHONNOUSERSITE=1"
set "PYTHONUTF8=1"
"%COMFY_ZXT%\standalone-env\python.exe" -B "%~dp0render_creatures.py" %*
if errorlevel 1 (
    echo Could not render cards. Check the messages above.
    if "%~1"=="" pause
    exit /b 1
)
if "%~1"=="" pause
