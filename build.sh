#!/bin/sh
# Compila as duas versões em contêiner. Uso: ./build.sh
set -eu
cd "$(dirname "$0")"; mkdir -p out
./b blood build api.main --release -o out/api
./b blood build importer.main --release -o out/importer
# Mesmo alvo de CPU do padrão do Blood.
docker run --rm -e RUSTFLAGS="-C target-cpu=x86-64-v3" -v "$PWD/rust:/w" -v music-cargo:/usr/local/cargo/registry -w /w rust:1.100.1-slim-trixie cargo build --release --locked
ls -l out/api out/importer rust/target/release/api rust/target/release/raw
