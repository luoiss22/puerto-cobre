@echo off
setlocal
set "BLENDER_EXE=%LOCALAPPDATA%\Programs\Blender\blender-5.3.1-windows-x64\blender.exe"
if exist "%BLENDER_EXE%" (
    if /I "%~1"=="/generar" (
        "%BLENDER_EXE%" --background --factory-startup --python "%~dp0tools\build_models.py" -- "%~dp0art\previews"
        exit /b
    )
    start "" "%BLENDER_EXE%" "%~dp0art\puerto_cobre.blend"
    exit /b
)
echo Abre art\puerto_cobre.blend con Blender
pause
