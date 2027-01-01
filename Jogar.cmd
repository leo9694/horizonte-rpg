@echo off
setlocal
cd /d "%~dp0" || exit /b 1
set "ENGINE=%LOCALAPPDATA%\HorizonteRPG\Godot-4.7.2"
set "BIN=Godot_v4.7.2-stable_win64"
if exist "%ENGINE%\%BIN%.exe" if exist "%ENGINE%\%BIN%_console.exe" goto importar
echo Baixando Godot 4.7.2 para Windows x64...
powershell.exe -NoProfile -Command "$env:PSModulePath=$PSHOME+'\Modules'; $ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; $zip=Join-Path $env:TEMP ([guid]::NewGuid().ToString()+'.zip'); try { Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip' -OutFile $zip; if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne '731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953') { throw 'SHA256 invalido' }; Expand-Archive -LiteralPath $zip -DestinationPath $env:ENGINE -Force } finally { if(Test-Path -LiteralPath $zip){Remove-Item -LiteralPath $zip} }"
if errorlevel 1 goto erro
:importar
echo Preparando recursos da Arena...
"%ENGINE%\%BIN%_console.exe" --headless --import
if errorlevel 1 goto erro
if /i "%~1"=="--import" exit /b 0
if /i "%~1"=="--opengl" (
 start "" "%ENGINE%\%BIN%.exe" --rendering-method gl_compatibility
) else (
 start "" "%ENGINE%\%BIN%.exe"
)
exit /b 0
:erro
echo Falha ao preparar o jogo. Confira a conexao e as mensagens acima.
pause
exit /b 1
