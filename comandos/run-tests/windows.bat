<# :
@echo off
rem ============================================================================================
rem  Arquivo duplo: este trecho e o cmd (clique duplo funciona). Ele pede admin quando precisa
rem  e roda o resto deste mesmo arquivo no PowerShell. A explicacao do comando vem logo depois deste trecho.
rem ============================================================================================
setlocal
set "MMO_ADMIN=0"
if not "%MMO_ADMIN%"=="1" goto run
net session >nul 2>&1
if not errorlevel 1 goto run
echo Pedindo permissao de administrador...
if "%~1"=="" goto elevate_noargs
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -ArgumentList '%*' -Verb RunAs"
exit /b
:elevate_noargs
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
exit /b
:run
chcp 65001 >nul
set "MMO_SELF=%~f0"
set "MMO_ARGS=%*"
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ([IO.File]::ReadAllText($env:MMO_SELF, [Text.Encoding]::UTF8))"
set "MMO_CODE=%errorlevel%"
if "%MMO_NO_PAUSE%"=="1" exit /b %MMO_CODE%
if "%MMO_ADMIN%"=="1" pause & exit /b %MMO_CODE%
if not "%MMO_CODE%"=="0" pause
exit /b %MMO_CODE%
#>
# Roda os testes do cliente sem janela (headless). Ver mmo-docs [CLI-12] e [PAD-05].
#
# Uso: clique duplo em comandos\run-tests\windows.bat, ou no terminal: comandos\run-tests\windows.bat
# Confere: todo .gd compila, toda cena .tscn carrega e o movimento dá o mesmo resultado do servidor.
# Sai com 0 se passou e 1 se falhou (as falhas aparecem em linhas "FALHOU"). Não precisa do servidor no ar.
# Não pede admin.
$ErrorActionPreference = 'Stop'
## Pasta deste arquivo (o trecho cmd passa o caminho em MMO_SELF).
$here = Split-Path -Parent $env:MMO_SELF
Set-Location (Join-Path $here '..\..')

$godot = $env:GODOT_PATH
if (-not $godot) { $godot = [Environment]::GetEnvironmentVariable('GODOT_PATH', 'User') }
if (-not $godot -and (Get-Command godot -ErrorAction SilentlyContinue)) { $godot = 'godot' }
if (-not $godot) {
    Write-Host 'Godot não encontrado. Rode: comandos\setup-windows.bat'
    exit 1
}

# Importa antes: sem o cache do .godot/ atualizado, classes novas (class_name) não são achadas.
& $godot --headless --path . --import *> $null
if ($LASTEXITCODE -ne 0) { Write-Host 'Falhou ao importar o projeto.'; exit 1 }
& $godot --headless --path . --script res://tests/test_runner.gd
$code = $LASTEXITCODE
if ($code -eq 0) { Write-Host 'Testes OK.' } else { Write-Host 'Testes FALHARAM (veja as linhas FALHOU acima).' }
exit $code
