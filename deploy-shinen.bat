@echo off
rem One-click deploy for the shinen archive: check the files, point the archive
rem at your game (asked once, saved to game-dir.txt which is not part of the
rem archive), then create the desktop shortcut. Nothing else to configure -
rem options.ini is machine-tuned and all paths are relative.
setlocal
set HERE=%~dp0
set FAIL=0

echo === shinen deploy ===
echo folder: %HERE%
echo.

echo [1/4] checking files...
for %%F in (bin\larp.exe bin\launch.ps1 options.ini controls.ini shinen.cmd shinen-start.vbs configure-title.ps1) do (
    if not exist "%HERE%%%F" ( echo   MISSING: %%F & set FAIL=1 )
)
for %%D in (bin\fsr bin\xess) do (
    if not exist "%HERE%%%D" ( echo   MISSING FOLDER: %%D & set FAIL=1 )
)
if "%FAIL%"=="1" (
    echo.
    echo CHECK FAILED - some files are missing. The archive is incomplete.
    pause
    exit /b 1
)
echo   all required files present.

echo [2/4] locating the game (asked once, remembered in game-dir.txt)...
powershell -NoProfile -ExecutionPolicy Bypass -File "%HERE%configure-title.ps1"
if errorlevel 1 ( echo   game path not set & pause & exit /b 1 )

echo [3/4] creating desktop shortcut...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ws = New-Object -ComObject WScript.Shell;" ^
  "$lnk = $ws.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'shinen.lnk'));" ^
  "$lnk.TargetPath = 'C:\Windows\System32\wscript.exe';" ^
  "$lnk.Arguments = '\"%HERE%shinen-start.vbs\"';" ^
  "$lnk.WorkingDirectory = '%HERE%';" ^
  "$lnk.IconLocation = '%HERE%bin\shinen-logo1.ico,0';" ^
  "$lnk.Description = 'shinen';" ^
  "$lnk.Save()"
if errorlevel 1 ( echo   shortcut FAILED & pause & exit /b 1 )
echo   desktop shortcut created: shinen.lnk

echo [4/4] notes:
echo   - dlss\ is not part of this archive (NVIDIA proprietary); the shipped
echo     config uses FSR and never touches it.
echo   - first launch compiles its pipeline cache; later launches are warm.
echo   - the game path is stored in game-dir.txt (local only, never uploaded).
echo.
echo DONE. Start the game from the desktop shortcut "shinen".
pause
