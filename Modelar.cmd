@echo off
setlocal
set "BLENDER_EXE=%LOCALAPPDATA%\Programs\Blender\blender-5.3.1-windows-x64\blender.exe"
if exist "%BLENDER_EXE%" (
    if /I "%~1"=="/generar" (
        "%BLENDER_EXE%" --background --factory-startup --python "%~dp0tools\build_helicopter.py"
        if errorlevel 1 exit /b 1
        "%BLENDER_EXE%" --background --factory-startup --python "%~dp0tools\build_models.py" -- "%~dp0art\previews"
        exit /b
    )
    if /I "%~1"=="/torre" (
        "%BLENDER_EXE%" --background --factory-startup --python "%~dp0tools\build_tower.py"
        exit /b
    )
    if /I "%~1"=="/helicoptero" (
        "%BLENDER_EXE%" --background --factory-startup --python "%~dp0tools\build_helicopter.py"
        exit /b
    )
    start "" "%BLENDER_EXE%" "%~dp0art\puerto_cobre.blend"
    exit /b
)
echo Abre art\puerto_cobre.blend con Blender
pause
