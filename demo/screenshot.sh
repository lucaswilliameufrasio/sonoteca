#!/bin/bash
# Captura uma tela do app de verdade, sem abrir janela. Precisa do demo/api.sh no ar.
# Uso: demo/screenshot.sh CENA claro|escuro ARQUIVO.png   (cenas em blood/player/player.blood, `scene`)
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); config=$(mktemp -d); trap 'rm -rf "$config"' EXIT
SONOTECA_URL=${SONOTECA_URL:-http://127.0.0.1:8197} SONOTECA_ASSETS=$root/assets XDG_CONFIG_HOME=$config \
  SONOTECA_SCENE=$1 SONOTECA_THEME=$2 SONOTECA_SHOT=$(realpath -m "$3") LD_LIBRARY_PATH=$root/out/lib timeout 60 "$root/out/player"
