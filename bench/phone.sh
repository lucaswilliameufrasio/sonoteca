#!/bin/bash
# Confere o acesso do celular de ponta a ponta, com o script `sonoteca` de verdade, em pasta e portas
# próprias. Uso: bench/phone.sh PASTA_DE_DEMONSTRACAO   (PORT=8290 usa também 8291 e 8292)
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); demo=$(realpath "$1"); port=${PORT:-8290}
work=$(mktemp -d); music=$work/musicas; mkdir -p "$music" "$work/config"
export SONOTECA_DATA=$work/dados SONOTECA_PORT=$port XDG_CONFIG_HOME=$work/config XDG_DATA_HOME=$work/share
app=$root/sonoteca; u=http://127.0.0.1:$((port + 2)); local=http://127.0.0.1:$port; server=
finish() { code=$?; [ -z "$server" ] || { kill "$server" 2>/dev/null; wait "$server" 2>/dev/null; } || true; [ $code = 0 ] || tail -n 20 "$SONOTECA_DATA"/*.log 2>/dev/null || true; rm -rf "$work"; }
trap finish EXIT
is() { [ "$2" = "$3" ] && echo "ok: $1" || { echo "FALHOU: $1: esperado '$3', veio '$2'"; exit 1; }; }
less() { [ "$2" -le "$3" ] && echo "ok: $1 ($2)" || { echo "FALHOU: $1: $2 passa de $3"; exit 1; }; }
code() { curl -s -m 60 -o /dev/null -w '%{http_code}' "$@"; }
my() { curl -s -m 60 -H "Authorization: Bearer $token" "$@"; }
mycode() { code -H "Authorization: Bearer $token" "$@"; }
sum() { sha256sum | cut -d' ' -f1; }
until_ok() { for _ in $(seq 150); do "$@" >/dev/null 2>&1 && return; sleep .2; done; echo "FALHOU: esperei demais por: $*"; exit 1; }
# Processos que usam a pasta deste teste, para não contar os de outra Sonoteca aberta.
mine() { grep -lszxF "SONOTECA_CELULARES=$SONOTECA_DATA/celulares" /proc/[0-9]*/environ 2>/dev/null || true; }
open() { ss -Hltn "sport = :$((port + 2))" | wc -l; }
pair() { "$app" phone "$1" --address 127.0.0.1 > "$work/par.txt"; awk '/Token/ { print $2 }' "$work/par.txt"; }

cp -r "$demo/Lia Farol" "$demo/Mara Lins" "$music/"
mkdir "$music/Grande"; big="$music/Grande/01 Chuva longa.flac"
ffmpeg -nostdin -v error -f lavfi -i 'anoisesrc=r=44100:a=0.5:d=600:s=7' -ac 2 -metadata title='Chuva longa' -metadata artist='Ruído' -metadata album='Grande' -metadata lyrics=$'primeira linha\nsegunda linha' "$big"
size=$(stat -c %s "$big"); [ "$size" -ge 62914560 ] && echo "ok: FLAC de $((size / 1048576)) MB"
"$app" import "$music" >/dev/null

echo "- servidor sem janela"
"$app" server > "$work/servidor.txt" 2>&1 & server=$!
until_ok curl -fs $local/healthz; sleep 1.5
is "sem celular pareado, a porta fica fechada" "$(open)" 0
token=$(pair "Celular da Lu")
is "pareou com o servidor ligado, e a porta abriu" "$(open)$(tail -1 "$work/par.txt")" "1O servidor está ligado: o celular já pode conectar."
is "token com 43 caracteres" "$(grep -cE '^[A-Za-z0-9_-]{43}$' <<< "$token")" 1
is "o token não fica guardado" "$(grep -rlF -- "$token" "$SONOTECA_DATA" | wc -l)$(stat -c %a "$SONOTECA_DATA/celulares")" 0600
if command -v zbarimg >/dev/null; then
  python3 -I - "$work/par.txt" > "$work/qr.pbm" <<'P'
import re, sys
rows = []
for line in open(sys.argv[1]):
    if line.startswith("\x1b[38"):
        text = re.sub("\x1b\\[[0-9;]*m", "", line.rstrip("\n"))
        rows += [[c in "█▀" for c in text], [c in "█▄" for c in text]]
print("P1", len(rows[0]) * 6, len(rows) * 6)
for row in rows:
    for _ in range(6): print(" ".join("1" if dark else "0" for dark in row for _ in range(6)))
P
  is "QR legível" "$(zbarimg -q --raw "$work/qr.pbm")" "sonoteca://parear?url=http%3A%2F%2F127.0.0.1%3A$((port + 2))&token=$token&nome=$(uname -n)"
fi
is "endereço com http:// é recusado" "$("$app" phone --address http://x >/dev/null 2>&1 || echo $?)" 1

echo "- quem entra"
is "healthz sem token" "$(curl -s $u/healthz)" ok
is "sem token: 401 sem corpo" "$(curl -s -w '%{http_code}' $u/library)" 401
is "token errado" "$(code -H "Authorization: Bearer ${token:1}A" $u/library)" 401
is "token na URL não vale" "$(code "$u/library?token=$token")" 401
is "sem token, com corpo de 900 KB" "$(head -c 900000 /dev/zero | code -XPOST --data-binary @- $u/playlists)" 401
is "rotas fora do contrato" "$(for p in /tracks/1 /tracks/1/path /history /search?q=a / /tracks/0/audio /tracks/../library /tracks/1/audio/.. /tracks/%31/audio /../../etc/passwd; do mycode --path-as-is "$u$p"; done)" "$(printf '404%.0s' {1..10})"
is "gravar faixa, capa e apagar faixa" "$(mycode -XPOST -d '{}' $u/tracks)$(mycode -XPUT -d x $u/tracks/1/cover)$(mycode -XDELETE $u/tracks/1)" 404404404
is "cabeçalho grande demais" "$(mycode -H "X: $(head -c 9000 /dev/zero | tr '\0' a)" $u/library)" 431
is "corpo sem tamanho" "$(mycode -XPOST -H 'Transfer-Encoding: chunked' -d '{}' $u/playlists)" 411
is "corpo grande demais" "$(head -c 1100000 /dev/zero | mycode -XPOST --data-binary @- $u/playlists)" 413

echo "- áudio"
id=$(my $u/library | jq '.tracks[]|select(.title=="Chuva longa").id'); a=$u/tracks/$id/audio
want=$(sum < "$big")
is "biblioteca igual à local, com o artista do álbum na faixa sem artista" "$(my $u/library | jq -cS . | sum)" "$(curl -s $local/library | jq -cS '(.albums | map({ key: "\(.id)", value: .artist }) | from_entries) as $of | .tracks |= map(if .artist == "" then .artist = $of["\(.album_id)"] else . end)' | sum)"
is "para o player, a faixa sem artista próprio continua vazia" "$(curl -s $local/library | jq '[.tracks[]|select(.artist=="")]|length > 0')$(my $u/library | jq '[.tracks[]|select(.artist=="")]|length')" true0
is "arquivo inteiro" "$(my $a | sum)" "$want"
is "HEAD" "$(my -I $a | tr -d '\r' | grep -iE '^(HTTP|content-(length|type)|accept-ranges)' | sort | paste -sd ' ')" "Accept-Ranges: bytes Content-Length: $size Content-Type: audio/flac HTTP/1.1 200 OK"
range() { my -H "Range: bytes=$1" -D "$work/h" $a | sum; printf ' '; tr -d '\r' < "$work/h" | awk '/^HTTP/ { print $2 } /^Content-(Range|Length)/ { print $NF }' | paste -sd ' '; }
part() { tail -c +$(($1 + 1)) "$big" | head -c "$2" | sum; }
is "pedaço do começo" "$(range 0-99 | paste -sd ' ')" "$(part 0 100)  206 0-99/$size 100"
is "pedaço do meio" "$(range 30000000-50000000 | paste -sd ' ')" "$(part 30000000 20000001)  206 30000000-50000000/$size 20000001"
is "do meio ao fim" "$(range $((size - 5000000))- | paste -sd ' ')" "$(part $((size - 5000000)) 5000000)  206 $((size - 5000000))-$((size - 1))/$size 5000000"
is "últimos bytes" "$(range -100 | paste -sd ' ')" "$(part $((size - 100)) 100)  206 $((size - 100))-$((size - 1))/$size 100"
is "pedaço fora do arquivo" "$(my -o /dev/null -D - -H "Range: bytes=$size-" $a | tr -d '\r' | awk '/^HTTP/ { print $2 } /^Content-Range/ { print $3 }' | paste -sd ' ')" "416 */$size"
is "Range sem sentido traz tudo" "$(mycode -H 'Range: bytes=abc' $a)" 200
tag=$(my -I $a | tr -d '\r' | sed -n 's/^ETag: //p')
is "If-Range igual e diferente" "$(mycode -H 'Range: bytes=0-9' -H "If-Range: $tag" $a)$(mycode -H 'Range: bytes=0-9' -H 'If-Range: "velho"' $a)" 206200
is "download interrompido continua" "$( (my $a || true) | head -c 40000000 > "$work/meio.flac"; my -C - -o "$work/meio.flac" $a; sum < "$work/meio.flac")" "$want"
is "ffprobe lê por HTTP" "$(ffprobe -v error -headers "Authorization: Bearer $token"$'\r\n' -show_entries format=duration -of csv=p=0 "$a" | cut -d. -f1)" 600
is "ffmpeg pula para o fim por HTTP" "$(ffmpeg -nostdin -v error -headers "Authorization: Bearer $token"$'\r\n' -ss 590 -i "$a" -f s16le - | wc -c)" "$((10 * 44100 * 4))"
is "faixa que não existe" "$(mycode $u/tracks/99999/audio)" 404
gone=$(my $u/library | jq -r '.tracks[]|select(.title=="Volta").id'); rm "$music/Lia Farol/Maré de Janeiro/"*Volta.flac
is "arquivo apagado" "$(mycode $u/tracks/$gone/audio)$(mycode -I $u/tracks/$gone/audio)" 404404

echo "- letra, capa, curtidas e listas"
timed=$(my $u/library | jq '.tracks[]|select(.title=="Correnteza").id')
is "letra com tempo" "$(my $u/tracks/$timed/lyrics | jq -c '[(.verses|length), .verses[1]]')" '[8,{"ms":6000,"text":"E eu desço junto, devagar"}]'
is "letra sem tempo, de dentro do arquivo" "$(my $u/tracks/$id/lyrics)" '{"verses":[{"ms":-1,"text":"primeira linha"},{"ms":-1,"text":"segunda linha"}]}'
is "sem letra" "$(my $u/tracks/$gone/lyrics)" '{"verses":[]}'
album=$(my $u/library | jq '[.albums[]|select(.has_cover)][0].id'); bare=$(my $u/library | jq '[.albums[]|select(.has_cover|not)][0].id')
is "capa, e álbum sem capa" "$(my -w '%{content_type}' $u/albums/$album/cover -o "$work/capa.jpg")$(file -b --mime-type "$work/capa.jpg")$(mycode $u/albums/$bare/cover)" image/jpegimage/jpeg404
is "curtir no celular aparece no computador" "$(mycode -XPUT $u/tracks/$id/like)$(curl -s $local/library | jq ".tracks[]|select(.id==$id).liked")$(mycode -XDELETE $u/tracks/$id/like)$(mycode -XPUT $u/tracks/99999/like)" 204true204404
is "ouvida" "$(mycode -XPOST $u/tracks/$id/plays)$(my $u/library | jq ".tracks[]|select(.id==$id).play_count")$(mycode -XPOST $u/tracks/99999/plays)" 2041404
# Uma ouvida com identificação própria: o celular pode reenviar sem contar de novo.
play() { mycode -XPOST -d "$1" $u/tracks/$timed/plays; }
heard() { my $u/library | jq -c ".tracks[]|select(.id==$timed)|[.play_count,.last_played_ms]"; }
key=0b9f3c52-6d1e-4c7a-9a55-3f0c8e1d2a77; at=1790000000123
body() { echo "{\"id\":\"${1}${key:1}\",\"at\":$2}"; }
is "ouvida com id e hora" "$(play "$(body 0 $at)")$(heard)" "204[1,$at]"
is "id repetido não conta de novo, nem em maiúsculas ou em outra faixa" "$(play "$(body 0 $((at + 5)))")$(play "{\"id\":\"${key^^}\",\"at\":$at}")$(mycode -XPOST -d "$(body 0 $at)" $u/tracks/$id/plays)$(heard)$(my $u/library | jq ".tracks[]|select(.id==$id).play_count")" "204204204[1,$at]1"
is "20 reenvios ao mesmo tempo contam uma vez" "$(for _ in $(seq 20); do play "$(body 1 $((at + 1000)))" & done; wait 2>/dev/null)$(heard)" "$(printf '204%.0s' {1..20})[2,$((at + 1000))]"
is "ouvida antiga conta, mas não volta a data" "$(play "$(body 2 $((at - 1000)))")$(heard)" "204[3,$((at + 1000))]"
is "corpo inválido" "$(for b in '{' '{}' '[]' ' ' "{\"id\":\"$key\"}" "{\"at\":$at}" "{\"id\":\"abc\",\"at\":$at}" "$(body 3 0)" "$(body 3 -5)" "$(body 3 "\"$at\"")" "$(body 3 1.5)"; do play "$b"; done)$(heard)" "$(printf '400%.0s' {1..11})[3,$((at + 1000))]"
is "id novo em faixa que não existe" "$(mycode -XPOST -d "$(body 3 $at)" $u/tracks/99999/plays)" 404
is "hora no futuro vira a de agora" "$(play "$(body 3 9223372036854775807)")$(heard | jq -c --argjson now "$(date +%s%3N)" '[.[0], .[1] <= $now + 1000, .[1] > $now - 60000]')" "204[4,true,true]"
is "20 ouvidas sem corpo ao mesmo tempo contam 20" "$(for _ in $(seq 20); do mycode -XPOST $u/tracks/$timed/plays & done; wait 2>/dev/null)$(heard | jq '.[0]')" "$(printf '204%.0s' {1..20})24"
is "criar lista" "$(mycode -XPOST -H 'content-type: application/json' -d "{\"name\":\"Domingo à noite\",\"tracks\":[$id,$timed]}" $u/playlists)$(my $u/library | jq -c '.playlists')" "204[{\"id\":1,\"name\":\"Domingo à noite\",\"tracks\":[$id,$timed]}]"
is "editar e apagar lista" "$(mycode -XPUT -d "{\"name\":\"Só uma\",\"tracks\":[$timed]}" $u/playlists/1)$(my $u/library | jq -c '.playlists[0].tracks')$(mycode -XDELETE $u/playlists/1)$(mycode -XDELETE $u/playlists/1)" "204[$timed]204404"
is "lista com corpo inválido" "$(mycode -XPOST -d '{' $u/playlists)" 400

echo "- abuso e memória"
pid=$(ss -Hltnp "sport = :$((port + 2))" | sed -n 's/.*pid=\([0-9]*\).*/\1/p'); mem() { awk "/^$1/ { print \$2 }" /proc/"$pid"/status; }
before=$(mem VmRSS)
python3 -I - $((port + 2)) > "$work/abuso.txt" <<'P' & abuse=$!
import socket, sys, time
def visit(source, first):
    s = socket.socket(); s.bind((source, 0)); s.settimeout(1); s.connect(("127.0.0.1", int(sys.argv[1]))); s.sendall(first); return s
# Um só endereço abrindo 200 conexões, metade muda e metade no meio do cabeçalho.
all = []
for i in range(200):
    try: all.append(visit("127.0.0.9", b"GET /library HT" if i % 2 else b""))
    except OSError: pass
print("abertas", flush=True)
began = time.time()
while time.time() - began < 9:
    for s in all:
        try: s.sendall(b"")
        except OSError: pass
    time.sleep(1)
time.sleep(4); alive = 0
for s in all:
    s.setblocking(False)
    try: alive += s.recv(1) != b""
    except BlockingIOError: alive += 1
    except OSError: pass
print("vivas", alive)
P
until_ok grep -q abertas "$work/abuso.txt"
is "200 conexões presas de outro endereço não impedem o celular" "$(mycode -m 3 $u/library)" 200
wait $abuse; is "todas caem no prazo do cabeçalho" "$(tail -1 "$work/abuso.txt")" "vivas 0"
downs=(); for _ in 1 2 3 4 5 6 7 8; do my --limit-rate 25M $a | sum >> "$work/oito.txt" & downs+=($!); done
sleep 2; during=$(mem VmRSS); wait "${downs[@]}"
is "8 downloads juntos de $((size / 1048576)) MB" "$(sort -u "$work/oito.txt")$(wc -l < "$work/oito.txt")" "${want}8"
less "memória durante os 8 envios, em KB; antes era $before" "$during" 65536

echo "- computador e celular juntos"
is "a janela abre com o servidor já ligado" "$(SONOTECA_SCENE=album SONOTECA_AO=null SONOTECA_SHOT=$work/tela.png timeout 60 "$app" >/dev/null 2>&1; echo $?)$(file -b --mime-type "$work/tela.png")" 0image/png
# Com o .deb instalado, o sistema já tem um atalho, e o app não cria outro.
want="\"$app\"sonoteca.svg"
for d in $(printf '%s' "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" | tr : ' '); do [ ! -e "$d/applications/sonoteca.desktop" ] || want=; done
is "abrir põe o atalho com o ícone no menu, se o sistema não tem um" "$(sed -n 's/^Exec=//p' "$XDG_DATA_HOME/applications/sonoteca.desktop" 2>/dev/null)$(ls "$XDG_DATA_HOME/icons/hicolor/scalable/apps" 2>/dev/null)" "$want"
is "fechar a janela não desliga o servidor" "$(mycode $u/library)$(kill -0 $server && echo vivo)" 200vivo
is "importar com o servidor ligado" "$("$app" import "$demo/Trio Asfalto" | cut -d, -f1)$(my $u/library | jq '[.albums[]|select(.title=="Km 300")]|length')" "5 faixas lidas1"
other=$(pair "Tablet")
is "dois celulares na lista" "$("$app" phones | cut -d, -f1 | paste -sd,)" "Celular da Lu,Tablet"
"$app" phones remove Celular da Lu >/dev/null
is "token revogado para na hora; o outro continua" "$(mycode $u/library)$(code -H "Authorization: Bearer $other" $u/library)" 401200
"$app" phones remove Tablet >/dev/null; sleep 1.5
is "removido o último, a porta segue aberta e responde 401" "$(open)$(mycode $u/library)$(code -H "Authorization: Bearer $other" $u/library)" 1401401
is "nenhum token nos registros" "$(cat "$SONOTECA_DATA"/*.log "$work/servidor.txt" | grep -cF -e "$token" -e "$other")" 0

echo "- nomes da 0.2.0"
old=$("$app" celular Antigo --endereco 127.0.0.1 | awk '/Token/ { print $2 }')
is "celular, --endereco e celulares" "${#old}$("$app" celulares | cut -d, -f1)" 43Antigo
is "celulares remover" "$("$app" celulares remover Antigo >/dev/null; "$app" phones | cut -d. -f1)" "Nenhum celular pareado"
is "importar --remover-ausentes" "$("$app" importar --remover-ausentes "$music" | grep -oE '[0-9]+ removidas')" "1 removidas"
is "--versao e --version" "$("$app" --versao)" "$("$app" --version)"

echo "- desligar"
token=$(pair Outro)
is "servidor, celular e banco são deste teste" "$([ "$(mine | wc -l)" -ge 3 ] && echo sim)" sim
kill $server; wait $server || true; server=
names() { for f in $(mine); do cat "${f%environ}comm" 2>/dev/null || true; done | sort -u | paste -sd,; }
is "para na hora; só podem sobrar o sleep de 1 segundo e o ffmpeg que mede o som, já encerrando" "$(names | tr , '\n' | grep -vxE 'sleep|ffmpeg' || true)" ""
sleep 1.2
is "nada continua ligado" "$(names)$(ss -Hltn "sport >= :$port and sport <= :$((port + 2))" | wc -l)" 0
is "pareamento continua na próxima vez" "$("$app" phones | cut -d, -f1)" Outro

echo "- ligar de novo e desligar, num terminal"
terminal() { python3 -I "$root/bench/terminal.py" "$app" "$@"; }
"$app" phones remove Outro >/dev/null
is "Ctrl+C desliga calado" "$(terminal ctrl-c "ss -Hltn 'sport = :$((port + 2))' | wc -l > $work/porta.txt")" "código 130"
is "ligado sem celular pareado, a porta fica fechada" "$(cat "$work/porta.txt")" 0
token=$(pair "De volta")
again="curl -s -o /dev/null -w '%{http_code}' -H 'Authorization: Bearer $token' -d '$(body 0 $at)' $u/tracks/$timed/plays > $work/de-novo.txt; curl -s $local/library | jq '.tracks[]|select(.id==$timed).play_count' >> $work/de-novo.txt"
is "Ctrl+C duas vezes" "$(terminal ctrl-c-twice "$again")" "código 130"
is "id repetido não conta nem depois de reiniciar" "$(cat "$work/de-novo.txt")" 20424
for how in group-int group-term term hup group-hup close; do is "desliga calado: $how" "$(terminal $how)" "código 130"; done
is "Ctrl+C com o sinal ignorado por quem abriu" "$(terminal ignored)" "código 130"
for who in api phone; do is "queda de verdade avisa: $who" "$(terminal $who | grep -c 'parou sozinho.*código 1$')" 1; done
# Um pedido preso no banco quando chega o Ctrl+C: o banco só pode desligar depois de a resposta sair.
slow="PGPASSWORD=\$(cat $SONOTECA_DATA/senha) $root/out/pg/usr/lib/postgresql/19/bin/psql -qX -h 127.0.0.1 -p $((port + 1)) -U music -c 'BEGIN; LOCK TABLE plays; SELECT pg_sleep(2.5); COMMIT' >/dev/null 2>&1 & sleep .7; curl -s -o /dev/null -w '%{http_code}' -XPOST $local/tracks/$timed/plays > $work/lento.txt & sleep .5"
is "Ctrl+C com um pedido em andamento" "$(terminal ctrl-c "$slow")" "código 130"
is "o pedido termina antes de o banco desligar" "$(cat "$work/lento.txt")" 200
is "o banco sempre desligou direito" "$(grep -c 'not properly shut down\|automatic recovery' "$SONOTECA_DATA/banco.log")$(tail -1 "$SONOTECA_DATA/banco.log" | grep -c 'database system is shut down')" 01
sleep 1.2; is "nada continua ligado depois de tudo" "$(names)" ""
echo "tudo certo"
