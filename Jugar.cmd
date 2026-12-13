@echo off
setlocal
set "GODOT=%~dp0.tools\godot\Godot.exe"
if not exist "%GODOT%" (
    echo Abre project.godot con Godot 4 y pulsa F5 para jugar
    pause
    exit /b
)
rem Tras cambiar de rama o actualizar, Godot debe importar los archivos nuevos
rem antes de abrir el juego. Si no, faltan clases y el suelo no se crea.
set "CURRENT="
for /f %%h in ('git -C "%~dp0." rev-parse HEAD 2^>nul') do set "CURRENT=%%h"
set "LAST="
if exist "%~dp0.godot\jugar_version.txt" set /p LAST=<"%~dp0.godot\jugar_version.txt"
if "%CURRENT%"=="" goto import
if not "%CURRENT%"=="%LAST%" goto import
goto play
:import
echo Preparando archivos nuevos del juego...
"%GODOT%" --headless --path "%~dp0." --import >nul 2>&1
if not "%CURRENT%"=="" >"%~dp0.godot\jugar_version.txt" echo %CURRENT%
:play
start "" "%GODOT%" --path "%~dp0."
