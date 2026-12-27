#!/bin/bash
# Gera em dist/ o Sonoteca.app, em .dmg e .app.zip, a partir do que o ./build.sh compilou.
# Precisa do rsvg-convert (brew install librsvg) para o ícone.
set -euo pipefail
cd "$(dirname "$0")/../.."
version=$(cat VERSION); name=Sonoteca-$version-macos-arm64
for f in api phone importer player flock setpriv setsid launcher pg/ready media/ready; do [ -e "out/$f" ] || { echo "falta out/$f: rode ./build.sh"; exit 1; }; done
rm -rf dist; mkdir -p dist; work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
app=$work/imagem/Sonoteca.app; res=$app/Contents/Resources; mkdir -p "$app/Contents/MacOS" "$res"/{out,migrations,licenses}
for f in api phone importer player flock setpriv setsid launcher; do cp "out/$f" "$app/Contents/MacOS/"; done
cp out/media/{mpv,ffmpeg,ffprobe} "$app/Contents/MacOS/"; cp -R out/media/licenses "$res/licenses/media"
cp sonoteca VERSION LICENSE "$res/"; cp -R assets "$res/"; rm -f "$res"/assets/fonts/*.py
cp migrations/*.up.sql "$res/migrations/"
cp -R out/pg "$res/out/"; rm "$res/out/pg/ready"; mv "$res/out/pg/licenses" "$res/licenses/postgresql"
cp packaging/licenses/blood* "$res/licenses/"
sed "s/@VERSION@/$version/" packaging/macos/Info.plist > "$app/Contents/Info.plist"; plutil -lint "$app/Contents/Info.plist"

# O desenho ocupa 824 de 1024 pontos, como nos outros ícones do sistema.
icon=$work/sonoteca.iconset; mkdir "$icon"
rsvg-convert -w 824 -h 824 --page-width 1024 --page-height 1024 --top 100 --left 100 assets/sonoteca.svg -o "$work/icone.png"
for s in 16 32 128 256 512; do
  sips -z $s $s "$work/icone.png" --out "$icon/icon_${s}x$s.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) "$work/icone.png" --out "$icon/icon_${s}x$s@2x.png" >/dev/null
done
iconutil -c icns "$icon" -o "$res/sonoteca.icns"

# Assinatura local ("ad hoc"), sem certificado da Apple: basta para rodar, não para passar direto pelo Gatekeeper.
chmod -R u=rwX,go=rX "$app"; xattr -cr "$app"
for f in "$res"/out/pg/usr/lib/postgresql/19/{bin,lib}/* "$app"/Contents/MacOS/*; do codesign --force --sign - "$f"; done
codesign --force --sign - "$app"; codesign --verify --deep --strict --verbose=2 "$app"

ditto -c -k --keepParent "$app" "dist/$name.app.zip"
ln -s /Applications "$work/imagem/Applications"
# O hdiutil às vezes responde "Resource busy" sem motivo.
for try in 1 2 3; do hdiutil create -volname Sonoteca -srcfolder "$work/imagem" -ov -format UDZO "dist/$name.dmg" && break; [ $try != 3 ] || exit 1; sleep 5; done
sed "s/@VERSION@/$version/" packaging/install.sh > dist/sonoteca-installer.sh
(cd dist && shasum -a 256 -- * > SHA256SUMS)
ls -lh dist
