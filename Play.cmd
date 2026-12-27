@echo off
setlocal

set "ROOT=%~dp0"
set "GAME_EXE=%ROOT%build\AryanKart.exe"

if exist "%GAME_EXE%" (
    start "" "%GAME_EXE%" %*
    exit /b 0
)

set "GODOT_EXE="
if exist "%USERPROFILE%\Desktop\Godot_v4.8-stable_win64.exe" set "GODOT_EXE=%USERPROFILE%\Desktop\Godot_v4.8-stable_win64.exe"
if not defined GODOT_EXE (
    for %%G in ("%USERPROFILE%\Desktop\Godot*.exe") do if exist "%%~fG" set "GODOT_EXE=%%~fG"
)
if not defined GODOT_EXE (
    where godot.exe >nul 2>&1
    if not errorlevel 1 set "GODOT_EXE=godot.exe"
)
if not defined GODOT_EXE (
    where godot4.exe >nul 2>&1
    if not errorlevel 1 set "GODOT_EXE=godot4.exe"
)

if defined GODOT_EXE (
    rem A fresh checkout or update may contain textures Godot has never imported.
    echo Preparing game assets...
    start "" /wait "%GODOT_EXE%" --headless --path "%ROOT%game" --import
    if errorlevel 1 (
        echo Godot could not prepare the game assets. Check the errors above.
        pause
        exit /b 1
    )
    start "" "%GODOT_EXE%" --path "%ROOT%game" %*
    exit /b 0
)

echo Could not find the game build or Godot 4 on the Desktop or PATH.
echo Put Godot 4.8 on the Desktop or add it to PATH, or export the Windows Desktop preset
echo to "%GAME_EXE%".
pause
exit /b 1
