#!/bin/bash
# Confere um pacote pronto, no Linux e no macOS: importa, atende o celular, abre a janela de verdade, toca sem
# som e não deixa nada ligado, nem quando o app é morto à força. Deixa os prints em SAIDA.
# Uso: bench/package.sh PROGRAMA PASTA_DE_DEMONSTRACAO SAIDA   (PROGRAMA é o script `sonoteca` ou o AppImage)
# No Linux, abra dentro do Xvfb ou de outra tela só para isso: o teste aperta teclas.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
app=$(realpath "$1"); demo=$(realpath "$2"); mkdir -p "$3"; shots=$(realpath "$3")
mac=; [ "$(uname -s)" != Darwin ] || mac=1
port=${SONOTECA_PORT:-8390}; u=http://127.0.0.1:$port; phone=http://127.0.0.1:$((port + 2))
work=$(realpath "$(mktemp -d /tmp/sono.XXXXXX)"); music=$work/musicas; mkdir -p "$music" "$work/config/sonoteca"
export SONOTECA_DATA=$work/dados SONOTECA_PORT=$port XDG_CONFIG_HOME=$work/config XDG_DATA_HOME=$work/share TMPDIR=$work XDG_RUNTIME_DIR=$work SONOTECA_AO=null
# Tudo o que este teste abre tem uma destas marcas na linha de comando.
case $app in *.AppImage) mark="$app|$work" ;; *) mark="$(dirname "$app")/out/|$(dirname "$(dirname "$app")")/MacOS/|$app|$work" ;; esac
mine() { ps -axww -o pid=,args= | grep -E -- "$mark" | grep -vE 'grep|bench/package.sh' || true; }
finish() {
  code=$?; trap - EXIT
  if [ $code != 0 ]; then echo "--- ainda ligados"; mine; echo "--- registros"; tail -n 30 "$SONOTECA_DATA"/*.log "$work"/*.txt 2>/dev/null || true; shot falha || true; fi
  mine | awk '{ print $1 }' | xargs kill -9 2>/dev/null || true
  # O portal de documentos do sistema pode montar arquivos reais aqui dentro, porque $work é o XDG_RUNTIME_DIR do
  # teste: montagem nenhuma pode ser apagada junto.
  if [ $mac ]; then rm -rf "$work"; else rm -rf --one-file-system "$work"; fi; exit $code
}
trap finish EXIT
is() { [ "$2" = "$3" ] && echo "ok: $1" || { echo "FALHOU: $1: esperado '$3', veio '$2'"; exit 1; }; }
until_ok() { what=$1; shift; for _ in $(seq 150); do if "$@" >/dev/null 2>&1; then echo "ok: $what"; return; fi; sleep .2; done; echo "FALHOU: $what"; exit 1; }
sum() { if [ $mac ]; then shasum -a 256; else sha256sum; fi | cut -d' ' -f1; }
nobody() { [ -z "$(mine)" ]; }
playing() { mine | grep -q 'mpv.*sonoteca-[0-9]*.sock'; }
pid_of() { mine | grep -v 'setpriv ' | grep -E "$1" | awk 'NR == 1 { print $1 }'; }
shot() { if [ $mac ]; then screencapture -x "$shots/$1.png"; else ffmpeg -nostdin -v error -y -f x11grab -i "$DISPLAY" -frames:v 1 "$shots/$1.png"; fi; }
key() { if [ $mac ]; then osascript -e "tell application \"System Events\" to key code $1"; else xdotool key "$2"; fi; }
# Clica num ponto da janela, contado do canto de cima do conteúdo. O terceiro é 1 (esquerdo) ou 3 (direito).
click() {
  if [ $mac ]; then
    at=$(osascript -e 'tell application "System Events" to get position of window 1 of (first process whose bundle identifier is "com.lucaseufrasio.sonoteca" and background only is false)')
    osascript -l JavaScript -e 'ObjC.import("CoreGraphics"); function run(a) { const right = a[2] == "3"; for (const t of right ? [3, 4] : [1, 2]) { $.CGEventPost(0, $.CGEventCreateMouseEvent($(), t, $.CGPointMake(+a[0], +a[1]), right ? 1 : 0)); delay(0.1) } }' \
      $((${at%%,*} + $1)) $((${at##*, } + 20 + $2)) "$3"
  else
    xdotool mousemove --window "$(xdotool getactivewindow)" "$1" "$2" click "$3"
  fi
}
open_window() {
  if [ $mac ]; then
    # Pelo sistema, como no Finder: sem o PATH nem o resto do ambiente do terminal.
    open -n --env SONOTECA_DATA="$SONOTECA_DATA" --env SONOTECA_PORT="$port" --env XDG_CONFIG_HOME="$XDG_CONFIG_HOME" \
      --env TMPDIR="$work" --env SONOTECA_AO=null "$(dirname "$(dirname "$(dirname "$app")")")"
  else "$app" > "$work/janela.txt" 2>&1 & fi
  until_ok "$1: servidor ligado" curl -fs -m 2 $u/healthz
  until_ok "$1: janela aberta" pid_of_player; sleep 6
}
pid_of_player() { [ -n "$(pid_of '/player')" ]; }

is "versão" "$("$app" --version)" "$(cat "$root/VERSION")"
nobody || { echo "FALHOU: já havia processo aberto antes do teste"; mine; exit 1; }
cp -R "$demo/Lia Farol" "$demo/Mara Lins" "$demo/Trio Asfalto" "$music/"
short="$music/Curta/01 Vinte segundos.flac"; mkdir "$music/Curta"
ffmpeg -nostdin -v error -f lavfi -i 'sine=f=330:d=20' -metadata title='Vinte segundos' -metadata artist='Teste' -metadata album='Curta' "$short"
count=$(find "$music" -type f ! -name '*.jpg' ! -name '*.lrc' | wc -l | tr -d ' ')
is "importa $count músicas" "$("$app" import "$music" | cut -d, -f1)" "$count faixas lidas"
is "a segunda vez não relê" "$("$app" import "$music" | cut -d, -f1,2)" "0 faixas lidas, $count sem mudança"
until_ok "nada ligado depois de importar" nobody

echo "- servidor e celular"
"$app" server > "$work/servidor.txt" 2>&1 & server=$!
until_ok "servidor ligado" curl -fs -m 2 $u/healthz
token=$("$app" phone "Celular da Lu" --address 127.0.0.1 | awk '/Token/ { print $2 }')
is "token com 43 caracteres" "${#token}" 43
is "sem token não entra" "$(curl -s -m 20 -o /dev/null -w '%{http_code}' $phone/library)" 401
my() { curl -s -m 60 -H "Authorization: Bearer $token" "$@"; }
is "biblioteca pelo celular" "$(my $phone/library | jq '.tracks | length')" "$count"
id=$(my $phone/library | jq '.tracks[] | select(.title == "Vinte segundos").id')
is "áudio pelo celular" "$(my $phone/tracks/$id/audio | sum)" "$(sum < "$short")"
is "pedaço do áudio" "$(my -w '%{http_code}' -o /dev/null -H 'Range: bytes=10-19' $phone/tracks/$id/audio)" 206
is "capa" "$(my -w '%{http_code}' -o /dev/null "$phone/albums/$(my $phone/library | jq '[.albums[] | select(.has_cover)][0].id')/cover")" 200
echo "endereço que o app acha sozinho: $("$app" phone "Outro" | sed -n 's/.*\(http:[^ ]*\).*/\1/p' | head -1)"
kill $server; wait $server 2>/dev/null || true
until_ok "nada ligado depois do servidor" nobody

echo "- telas sem janela"
for scene in inicio album tocando; do
  XDG_CONFIG_HOME=$work/$scene SONOTECA_SCENE=$scene SONOTECA_SHOT=$shots/$scene.png "$app" > "$work/$scene.txt" 2>&1
  is "tela $scene" "$(file -b "$shots/$scene.png" | cut -d, -f1)" "PNG image data"
done
until_ok "nada ligado depois das telas" nobody

echo "- janela"
echo "{\"dark\":true,\"volume\":80,\"shuffle\":false,\"repeat\":0,\"queue\":[$id],\"base\":[$id],\"at\":0,\"pos_ms\":0,\"sources\":[\"$music\"]}" > "$work/config/sonoteca/player.json"
cp "$work/config/sonoteca/player.json" "$work/fila.json"
open_window abrir; shot janela
key 49 space; until_ok "o espaço faz tocar" playing; sleep 4; shot janela-tocando
plays() { [ "$(curl -s $u/library | jq ".tracks[] | select(.id == $id).play_count")" = 1 ]; }
until_ok "ouvida contada na metade da música" plays
click 80 195 1; sleep 2; click 500 330 3; sleep 2; shot janela-menu
# O kit responde "cancelado" ao pedido do macOS e fecha logo depois.
if [ $mac ]; then osascript -e 'tell application id "com.lucaseufrasio.sonoteca" to quit' || true; else xdotool key alt+F4; fi
until_ok "fechar a janela desliga tudo" nobody

for victim in player sonoteca; do
  cp "$work/fila.json" "$work/config/sonoteca/player.json"
  open_window "$victim morto à força"; key 49 space; until_ok "tocando" playing
  if [ $victim = player ]; then kill -9 "$(pid_of '/player')"; else kill -9 "$(pid_of 'sh .*/(AppRun|sonoteca)$')"; fi
  until_ok "$victim morto à força não deixa nada ligado" nobody
done
echo "tudo certo"
