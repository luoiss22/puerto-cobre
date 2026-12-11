@echo off
setlocal
if exist "%~dp0.tools\godot\Godot.exe" (
    start "" "%~dp0.tools\godot\Godot.exe" --editor --path "%~dp0."
    exit /b
)
echo Importa project.godot desde el administrador de proyectos de Godot 4
pause
