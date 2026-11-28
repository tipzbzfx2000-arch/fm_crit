@echo off
setlocal
title FREE FOR YOU - Setup

rem =====================================================================
rem  Base URL is hardcoded on ONE line - there is nothing to substitute.
rem  To move to another repo, change only this line.
rem =====================================================================
set "BASE=https://raw.githubusercontent.com/tipzbzfx2000-arch/fm_crit/main"

set "DEST=%LOCALAPPDATA%\FreeForYou"
set "EXE=%DEST%\FREE_FOR_YOU.exe"

rem ---------------------------------------------------------------------
rem  guard: a broken BASE is the #1 cause of a 404
rem  pure-cmd string checks, no external tools (find/where can be shadowed)
rem ---------------------------------------------------------------------
if "%BASE%"=="%BASE:raw.githubusercontent.com=%" (
    echo.
    echo  [-] BASE URL is not configured in this file. Edit line 11.
    echo.
    pause
    exit /b 1
)
if not "%BASE%"=="%BASE:OWNER=%" (
    echo.
    echo  [-] BASE URL still contains the OWNER placeholder - edit line 11.
    echo.
    pause
    exit /b 1
)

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

rem  drop a running copy and clear the old file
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
    echo  [-] Download failed - no file was written.
    echo  [*] Open this URL in a browser to confirm it exists:
    echo      %BASE%/FREE_FOR_YOU.exe
    echo.
    pause
    exit /b 1
)

rem  a real build is ~3 MB; anything small is a 404 body or an LFS pointer
set "FSIZE=0"
for %%A in ("%EXE%") do set "FSIZE=%%~zA"
if %FSIZE% LSS 1000000 (
    echo  [-] Downloaded only %FSIZE% bytes - that is not the real exe.
    echo  [*] Most likely causes:
    echo      - repo is private ^(raw only serves public repos^)
    echo      - the exe was committed through Git LFS
    echo      - the file name or branch is wrong
    del /f /q "%EXE%" >nul 2>&1
    echo.
    pause
    exit /b 1
)

echo  [+] Downloaded (%FSIZE% bytes)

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
