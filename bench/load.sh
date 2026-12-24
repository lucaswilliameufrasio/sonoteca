# Funções de carga. Requer env.sh. load CENARIO SEGUNDOS [opções do oha] -> JSON do oha
load() {
  s=$1 secs=$2; shift 2
  case $s in
    health) set -- "$@" "$BASE/healthz" ;;
    track) set -- "$@" --rand-regex-url "$BASE/tracks/[1-9][0-9]{4}" ;;
    artist) set -- "$@" --rand-regex-url "$BASE/artists/[1-9][0-9]{2}/tracks" ;;
    history) set -- "$@" "$BASE/history" ;;
    play) set -- "$@" -m POST --rand-regex-url "$BASE/tracks/[1-9][0-9]{4}/plays" ;;
    save) set -- "$@" -m POST -H 'content-type: application/json' -Z /bodies "$BASE/tracks" ;;
  esac
  docker run --rm --network mb --cpuset-cpus "$LOAD_CPUS" --ulimit nofile=65535:65535 -v "$root/results/bodies:/bodies:ro" "$OHA" \
    --no-tui --output-format json -z "${secs}s" "$@"
}
bodies() { mkdir -p "$root/results"; awk 'BEGIN{for(i=1;i<=20000;i++)printf "{\"path\":\"/musica/%d.flac\",\"title\":\"Faixa %d\",\"artist\":\"Artista %d\",\"album\":\"Novo %d\",\"year\":2026,\"number\":%d,\"duration_ms\":%d,\"codec\":\"flac\"}\n",i*6,i,1+i%2000,i%10000,1+i%12,180000+i}' > "$root/results/bodies"; }
# Tempo de CPU e pico de memória do contêiner, pelo cgroup.
cg() { docker exec "$1" cat /sys/fs/cgroup/"$2"; }
cpu_us() { cg "$1" cpu.stat | awk '/^usage_usec/{print $2}'; }
