@echo off
setlocal
if exist "%~dp0.tools\godot\Godot.exe" (
    start "" "%~dp0.tools\godot\Godot.exe" --path "%~dp0."
    exit /b
)
echo Abre project.godot con Godot 4 y pulsa F5 para jugar
pause
