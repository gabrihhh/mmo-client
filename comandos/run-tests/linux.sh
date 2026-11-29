#!/usr/bin/env bash
# Roda os testes do cliente sem janela (headless). Ver mmo-docs [CLI-12] e [PAD-05].
#
# Uso: comandos/run-tests/linux.sh   (de qualquer pasta)
# Confere: todo .gd compila, toda cena .tscn carrega e o movimento dá o mesmo resultado do servidor.
# Sai com 0 se passou e 1 se falhou (as falhas aparecem em linhas "FALHOU"). Não precisa do servidor no ar.
# Chamado com `sh` (dash, sem pipefail)? Relança no bash.
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail
cd "$(dirname "$0")/../.."

GODOT="${GODOT_PATH:-godot}"
command -v "$GODOT" >/dev/null 2>&1 || { echo "Godot não encontrado. Rode: comandos/setup-linux.sh"; exit 1; }

# Importa antes: sem o cache do .godot/ atualizado, classes novas (class_name) não são achadas.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || { echo "Falhou ao importar o projeto."; exit 1; }
exec "$GODOT" --headless --path . --script res://tests/test_runner.gd
