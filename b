#!/bin/sh
# Roda o toolchain do Blood no container: ./b blood check
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$here/.cache"
exec docker run --rm --init --cap-drop ALL --security-opt no-new-privileges \
  -v "$here:/work" -v "$here/.cache:/cache" sonoteca-blood:0.0.21 "$@"
