#!/bin/bash
# Gera em dist/ os arquivos da release a partir do que o ./build.sh compilou.
# Precisa de docker e appimagetool. A arquitetura é a do computador que compila.
set -euo pipefail
cd "$(dirname "$0")/.."
[ "$(uname -s)" != Darwin ] || exec packaging/macos/package.sh
arch=$(uname -m); case $arch in x86_64) deb_arch=amd64 ;; aarch64) deb_arch=arm64 ;; *) echo "sem pacote para $arch"; exit 1 ;; esac
version=$(cat VERSION); name=sonoteca-$version-linux-$arch
for f in out/api out/phone out/importer out/player out/lib/libwgpu_native.so out/pg/lib out/media/ready; do [ -e "$f" ] || { echo "falta $f: rode ./build.sh"; exit 1; }; done
rm -rf dist; mkdir -p "dist/$name"; app=dist/$name
mkdir -p "$app"/{out,packaging,migrations,licenses}
cp sonoteca VERSION LICENSE "$app/"; cp -r assets "$app/"; rm -f "$app"/assets/fonts/*.py
cp packaging/sonoteca.desktop "$app/packaging/"; cp migrations/*.up.sql "$app/migrations/"
cp -r out/api out/phone out/importer out/player out/lib out/pg out/media "$app/out/"; mv "$app/out/pg/licenses" "$app/licenses/postgresql"
mv "$app/out/media/licenses" "$app/licenses/media"; rm "$app/out/media/ready"
cp packaging/licenses/* "$app/licenses/"
chmod -R u=rwX,go=rX "$app"

# A mesma glibc que o instalador e o .deb pedem.
glibc=$(find "$app/out" -type f -exec grep -aoh 'GLIBC_2\.[0-9]*' {} + | sort -Vu | tail -1)
[ "$(printf '%s\nGLIBC_2.38\n' "$glibc" | sort -V | tail -1)" = GLIBC_2.38 ] || { echo "algum programa pede $glibc, mais nova que a 2.38 prometida"; exit 1; }

tar -C dist --owner=0 --group=0 -czf "dist/$name.tar.gz" "$name"

mkdir -p dist/AppDir; cp -r "$app/." dist/AppDir/
ln -s sonoteca dist/AppDir/AppRun; cp packaging/sonoteca.desktop assets/sonoteca.svg dist/AppDir/
ARCH=$arch VERSION=$version appimagetool --no-appstream ${APPIMAGE_RUNTIME:+--runtime-file "$APPIMAGE_RUNTIME"} dist/AppDir "dist/Sonoteca-$version-$arch.AppImage" >dist/appimage.log 2>&1 || { tail dist/appimage.log; exit 1; }

deb=dist/deb; mkdir -p $deb/{DEBIAN,opt,usr/bin,usr/share/applications,usr/share/icons/hicolor/scalable/apps}
cp -r "$app" $deb/opt/sonoteca; ln -s /opt/sonoteca/sonoteca $deb/usr/bin/sonoteca
cp packaging/sonoteca.desktop $deb/usr/share/applications/; cp assets/sonoteca.svg $deb/usr/share/icons/hicolor/scalable/apps/
cat > $deb/DEBIAN/control <<C
Package: sonoteca
Version: $version
Architecture: $deb_arch
Maintainer: Lucas Eufrasio <https://github.com/lucaswilliameufrasio/sonoteca>
Installed-Size: $(du -sk "$app" | cut -f1)
Depends: libc6 (>= 2.38), libasound2t64 | libasound2, libpulse0, zlib1g, curl, util-linux, iproute2, tzdata, libvulkan1, libwayland-client0, libxkbcommon0, libxcb1, libxcb-randr0, libharfbuzz0b, libfontconfig1, libfreetype6
Recommends: mesa-vulkan-drivers, kdialog | zenity, libnotify-bin
Section: sound
Priority: optional
Homepage: https://github.com/lucaswilliameufrasio/sonoteca
Description: Player de música para a sua coleção de arquivos
 Capas, fila, listas, curtidas, letras e histórico, tudo no seu computador.
C
./b dpkg-deb --root-owner-group -Zxz --build dist/deb "dist/sonoteca_${version}_${deb_arch}.deb" >/dev/null

sed "s/@VERSION@/$version/" packaging/install.sh > dist/sonoteca-installer.sh
rm -rf dist/AppDir dist/deb dist/appimage.log "$app"
(cd dist && sha256sum -- * > SHA256SUMS)
ls -lh dist
