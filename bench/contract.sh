#!/bin/bash
# As duas versões precisam responder igual: status e JSON. Uso: bench/contract.sh
set -euo pipefail
. "$(dirname "$0")/env.sh"
trap down EXIT
db_up
new='{"path":"/musica/nova \"1\".flac","title":"Canção 100% _nova_\\ ☕","artist":"Artista Novo","album":"Álbum Novo","year":2026,"number":1,"duration_ms":181000,"codec":"flac"}'
ask() { curl -s -o - -w '\n%{http_code}\n' "$@"; }
probe() {
  u=http://127.0.0.1:$PORT
  ask $u/healthz; ask $u/tracks/1; ask $u/tracks/77777; ask $u/tracks/999999999; ask $u/tracks/abc | tail -1; ask $u/artists/7/tracks; ask $u/artists/0/tracks
  ask $u/search?q=abcd; ask $u/search?q=100%25; ask $u/search?q=_; ask $u/search?q=Mar%C3%A9%20a1; ask "$u/search?q='%3B--"
  ask -XPOST $u/tracks/5/plays; ask -XPOST $u/tracks/5/plays; ask -XPOST $u/tracks/999999999/plays
  ask -XPOST -H 'content-type: application/json' -d "$new" $u/tracks; ask -XPOST -H 'content-type: application/json' -d "$new" $u/tracks; ask $u/search?q=100%25%20_nova_%5C
  ask $u/search | tail -1; ask -XPUT $u/history | tail -1; ask $u/history | sed -E '1s/"played_at_ms":[0-9]+/"played_at_ms":0/g'; ask $u/nada | tail -1
}
mkdir -p "$root/results"
for kind in rust raw blood; do
  db_reset; app_up $kind; probe > "$root/results/contract-$kind.txt"; docker logs mb-app 2>&1 | tail -3
done
diff "$root/results/contract-rust.txt" "$root/results/contract-raw.txt" && diff "$root/results/contract-rust.txt" "$root/results/contract-blood.txt" && echo "contrato igual: $(grep -cE '^[0-9]{3}$' "$root/results/contract-rust.txt") respostas"
