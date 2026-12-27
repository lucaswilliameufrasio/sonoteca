#!/bin/bash
# Sobe banco e servidor de teste com a biblioteca fictícia, em 127.0.0.1:8197.
# Uso: demo/api.sh PASTA  (e demo/api.sh stop)
set -euo pipefail
. "$(dirname "$0")/../bench/env.sh"
case ${1:-} in stop|parar) down; exit ;; esac
db_up; docker exec -i mb-db psql -qX -U music -c 'TRUNCATE artists, albums, tracks, plays, covers, playlists, playlist_tracks RESTART IDENTITY'
app_up blood
u=http://127.0.0.1:$PORT; SONOTECA_URL=$u "$root/out/importer" "$(realpath "$1")"
docker exec -i mb-db psql -qX -U music <<'SQL'
UPDATE tracks SET play_count = (id * 7) % 34, last_played_at = CASE WHEN id % 5 < 2 THEN now() - id * interval '3 hours' END, liked = id % 4 = 1;
UPDATE tracks SET play_count = 0, last_played_at = NULL WHERE id % 6 = 0;
INSERT INTO playlists (name) VALUES ('Pra dirigir'), ('Trabalho'), ('Domingo');
INSERT INTO playlist_tracks SELECT p, row_number() OVER (PARTITION BY p ORDER BY id * 37 % 41), id FROM tracks, generate_series(1, 3) p WHERE (id + p) % 3 = 0;
SQL
