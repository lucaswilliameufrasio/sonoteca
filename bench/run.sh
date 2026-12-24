#!/bin/bash
# Mede as três versões, girando a ordem. Uso: bench/run.sh [rodadas] [segundos]
# Grava uma linha JSON por medição em results/runs.jsonl
set -euo pipefail
. "$(dirname "$0")/env.sh"; . "$(dirname "$0")/load.sh"
rounds=${1:-5} secs=${2:-8}
trap down EXIT
bodies; db_up; out=$root/results/runs.jsonl; : > "$out"
measure() { # tipo rodada cenário modo [opções]
  k=$1 r=$2 s=$3 mode=$4; shift 4
  a=$(cpu_us mb-app) d=$(cpu_us mb-db)
  json=$(load "$s" "$secs" "$@")
  a2=$(cpu_us mb-app) d2=$(cpu_us mb-db)
  jq -c --arg k "$k" --argjson r "$r" --arg s "$s" --arg m "$mode" --argjson app $((a2 - a)) --argjson db $((d2 - d)) --argjson others "$b" '
    ([.statusCodeDistribution[]] | add) as $n | {kind:$k, round:$r, scenario:$s, mode:$m, rps:.summary.requestsPerSec, p50:(.latencyPercentiles.p50*1000), p99:(.latencyPercentiles.p99*1000), p999:(.latencyPercentiles["p99.9"]*1000), n:$n,
     bad:([.statusCodeDistribution|to_entries[]|select(.key!="200").value]|add // 0), errors:([.errorDistribution|to_entries[]|select(.key!="aborted due to deadline").value]|add // 0),
     app_us:($app/$n), app_cpus:($app/1e6/.summary.total), db_cpus:($db/1e6/.summary.total), others:$others}' <<<"$json" >> "$out"
}
# Processador usado por outros programas, em núcleos, durante 2 s.
busy() { awk 'NR==FNR{for(i=2;i<=9;i++)a[i]=$i;next}{for(i=2;i<=9;i++){d=$i-a[i];t+=d;if(i!=5&&i!=6)u+=d}printf "%.1f",u/t*'"$(nproc)"'}' <(head -1 /proc/stat) <(sleep 2; head -1 /proc/stat); }
quiet() { for _ in $(seq 60); do b=$(busy); if awk "BEGIN{exit !($b < 4)}"; then return; fi; sleep 5; done; echo "a máquina não sossegou: $b núcleos ocupados"; }
for r in $(seq "$rounds"); do
  case $((r % 3)) in 0) order="blood rust raw" ;; 1) order="rust raw blood" ;; 2) order="raw blood rust" ;; esac
  for k in $order; do
    db_reset; app_up "$k"; idle=$(cg mb-app memory.stat | awk '/^anon /{print $2}')
    load track 3 -c 64 >/dev/null; load play 1 -c 64 >/dev/null
    for s in health track artist history play save; do quiet; measure "$k" "$r" "$s" closed -c 64; done
    for c in 1 16 256 1000; do quiet; measure "$k" "$r" track "c$c" -c "$c"; done
    # Taxa fixa: mostra a espera de verdade, sem o gerador desacelerar junto com o servidor.
    quiet; measure "$k" "$r" track fixed -c 64 -q 30000 --latency-correction
    quiet; measure "$k" "$r" play fixed -c 64 -q 8000 --latency-correction
    jq -nc --arg k "$k" --argjson r "$r" --argjson i "$idle" --argjson m "$(cg mb-app memory.stat | awk '/^anon /{print $2}')" '{kind:$k,round:$r,memory_idle:$i,memory_after:$m}' >> "$out"
    [ "$(docker logs mb-app 2>&1 | wc -l)" = 1 ] || docker logs mb-app 2>&1 | tail -3
  done
  # Um núcleo só, com um reator no Blood e uma thread no tokio.
  for k in $order; do
    db_reset; APP_CPUS=0 app_up "$k" -e SHARDS=1 -e WORKERS=16; load track 2 -c 64 >/dev/null
    for s in health track artist play; do quiet; measure "$k" "$r" "$s" core1 -c 64; done
  done
  echo "rodada $r pronta; carga da máquina $(cut -d' ' -f1 /proc/loadavg)"
done
