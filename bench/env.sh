# Peças do teste local. Tudo em contêineres próprios, com prefixo mb-, e só no loopback.
# Núcleos físicos separados: app 0-3, banco 4-7 (+SMT), gerador de carga 8-11 (+SMT).
APP_CPUS=${APP_CPUS:-0-3} DB_CPUS=${DB_CPUS:-4-7,16-19} LOAD_CPUS=${LOAD_CPUS:-8-11,20-23}
OHA=ghcr.io/hatoo/oha@sha256:9e8cd7468794d692acda410de42738aa1d2fa0268a5c56d1d58581874ee2b0eb
RUNTIME=debian:trixie-slim
root=$(cd "$(dirname "$0")/.." && pwd)
PORT=${PORT:-8197}
BASE=http://mb-app:8080

db_up() {
  docker network inspect mb >/dev/null 2>&1 || docker network create mb >/dev/null
  docker rm -f mb-db >/dev/null 2>&1 || true
  docker run -d --name mb-db --network mb --cpuset-cpus "$DB_CPUS" --shm-size 1g --tmpfs /var/lib/postgresql \
    -e POSTGRES_USER=music -e POSTGRES_PASSWORD=local -e POSTGRES_DB=music \
    postgres:19.0-trixie -c shared_buffers=1GB -c max_connections=100 >/dev/null
  until docker exec mb-db pg_isready -h 127.0.0.1 -U music -q; do sleep .3; done
  for m in "$root"/migrations/*.up.sql; do docker exec -i mb-db psql -qX -v ON_ERROR_STOP=1 -U music < "$m"; done
  docker exec -i mb-db psql -qX -v ON_ERROR_STOP=1 -U music < "$root/bench/seed.sql" >/dev/null
}
db_reset() { docker exec -i mb-db psql -qX -v ON_ERROR_STOP=1 -U music -c 'TRUNCATE artists, albums, tracks, plays, covers, playlists, playlist_tracks RESTART IDENTITY' && docker exec -i mb-db psql -qX -v ON_ERROR_STOP=1 -U music < "$root/bench/seed.sql" >/dev/null; }

# app_up blood|rust|raw [variáveis -e ...]
app_up() {
  kind=$1; shift
  case $kind in blood) bin=$root/out/api ;; rust) bin=$root/rust/target/release/api ;; raw) bin=$root/rust/target/release/raw ;; esac
  docker rm -f mb-app >/dev/null 2>&1 || true
  docker run -d --init --name mb-app --network mb --cpuset-cpus "$APP_CPUS" --cap-drop ALL --read-only \
    -p "127.0.0.1:$PORT:8080" -v "$bin:/api:ro" -e BIND=0.0.0.0 -e DATABASE_URL="postgres://music:local@mb-db:5432/music?sslmode=disable" "$@" $RUNTIME /api >/dev/null
  i=0; until curl -fs -o /dev/null "http://127.0.0.1:$PORT/healthz"; do i=$((i + 1)); [ $i -lt 50 ] || { docker logs mb-app; return 1; }; sleep .1; done
}
down() { docker rm -f mb-app mb-db >/dev/null 2>&1 || true; docker network rm mb >/dev/null 2>&1 || true; }
