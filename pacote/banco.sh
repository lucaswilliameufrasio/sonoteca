#!/bin/sh
# Separa em out/pg o PostgreSQL que vai junto com o app, com as bibliotecas e licenças dele.
# Bookworm, e não trixie, para funcionar em sistemas com glibc mais antiga.
set -eu
cd "$(dirname "$0")/.."
image=postgres:19.0-bookworm@sha256:4883da92f5782327992f60b6ce96c4f20040c73bad8486cf8c40f9ed4c0b578b
rm -rf out/pg; mkdir -p out/pg
docker run --rm --entrypoint bash "$image" -c '
  set -euo pipefail
  b=usr/lib/postgresql/19/bin; l=usr/lib/postgresql/19/lib; d=/tmp/pg; mkdir -p $d/$b $d/$l $d/lib $d/licencas $d/usr/share/postgresql
  cd /
  for f in postgres initdb pg_ctl psql pg_isready; do cp $b/$f $d/$b/; done
  for f in plpgsql pg_trgm dict_snowball; do cp $l/$f.so $d/$l/; done
  cp -rL usr/share/postgresql/19 $d/usr/share/postgresql/19
  cd $d/usr/share/postgresql/19; rm -rf man; find extension -type f ! -name "plpgsql*" ! -name "pg_trgm*" -delete; cd /
  # Tudo menos a glibc, que tem de ser a do sistema.
  ldd $d/$b/* $d/$l/*.so | awk "/=> \//{print \$3}" | sort -u | grep -vE "/(libc|libm|libdl|libpthread|librt|libresolv|ld-linux[^/]*)\.so" > /tmp/libs
  while read -r f; do cp -L "$f" $d/lib/; dpkg -S "$(readlink -f "$f")" "$f" 2>/dev/null || dpkg -S "*/$(basename "$(readlink -f "$f")")" ; done < /tmp/libs | cut -d: -f1 | sort -u > /tmp/pkgs
  echo postgresql-19 >> /tmp/pkgs
  while read -r p; do cp -L "/usr/share/doc/$p/copyright" "$d/licencas/$p" || echo "sem licença: $p" >&2; done < /tmp/pkgs
  # Cada arquivo sabe onde estão as bibliotecas: LD_LIBRARY_PATH vazaria para o sh do sistema.
  { apt-get update && apt-get install -y --no-install-recommends patchelf; } >/dev/null 2>&1
  patchelf --force-rpath --set-rpath "\$ORIGIN/../../../../../lib" $d/$b/*
  patchelf --force-rpath --set-rpath "\$ORIGIN/../../../../../lib" $d/$l/*.so
  patchelf --force-rpath --set-rpath "\$ORIGIN" $d/lib/*
  tar -C $d -c .' | tar -C out/pg -x
du -sh out/pg; ls out/pg/licencas | wc -l
