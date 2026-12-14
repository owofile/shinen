@echo off
rem shinen launcher (Series S profile): the only entry point you need.
rem Same as series-s.cmd, renamed to match this archive; the desktop
rem shortcut created by deploy-shinen.bat runs this through the vbs.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\launch.ps1" -SeriesS %*
pause
