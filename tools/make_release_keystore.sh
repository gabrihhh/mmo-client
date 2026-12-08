#!/usr/bin/env bash
# Cria a chave de assinatura FIXA do APK (keystore de release do projeto, [CLI-06]). Rodar UMA vez, numa máquina só;
# depois copiar os 2 arquivos para cada máquina que gera APK (mesmo caminho). Com a mesma chave, um APK gerado em
# qualquer máquina instala POR CIMA do anterior (sem desinstalar e sem perder a sessão salva).
#
# Uso: tools/make_release_keystore.sh
# Cria ~/.android/mmo-release.keystore e ~/.android/mmo-release.pass (a senha). NUNCA vão para o git.
# Guardar uma cópia dos dois no Google Drive do dono: perdeu a chave, nenhum APK novo instala por cima (e na Play
# Store o app não pode mais ser atualizado).
# Precisa do JDK (keytool), o mesmo usado para gerar o APK.
set -euo pipefail

KEYSTORE="${MMO_KEYSTORE:-$HOME/.android/mmo-release.keystore}"
PASS_FILE="${KEYSTORE%.keystore}.pass"
ALIAS="mmo"

command -v keytool >/dev/null 2>&1 || { echo "keytool não encontrado: instale o JDK 17 (o mesmo do APK, [CLI-06])."; exit 1; }
[[ -e "$KEYSTORE" ]] && { echo "Já existe: $KEYSTORE (não sobrescrevo; apagar a chave impede atualizar o app)."; exit 1; }
mkdir -p "$(dirname "$KEYSTORE")"

# Senha aleatória de 32 caracteres, gravada só neste arquivo (permissão só do dono).
password="$(head -c 48 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 32)"
keytool -genkeypair -v -keystore "$KEYSTORE" -alias "$ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass "$password" -keypass "$password" -dname "CN=MMO, O=MMO, C=BR" >/dev/null
printf '%s' "$password" > "$PASS_FILE"
chmod 600 "$PASS_FILE" "$KEYSTORE" 2>/dev/null || true
echo "Chave criada: $KEYSTORE (senha em $PASS_FILE, alias $ALIAS)."
echo "Guarde uma cópia dos dois arquivos no Google Drive. tools/build_apk.sh passa a usar esta chave."
