#!/bin/sh
# Gera as seis imagens com o Firefox sem janela.
cd "$(dirname "$0")"
for t in inicio:home album:album tocando:now-playing; do for m in escuro:dark claro:light; do p=$(mktemp -d); timeout -k 3 40 firefox --headless --no-remote --profile "$p" --window-size=1440,900 --screenshot "$PWD/${t#*:}-${m#*:}.png" "file://$PWD/mockup.html?t=${t%:*}&tema=${m%:*}" >/dev/null 2>&1; rm -r "$p"; done; done
