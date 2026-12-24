#!/bin/bash
# O que acontece quando algo dá errado. Uso: bench/chaos.sh [segundos do teste longo]
set -euo pipefail
. "$(dirname "$0")/env.sh"; . "$(dirname "$0")/load.sh"
long=${1:-180}
trap 'docker unpause mb-db >/dev/null 2>&1 || true; down' EXIT
bodies; db_up
sum() { jq -r '"  respostas \(.statusCodeDistribution) erros \(.errorDistribution) p99 \(.latencyPercentiles.p99*1000|round) ms, pior \(.summary.slowest*1000|round) ms"'; }
state() { docker inspect mb-app --format '  processo: {{.State.Status}}, saída {{.State.ExitCode}}'; }
after() { for i in $(seq 50); do [ "$(curl -s -m 2 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/tracks/$i")" = 200 ] && echo -n . || echo -n X; done | sed 's/^/  50 pedidos depois: /'; echo; }
anon() { cg mb-app memory.stat | awk '/^anon /{printf "%.1f MB", $2/1048576}'; }
for k in ${KINDS:-blood rust raw}; do
  echo "=== $k"
  app_up "$k"
  echo "- todas as conexões do banco derrubadas, 3 vezes, a 5.000 req/s"
  load track 6 -c 64 -q 5000 --latency-correction | sum & p=$!
  for _ in 1 2 3; do sleep 1.5; docker exec mb-db psql -qXAt -U music -c "SELECT count(pg_terminate_backend(pid)) FROM pg_stat_activity WHERE pid <> pg_backend_pid() AND datname='music'" >/dev/null; done; wait $p; after; state
  echo "- banco congelado por 4 s, a 2.000 req/s; rota sem banco durante o congelamento"
  load track 9 -c 200 -q 2000 --latency-correction | sum & p=$!
  sleep 3; docker pause mb-db >/dev/null; sleep 1; curl -s -m 3 -o /dev/null -w '  sem banco: %{http_code} em %{time_total}s\n' "http://127.0.0.1:$PORT/healthz" || echo "  sem banco: sem resposta"; sleep 3; docker unpause mb-db >/dev/null; wait $p; after; state
  echo "- 2.000 conexões que mandam meio cabeçalho e param, por 40 s"
  node "$root/bench/slow.mjs" "$PORT" 40 & p=$!; sleep 3
  curl -s -m 5 -o /dev/null -w '  pedido normal no meio: %{http_code} em %{time_total}s\n' "http://127.0.0.1:$PORT/tracks/7" || echo "  pedido normal no meio: sem resposta"; wait $p; state
  echo "- SIGTERM com 64 conexões em carga"
  load history 4 -c 64 | sum & p=$!; sleep 2.5; t=$(date +%s%N); docker stop -t 15 mb-app >/dev/null; echo "  parou em $((($(date +%s%N) - t) / 1000000)) ms"; wait $p; state
  echo "- $long s a 20.000 req/s misturados"
  app_up "$k"; echo "  memória: início $(anon)"
  load track "$long" -c 32 -q 12000 > /dev/null & a=$!; load play "$long" -c 32 -q 5000 >/dev/null & b=$!; load artist "$long" -c 32 -q 3000 | sum & c=$!
  for q in 1 2 3; do sleep $((long / 4)); echo "  memória aos $((long * q / 4)) s: $(anon)"; done; wait $a $b $c; echo "  memória no fim: $(anon)"; state
  docker logs mb-app 2>&1 | sort | uniq -c | sort -rn | cut -c1-160 | head -4
done
