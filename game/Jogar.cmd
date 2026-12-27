@echo off
rem Abre o jogo no Godot 4.7.2. Procura, nesta ordem: a variavel GODOT, o PATH e a pasta Downloads.
setlocal
set "EXE=%GODOT%"
if defined EXE if exist "%EXE%" goto abre
set "EXE="
for %%N in (godot.exe godot4.exe Godot_v4.7.2-stable_win64.exe) do if not defined EXE set "EXE=%%~$PATH:N"
if defined EXE goto abre
set "EXE=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if exist "%EXE%" goto abre
set "EXE=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe"
if exist "%EXE%" if not exist "%EXE%\" goto abre
echo Godot 4.7.2 nao encontrado.
echo Baixe em https://godotengine.org ou defina a variavel GODOT com o caminho do programa.
pause
exit /b 1
:abre
if /i "%~1"=="--mostra" (echo %EXE%& exit /b 0)
start "" "%EXE%" --path "%~dp0."
