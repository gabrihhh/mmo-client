#!/usr/bin/env bash
# Gera o jogo de PC ([CLI-15]): um executável pequeno que só tem o atualizador (igual ao APK). O jogo em si vem do
# servidor no pacote "desktop" (tools/publish_update.sh desktop), o mesmo para Windows, Linux e Mac.
# Ver mmo-docs [CLI-15] e [INFRA-08].
#
# Uso: tools/build_desktop.sh <windows|linux|mac|all>
# Saída em build/dist/: MMO-windows.zip (MMO.exe), MMO-linux.zip (MMO.x86_64) e MMO-mac.zip (MMO.app).
# Precisa dos export templates do Godot (Editor > Manage Export Templates), versão igual à do editor.
# Sem certificado/conta Apple (decisão do dono, [DEPLOY-08]): o Windows mostra "O Windows protegeu o computador"
# (Mais informações > Executar assim mesmo) e o Mac pede para liberar em Ajustes > Privacidade e Segurança.
set -euo pipefail

TARGET="${1:-}"
case "$TARGET" in
  windows|linux|mac|all) ;;
  *) echo "Uso: $0 <windows|linux|mac|all>"; exit 1 ;;
esac

cd "$(dirname "$0")/.."
GODOT="${GODOT_PATH:-godot}"
mkdir -p build/dist

# Compacta [pasta] no zip [destino] (zip do sistema, ou o PowerShell no Windows sem zip).
make_zip() {
  local folder="$1" dest="$2"
  rm -f "$dest"
  if command -v zip >/dev/null 2>&1; then
    (cd "$folder" && zip -qr "$OLDPWD/$dest" .)
  else
    powershell.exe -NoProfile -Command "Compress-Archive -Path '$(cygpath -w "$folder")\\*' -DestinationPath '$(cygpath -w "$dest")'"
  fi
}

build_one() {
  local name="$1" preset="launcher-$1" out
  case "$name" in
    windows) out="build/windows/MMO.exe" ;;
    linux)   out="build/linux/MMO.x86_64" ;;
    mac)     out="build/mac/MMO.zip" ;;
  esac
  rm -rf "$(dirname "$out")"
  mkdir -p "$(dirname "$out")"
  echo "Gerando $out (preset $preset)..."
  "$GODOT" --path . --headless --export-release "$preset" "$out" 2>&1 | grep -E "^ERROR" | grep -v "project icon" || true
  [[ -s "$out" ]] || { echo "Falha: $out não foi gerado. Rode sem filtro para ver o erro:"; echo "  $GODOT --path . --headless --export-release $preset $out"; exit 1; }
  if [[ "$name" == "mac" ]]; then
    cp "$out" "build/dist/MMO-mac.zip"
  else
    make_zip "$(dirname "$out")" "build/dist/MMO-$name.zip"
  fi
  echo "Pronto: build/dist/MMO-$name.zip ($(du -h "build/dist/MMO-$name.zip" | cut -f1))"
}

if [[ "$TARGET" == "all" ]]; then
  for target in windows linux mac; do build_one "$target"; done
else
  build_one "$TARGET"
fi
