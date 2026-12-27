#!/bin/sh
# Roda o toolchain do Blood no container: ./b blood check
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$here/.cache"
# Com o Docker rodando como root (é assim no GitHub Actions), SONOTECA_DOCKER_USER=UID:GID deixa os arquivos no seu nome.
exec docker run --rm --init --cap-drop ALL --security-opt no-new-privileges \
  ${SONOTECA_DOCKER_USER:+--user "$SONOTECA_DOCKER_USER"} -v "$here:/work" -v "$here/.cache:/cache" sonoteca-blood:0.0.21 "$@"
