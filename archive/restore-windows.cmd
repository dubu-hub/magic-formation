@echo off
setlocal
chcp 65001 >nul
set "SRC=%~dp0."
if not "%~1"=="" set "SRC=%~f1"
if "%~1"=="" if exist "%~dp0..\GitHub归档-20261218\snapshot.json.xz" set "SRC=%~dp0..\GitHub归档-20261218"
set "PYBIN="
for /f "delims=" %%N in ('where.exe node.exe 2^>nul') do if exist "%%~dpN..\..\python\python.exe" set "PYBIN=%%~dpN..\..\python\python.exe"
if defined PYBIN goto bundled
where.exe py.exe >nul 2>nul
if errorlevel 1 goto standard
py -3 -X utf8 "%~dp0restore.py" --source "%SRC%"
goto done
:standard
python.exe -X utf8 "%~dp0restore.py" --source "%SRC%"
goto done
:bundled
"%PYBIN%" -X utf8 "%~dp0restore.py" --source "%SRC%"
:done
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" echo Restore failed. Check Python 3.10+, the files and the destination.
pause
exit /b %RC%
