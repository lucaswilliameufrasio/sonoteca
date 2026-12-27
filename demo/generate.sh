#!/bin/bash
# Gera uma biblioteca fictícia, com som sintético, capas e letra, para testar e tirar prints.
# Uso: demo/generate.sh PASTA
set -euo pipefail
[ $# = 1 ] || { echo "uso: demo/generate.sh PASTA"; exit 2; }
out=$1; here=$(cd "$(dirname "$0")/.." && pwd); mkdir -p "$out"
# capa|álbum|artista|ano|formato|faixas (título=segundos)
albums() { cat <<'L'
0|Maré de Janeiro|Lia Farol|2024|flac|Barra do dia=222;Sal na janela=248;Farol apagado=177;Correnteza=321;Rua sem saída pro mar=216;Janeiro=284;Vazante=185;Onde a maré alcança=372;Volta=138
1|Verão Vermelho|Caio Norte|2019|mp3|Asfalto quente=197;Varanda=204;Sede=233;Fim de tarde=251
2|Km 300|Trio Asfalto|2021|opus|Posto fechado=169;Reta=242;Acostamento=201;Pedágio=187;Retorno=264
3|Ao Vivo no Porão|Banda Esquina|2016|flac|Mais uma=242;Sem microfone=218;Vizinho reclamou=275
4|Agulha|Dora Alves|2023|m4a|Chiado=190;Lado de dentro=226;Risco=208
5|Centro, 18h|Os Vizinhos|2020|mp3|Letreiro=238;Ponto final=199;Marquise=214
6|Estádio|Caio Norte|2022|flac|Arquibancada=305;Prorrogação=267;Apito=181
7|Lado B|Mara Lins|2018|opus|Vira o disco=266;Faixa escondida=313
8|Ressaca|Lia Farol|2021|mp3|Espuma=213;Areia no sapato=229;Bandeira vermelha=244
9|Neon|Os Vizinhos|2024|flac|Vitrine=203;Piscando=198;Tomada=221
10|Duplo|Dora Alves|2017|mp3|Eu e eu=236;Espelho=194
11|Última Luz|Mara Lins|2025|flac|Apaga a luz=160;Poste=205;Amanhece=292
L
}
seed=0
albums | while IFS='|' read -r cover album artist year ext tracks; do
  dir="$out/$artist/$album"; mkdir -p "$dir"; cp "$here/docs/visual/v2/covers/$cover.jpg" "$dir/cover.jpg"
  n=0; IFS=';' read -ra list <<< "$tracks"
  for item in "${list[@]}"; do
    n=$((n + 1)); seed=$((seed + 1)); f="$dir/$(printf %02d $n) ${item%%=*}.$ext"
    [ -e "$f" ] && continue
    base=$((110 + seed * 37 % 220))
    ffmpeg -nostdin -v error -f lavfi -i "aevalsrc='0.35*sin(2*PI*t*$base*(1+0.25*floor(mod(t/2,4))))*(0.25+0.75*abs(sin(t*0.$((seed % 7 + 2)))))*exp(-2*mod(t,0.5))':s=44100:d=${item##*=}" \
      -metadata title="${item%%=*}" -metadata artist="$artist" -metadata album="$album" -metadata date="$year" -metadata track="$n" "$f"
  done
done
cat > "$out/Lia Farol/Maré de Janeiro/04 Correnteza.lrc" <<'L'
[00:00.00]A rua desce até virar água
[00:06.00]E eu desço junto, devagar
[00:12.00]Deixa a luz da sala acesa
[00:18.00]Que a correnteza sabe voltar
[00:24.00]Se a noite puxar mais forte
[00:30.00]Eu solto o corpo e vou
[00:36.00]Amanhã a maré me entrega
[00:42.00]Na porta de quem ficou
L
