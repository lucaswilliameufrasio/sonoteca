#!/bin/bash
# Compila tudo no próprio macOS (Apple Silicon, 15 ou mais novo). Precisa das Command Line Tools 16.3 ou mais novas.
set -euo pipefail
cd "$(dirname "$0")/../.."
[ "$(uname -m)" = arm64 ] || { echo "só há Blood para Mac com Apple Silicon"; exit 1; }
export MACOSX_DEPLOYMENT_TARGET=15.0 BLOOD_CC="$PWD/cc-ui"
blood=$PWD/.cache/blood-0.0.21
if [ ! -x "$blood/blood" ]; then
  mkdir -p "$blood"; tgz=$(mktemp)
  curl -fsSL -o "$tgz" https://github.com/anomalyco/blood/releases/download/v0.0.21/blood-0.0.21-macos-arm64.tar.gz
  echo "6e9ab48ee402bbec2d22ac5fcf414ab01d2fe5faec5a52c6204df1d299245f5a  $tgz" | shasum -a 256 -c -
  tar xzf "$tgz" -C "$blood"; rm "$tgz"
fi
PATH=$blood:$PATH
mkdir -p out
blood pkg fetch
for p in api phone importer player; do blood build $p.main --release -o out/$p; done
for p in flock setpriv setsid launcher; do clang -O2 -Wall -Wextra -Werror -o out/$p packaging/macos/$p.c; done
[ -e out/pg/ready ] || packaging/macos/postgres.sh
packaging/media.sh
