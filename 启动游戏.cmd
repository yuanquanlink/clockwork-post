@echo off
setlocal
set "PROJ=%~dp0"
if "%PROJ:~-1%"=="\" set "PROJ=%PROJ:~0,-1%"
set "GODOT=D:\Tools\Godot4\godot.exe"
if not exist "%GODOT%" (
  echo [ERROR] Godot 4 not found at: %GODOT%
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%PROJ%"
exit /b 0
