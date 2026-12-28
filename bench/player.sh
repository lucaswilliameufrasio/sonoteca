#!/bin/bash
# Confere importador e rotas do player de ponta a ponta. Uso: bench/player.sh PASTA_DE_DEMONSTRACAO
set -euo pipefail
. "$(dirname "$0")/env.sh"
trap down EXIT
demo=$(realpath "$1"); music=$(mktemp -d); cp -r "$demo/Lia Farol" "$demo/Mara Lins" "$music/"; trap 'down; rm -rf "$music"' EXIT
db_up; docker exec -i mb-db psql -qX -U music -c 'TRUNCATE artists, albums, tracks, plays, covers, playlists, playlist_tracks RESTART IDENTITY'
app_up blood
u=http://127.0.0.1:$PORT; export SONOTECA_URL=$u
code() { curl -s -o /dev/null -w '%{http_code}' "$@"; }
is() { [ "$2" = "$3" ] && echo "ok: $1" || { echo "FALHOU: $1: esperado '$3', veio '$2'"; exit 1; }; }
lib() { curl -s $u/library | jq -c "$1"; }
is "primeira importação" "$("$root/out/importer" "$music")" "17 faixas lidas, 0 sem mudança, 0 com problema, 0 sem arquivo, 0 removidas"
is "segunda não relê" "$("$root/out/importer" "$music")" "0 faixas lidas, 17 sem mudança, 0 com problema, 0 sem arquivo, 0 removidas"
is "álbuns com capa" "$(lib '[(.albums|length), ([.albums[]|select(.has_cover)]|length)]')" "[4,4]"
album=$(lib '.albums[0].id'); curl -s $u/albums/$album/cover | file - | grep -q '640x640' && echo "ok: capa em 640 px"
is "capa inválida" "$(code -XPUT --data-binary 'texto' $u/tracks/1/cover)" 400
is "curtir" "$(code -XPUT $u/tracks/1/like)$(lib '.tracks[]|select(.id==1).liked')" 204true
is "descurtir" "$(code -XDELETE $u/tracks/1/like)$(lib '.tracks[]|select(.id==1).liked')" 204false
is "curtir faixa que não existe" "$(code -XPUT $u/tracks/999/like)" 404
is "criar lista" "$(curl -s -XPOST -H 'content-type: application/json' -d '{"name":"Pra dirigir","tracks":[3,1,999,2]}' $u/playlists)" '{"id":1}'
is "ordem da lista, sem a faixa inexistente" "$(lib '.playlists')" '[{"id":1,"name":"Pra dirigir","tracks":[3,1,2]}]'
is "editar lista" "$(code -XPUT -H 'content-type: application/json' -d '{"name":"Estrada","tracks":[2]}' $u/playlists/1)$(lib '.playlists[0]')" '200{"id":1,"name":"Estrada","tracks":[2]}'
curl -s -o /dev/null -XPOST $u/tracks/2/plays; is "tocar marca a data" "$(lib '.tracks[]|select(.id==2)|[.play_count, .last_played_ms>0]')" '[1,true]'
"$root/out/importer" --measure & meter=$!
for _ in $(seq 300); do [ "$(curl -s "$u/unmeasured?after=0")" != "[]" ] || break; sleep 1; done; kill $meter
is "mede todas" "$(lib '[.tracks[]|select(.loudness_lufs < 0 and .peak_dbtp != null and .cutoff_hz != null)]|length')" 17
is "medidas novas" "$(curl -s "$u/sounds?after=0" | jq length)$(code "$u/sounds?after=x")" 17400
curl -s -o /dev/null -XPUT -H 'content-type: application/json' -d '{"loudness_lufs":null,"peak_dbtp":null,"cutoff_hz":0,"modified_ms":1}' $u/tracks/3/sound
is "arquivo que mudou volta para a fila" "$(curl -s "$u/unmeasured?after=0" | jq -c '[.[].id]')$(curl -s "$u/unmeasured?after=3")" "[3][]"
gone=$(lib '.tracks[]|select(.id==2).path' | jq -r .); rm "$gone"
is "sumiu do disco" "$("$root/out/importer" "$music")" "0 faixas lidas, 16 sem mudança, 0 com problema, 1 sem arquivo, 0 removidas"
is "remover ausentes" "$("$root/out/importer" --remove-missing "$music")" "0 faixas lidas, 16 sem mudança, 0 com problema, 1 sem arquivo, 1 removidas"
is "lista sem a faixa removida" "$(lib '.playlists[0].tracks')" '[]'
is "pasta e música avulsa juntas, uma sem acesso" "$("$root/out/importer" "$music/Lia Farol" "$music/Mara Lins" "$demo/Trio Asfalto/Km 300/02 Reta.opus" "$music/hd-desligado" 2>/dev/null)" "1 faixas lidas, 16 sem mudança, 0 com problema, 0 sem arquivo, 0 removidas, 1 sem acesso"
is "música avulsa pega a capa da pasta" "$(lib '[.albums[]|select(.title=="Km 300").has_cover]')" "[true]"
is "caminho sem acesso não apaga nada" "$("$root/out/importer" --remove-missing "$music/hd-desligado" 2>/dev/null)" "0 faixas lidas, 0 sem mudança, 0 com problema, 0 sem arquivo, 0 removidas, 1 sem acesso"
rm -rf "${music:?}"/*; is "pasta vazia não apaga a biblioteca" "$("$root/out/importer" --remove-missing "$music")" "0 faixas lidas, 0 sem mudança, 0 com problema, 16 sem arquivo, 0 removidas"
is "apagar lista" "$(code -XDELETE $u/playlists/1)$(lib '.playlists')" '204[]'
migration() { docker exec -i mb-db psql -qX -v ON_ERROR_STOP=1 -U music < "$root/migrations/$1.sql"; }
migration 20261228023000_add_track_sound.down; migration 20261227021500_add_play_client_id.down; migration 20261224180000_add_player_data.down
migration 20261224180000_add_player_data.up; migration 20261227021500_add_play_client_id.up; migration 20261228023000_add_track_sound.up; echo "ok: migrações descem e sobem"
