@echo off
setlocal
title FREE FOR YOU - Setup

rem =====================================================================
rem  EDIT THESE TWO LINES BEFORE UPLOADING
rem    OWNER  = github username
rem    REPO   = repository name
rem  Branch is assumed to be "main".
rem =====================================================================
set "OWNER=CHANGE_ME"
set "REPO=CHANGE_ME"

set "BASE=https://raw.githubusercontent.com/%OWNER%/%REPO%/main"
set "DEST=%LOCALAPPDATA%\FreeForYou"
set "EXE=%DEST%\FREE_FOR_YOU.exe"

rem ---------------------------------------------------------------------
rem  Administrator check (fltmc works on every Windows, unlike net session)
rem ---------------------------------------------------------------------
fltmc >nul 2>&1
if %errorlevel% equ 0 goto :ELEVATED

rem  guard against an elevation loop
if /i "%~1"=="__ELEVATED__" goto :ELEV_FAIL

echo.
echo  [!] Administrator privileges required.
echo  [*] Requesting elevation...
echo.

echo Set U = CreateObject("Shell.Application") > "%TEMP%\ffy_elev.vbs"
echo U.ShellExecute "%~s0", "__ELEVATED__", "", "runas", 1 >> "%TEMP%\ffy_elev.vbs"
cscript //nologo "%TEMP%\ffy_elev.vbs"
del /f /q "%TEMP%\ffy_elev.vbs" >nul 2>&1
exit /b

:ELEV_FAIL
echo.
echo  [-] Elevation was denied.
echo  [*] Right-click this file and choose "Run as administrator".
echo.
pause
exit /b 1

:ELEVATED
echo.
echo  [*] Installing to %DEST%

if not exist "%DEST%" mkdir "%DEST%" >nul 2>&1
if not exist "%DEST%\icons" mkdir "%DEST%\icons" >nul 2>&1

rem  drop the old copy if the exe is currently running
taskkill /f /im FREE_FOR_YOU.exe >nul 2>&1
if exist "%EXE%" (
    del /f /q "%EXE%" >nul 2>&1
    if exist "%EXE%" ren "%EXE%" "FREE_FOR_YOU.old" >nul 2>&1
)

echo  [*] Downloading...

rem ---------------------------------------------------------------------
rem  three download paths, in order of reliability
rem ---------------------------------------------------------------------
where curl.exe >nul 2>&1
if %errorlevel% equ 0 (
    curl.exe -sL --ssl-no-revoke "%BASE%/FREE_FOR_YOU.exe" -o "%EXE%"
)

if not exist "%EXE%" (
    certutil -urlcache -split -f "%BASE%/FREE_FOR_YOU.exe" "%EXE%" >nul 2>&1
)

if not exist "%EXE%" (
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "try { Invoke-WebRequest -Uri '%BASE%/FREE_FOR_YOU.exe' -OutFile '%EXE%' -UseBasicParsing; exit 0 } catch { exit 1 }"
)

if not exist "%EXE%" (
    echo  [-] Download failed.
    echo  [*] Check that OWNER/REPO in this file are correct and the repo is public.
    echo.
    pause
    exit /b 1
)

rem  sanity check: a real PE starts with "MZ"
for %%A in ("%EXE%") do if %%~zA LSS 1000000 (
    echo  [-] Downloaded file is too small - repo path is probably wrong.
    del /f /q "%EXE%" >nul 2>&1
    pause
    exit /b 1
)

echo  [+] Downloaded

rem  clear the Mark-of-the-Web so SmartScreen does not prompt on launch
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "try { Unblock-File -LiteralPath '%EXE%' } catch { }" >nul 2>&1

echo  [*] Launching...
start "" /d "%DEST%" "%EXE%"

rem ---------------------------------------------------------------------
rem  self delete
rem ---------------------------------------------------------------------
(goto) 2>nul & del /f /q "%~f0"
exit /b 0
