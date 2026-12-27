#!/bin/bash
# Compila em out/pg o PostgreSQL que vai junto com o app no macOS, com o mínimo e nas mesmas pastas do Linux.
# Só depende do que já vem no sistema e acha os próprios arquivos em qualquer pasta.
set -euo pipefail
cd "$(dirname "$0")/../.."
export MACOSX_DEPLOYMENT_TARGET=15.0
version=19.0 sum=a89fd70efbad6a08c7dbed8d4872e3af30170d9e5ca9dc7906523be95b4e692d
root=$PWD; work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
curl -fsSL -o "$work/pg.tar.bz2" "https://ftp.postgresql.org/pub/source/v$version/postgresql-$version.tar.bz2"
echo "$sum  $work/pg.tar.bz2" | shasum -a 256 -c -
tar xjf "$work/pg.tar.bz2" -C "$work"; cd "$work/postgresql-$version"
home=/usr/lib/postgresql/19 share=/usr/share/postgresql/19
{ ./configure --prefix=$home --datadir=$share --without-readline --without-zlib --without-icu
  make -j"$(sysctl -n hw.ncpu)"; make install DESTDIR="$work/tudo"
  make -C contrib/pg_trgm install DESTDIR="$work/tudo"; } > "$work/log" 2>&1 || { tail -40 "$work/log"; exit 1; }

pg=$root/out/pg; from=$work/tudo; bin=$pg$home/bin; lib=$pg$home/lib
rm -rf "$pg"; mkdir -p "$bin" "$lib" "$pg/usr/share/postgresql" "$pg/licencas"
for f in postgres initdb pg_ctl psql pg_isready; do cp "$from$home/bin/$f" "$bin/"; done
for f in plpgsql pg_trgm dict_snowball libpq.5; do cp -L "$from$home/lib/$f.dylib" "$lib/"; done
cp -R "$from$share" "$pg$share"; rm -rf "$pg$share/man" "$pg$share/doc"
find "$pg$share/extension" -type f ! -name 'plpgsql*' ! -name 'pg_trgm*' -delete
cat COPYRIGHT src/backend/snowball/README > "$pg/licencas/postgresql-19"
# Cada programa procura a libpq ao lado dele, não em /usr/lib.
install_name_tool -id @rpath/libpq.5.dylib "$lib/libpq.5.dylib" 2>/dev/null
for f in "$bin"/* "$lib"/*; do
  install_name_tool -change $home/lib/libpq.5.dylib @loader_path/../lib/libpq.5.dylib "$f" 2>/dev/null
  codesign --force --sign - "$f" 2>/dev/null
  if otool -L "$f" | tail -n +2 | grep -vE '^\s+(/usr/lib/lib|/System/|@loader_path/|@rpath/libpq)'; then echo "$f depende de algo que não vai junto"; exit 1; fi
done
touch "$pg/pronto"; du -sh "$pg"
