#!/usr/bin/env bash
# Instala o jogo de PC neste Windows e cria o atalho "MMO" na Área de Trabalho ([CLI-15]).
# Copia build/windows/MMO.exe (gerado por tools/build_desktop.sh windows) e o ícone para
# %LOCALAPPDATA%\Programs\MMO (pasta fixa: o build/ é apagado a cada geração). Rodar de novo atualiza a cópia.
# O jogo em si se atualiza sozinho pelo servidor (pacote desktop); reinstalar só é preciso quando o executável muda.
#
# Uso (Git Bash no Windows): tools/install_windows.sh
set -euo pipefail

cd "$(dirname "$0")/.."
[[ -f build/windows/MMO.exe ]] || { echo "Falta build/windows/MMO.exe: rode tools/build_desktop.sh windows"; exit 1; }
[[ -n "${LOCALAPPDATA:-}" ]] || { echo "Só no Windows (LOCALAPPDATA vazio)."; exit 1; }

DEST="$LOCALAPPDATA/Programs/MMO"
mkdir -p "$DEST"
cp build/windows/MMO.exe "$DEST/MMO.exe"
cp assets/app_icon/app_icon.ico "$DEST/MMO.ico"

# Atalho pelo WScript.Shell (a Área de Trabalho pode estar no OneDrive: pergunta ao Windows onde fica).
DEST_WIN="$(cygpath -w "$DEST")"
powershell.exe -NoProfile -Command "
\$desktop = [Environment]::GetFolderPath('Desktop')
\$shell = New-Object -ComObject WScript.Shell
\$link = \$shell.CreateShortcut((Join-Path \$desktop 'MMO.lnk'))
\$link.TargetPath = '$DEST_WIN\\MMO.exe'
\$link.WorkingDirectory = '$DEST_WIN'
\$link.IconLocation = '$DEST_WIN\\MMO.ico,0'
\$link.Description = 'MMO'
\$link.Save()
Write-Output ('Atalho criado: ' + (Join-Path \$desktop 'MMO.lnk'))
"
echo "Jogo instalado em $DEST_WIN"
