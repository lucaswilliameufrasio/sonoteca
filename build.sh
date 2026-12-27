#!/bin/sh
# Compila tudo em contêiner; no macOS, direto no sistema. Uso: ./build.sh [comparison]
# Com "comparison", compila também as versões em Rust usadas só na medição.
set -eu
cd "$(dirname "$0")"; mkdir -p out/lib
[ "$(uname -s)" != Darwin ] || exec packaging/macos/compile.sh
docker image inspect sonoteca-blood:0.0.21 >/dev/null 2>&1 || docker build -t sonoteca-blood:0.0.21 .
./b blood pkg fetch
./b blood build api.main --release -o out/api
./b blood build phone.main --release -o out/phone
./b blood build importer.main --release -o out/importer
./b blood build player.main --release -o out/player
./b cp /usr/local/lib/libwgpu_native.so /work/out/lib/
packaging/postgres.sh
packaging/media.sh
case ${1:-} in comparison|comparacao) ;; *) exit 0 ;; esac
# Mesmo alvo de CPU do padrão do Blood.
docker run --rm -e RUSTFLAGS="-C target-cpu=x86-64-v3" -v "$PWD/rust:/w" -v music-cargo:/usr/local/cargo/registry -w /w rust:1.100.1-slim-trixie cargo build --release --locked
ls -l out/api out/importer rust/target/release/api rust/target/release/raw
