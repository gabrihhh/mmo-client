#!/usr/bin/env bash
# Gera o APK (instalador) em build/mmo.apk e, se houver um aparelho no adb, instala.
# O APK só leva a tela do atualizador; o jogo vem do servidor (tools/publish_update.sh android).
# Ver mmo-docs [CLI-06] e [INFRA-08].
#
# Uso: tools/build_apk.sh [--install]
# Assinatura: com a chave FIXA do projeto (~/.android/mmo-release.keystore + .pass, criada uma vez por
# tools/make_release_keystore.sh e copiada para cada máquina), o APK de qualquer máquina instala por cima. Sem ela,
# cai na keystore de DEBUG desta máquina (Editor Settings > Export > Android) e avisa.
set -euo pipefail

cd "$(dirname "$0")/.."
GODOT="${GODOT_PATH:-godot}"
OUT="build/mmo.apk"
KEYSTORE="${MMO_KEYSTORE:-$HOME/.android/mmo-release.keystore}"
PASS_FILE="${KEYSTORE%.keystore}.pass"
mkdir -p build
rm -f "$OUT"

mode="--export-debug"
if [[ -f "$KEYSTORE" && -f "$PASS_FILE" ]]; then
  # O Godot lê a chave de release destas variáveis (a senha nunca vai para o export_presets.cfg/git).
  export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE"
  export GODOT_ANDROID_KEYSTORE_RELEASE_USER="mmo"
  GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$PASS_FILE")"
  export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
  mode="--export-release"
  echo "Assinando com a chave fixa do projeto ($KEYSTORE)."
else
  echo "AVISO: sem a chave fixa ($KEYSTORE): assinando com a keystore de debug desta máquina."
  echo "       Um APK assim NÃO instala por cima de um gerado em outra máquina. Ver tools/make_release_keystore.sh."
fi

echo "Gerando $OUT (preset android-launcher)..."
"$GODOT" --path . --headless "$mode" android-launcher "$OUT" 2>&1 | grep -E "^ERROR" || true
[[ -s "$OUT" ]] || { echo "Falha: $OUT não foi gerado. Rode sem filtro para ver o erro:"; echo "  $GODOT --path . --headless $mode android-launcher $OUT"; exit 1; }
echo "APK: $OUT ($(du -h "$OUT" | cut -f1))"

if [[ "${1:-}" == "--install" ]]; then
  adb install -r "$OUT"
fi
