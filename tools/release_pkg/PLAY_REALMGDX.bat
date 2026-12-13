@echo off
setlocal
REM ============================================================================
REM  REALM: Living World (RealmGDX) — One-Click Windows Launcher
REM  Launches RealmGDX.exe from its own folder without leaving a console window.
REM  Optional args pass through cleanly, e.g.:
REM    PLAY_REALMGDX.bat --scene valley
REM    PLAY_REALMGDX.bat --scene hamlet
REM    PLAY_REALMGDX.bat --scene inn
REM    PLAY_REALMGDX.bat --scene dungeon
REM    PLAY_REALMGDX.bat --continue
REM ============================================================================

if not exist "%~dp0RealmGDX.exe" (
    echo ERROR: RealmGDX.exe was not found next to PLAY_REALMGDX.bat.
    echo Expected: %~dp0RealmGDX.exe
    echo Extract the full RealmGDX Windows archive before launching.
    pause
    exit /b 1
)

pushd "%~dp0" >nul 2>&1

if "%~1"=="" (
    start "" "%~dp0RealmGDX.exe"
    popd >nul 2>&1
    exit /b 0
)

set "FIRST_ARG=%~1"
if /I "%FIRST_ARG%"=="--scene" goto :realm_user_args
if /I "%FIRST_ARG:~0,8%"=="--scene=" goto :realm_user_args
if /I "%FIRST_ARG%"=="--continue" goto :realm_user_args
if /I "%FIRST_ARG%"=="--load" goto :realm_user_args
if /I "%FIRST_ARG:~0,7%"=="--load=" goto :realm_user_args
if /I "%FIRST_ARG%"=="--theme" goto :realm_user_args
if /I "%FIRST_ARG:~0,8%"=="--theme=" goto :realm_user_args
if /I "%FIRST_ARG%"=="--check-boot" goto :realm_user_args
if /I "%FIRST_ARG%"=="--slot" goto :realm_user_args
if /I "%FIRST_ARG:~0,7%"=="--slot=" goto :realm_user_args
if /I "%FIRST_ARG%"=="--saves-root" goto :realm_user_args
if /I "%FIRST_ARG:~0,13%"=="--saves-root=" goto :realm_user_args
if /I "%FIRST_ARG%"=="--prefs-dir" goto :realm_user_args
if /I "%FIRST_ARG:~0,12%"=="--prefs-dir=" goto :realm_user_args

start "" "%~dp0RealmGDX.exe" %*
popd >nul 2>&1
exit /b 0

:realm_user_args
start "" "%~dp0RealmGDX.exe" -- %*
popd >nul 2>&1
exit /b 0
