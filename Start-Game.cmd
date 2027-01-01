@echo off
setlocal
cd /d "%~dp0"
set "MOSQUITO_ENGINE=D:\Godot\Godot_v4.7.2-stable_win64.exe"
if defined GODOT_PATH set "MOSQUITO_ENGINE=%GODOT_PATH%"
if exist "%MOSQUITO_ENGINE%" (
    if /I "%~1"=="--low" (
        start "" "%MOSQUITO_ENGINE%" --path "%~dp0." --rendering-method forward_plus --rendering-driver d3d12 -- --quality=0
    ) else (
        start "" "%MOSQUITO_ENGINE%" --path "%~dp0." --rendering-method forward_plus --rendering-driver d3d12
    )
) else (
    echo Open project.godot in Godot 4.7 and press F5.
    pause
)
