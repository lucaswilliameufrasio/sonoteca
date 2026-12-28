#!/bin/bash
# Compila em out/media o mpv, o ffmpeg e o ffprobe que vão junto com o app: só áudio e capas, sob a LGPL.
# No Linux roda num contêiner Bookworm, para funcionar em sistemas com glibc mais antiga; no macOS, no próprio
# sistema. O que é baixado é conferido por SHA-256. Só dependem do que já vem no sistema (no Linux, o som:
# libasound e libpulse).
set -euo pipefail
cd "$(dirname "$0")/.."
stamp=$(cksum < packaging/media.sh)
[ "$(cat out/media/ready 2>/dev/null)" != "$stamp" ] || exit 0
if [ "$(uname -s)" != Darwin ] && [ -z "${IN_CONTAINER:-}" ]; then
  image=debian:bookworm-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c
  mkdir -p out
  exec docker run --rm --init --security-opt no-new-privileges -e IN_CONTAINER=1 -e OWNER="${SONOTECA_DOCKER_USER:-0:0}" \
    -v "$PWD/packaging:/w/packaging:ro" -v "$PWD/out:/w/out" "$image" bash /w/packaging/media.sh
fi
root=$PWD; work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
exec 3>&1 >"$work/log" 2>&1
trap 'code=$?; [ $code = 0 ] || tail -60 "$work/log" >&3; rm -rf "$work"' EXIT
if [ "$(uname -s)" = Darwin ]; then
  export MACOSX_DEPLOYMENT_TARGET=15.0; jobs=$(sysctl -n hw.ncpu); audio="-Dcoreaudio=enabled"; cxx=-lc++
  sum() { shasum -a 256 -c -; }
else
  apt-get update; apt-get install -y --no-install-recommends ca-certificates curl xz-utils gcc g++ make nasm ninja-build pkgconf python3 \
    zlib1g-dev libasound2-dev libpulse-dev
  jobs=$(nproc); audio="-Dalsa=enabled -Dpulse=enabled"; cxx=-lstdc++
  sum() { sha256sum -c -; }
fi
pre=$work/pre; mkdir -p "$pre" "$work/bin" "$work/licenses"
get() { # pasta sha256 endereço
  echo "== $1" >&3
  curl -fsSL --connect-timeout 20 --retry 5 --retry-all-errors -o "$work/tgz" "$3"; echo "$2  $work/tgz" | sum
  mkdir "$work/$1"; tar -xf "$work/tgz" -C "$work/$1" --strip-components 1; cd "$work/$1"
  echo "$1: $3" >> "$work/licenses/SOURCES"
}
license() { name=$1; shift; cat "$@" > "$work/licenses/$name"; }
gh=https://github.com
get meson 5d9174368bcbd90902a8283311ac28f8d8a4aca7e0a01a8da4d547917add3cf2 $gh/mesonbuild/meson/releases/download/1.13.1/meson-1.13.1.tar.gz
get markupsafe d10493b310df657ec6e719f2c3e49a2e9189bfe065e3ba4b9c339c586979d5bc $gh/pallets/markupsafe/archive/refs/tags/3.0.4.tar.gz
get jinja 2074b22a72caa65474902234b320d73463d6d4c223ee49f4b433495758356337 $gh/pallets/jinja/archive/refs/tags/3.1.6.tar.gz
get fast_float 9626c2e310e0ae2f96efb971ccfa612c92fe9a3a4b13620098bf95feaf9b25a6 $gh/fastfloat/fast_float/archive/refs/tags/v9.0.2.tar.gz
license fast_float LICENSE-MIT
# A libplacebo pede o cabeçalho mesmo sem Vulkan.
get vulkan-headers 836b7b577972bbc7b263a0f42471dae3763f73b1c9936c07995abf53daaaa182 $gh/KhronosGroup/Vulkan-Headers/archive/refs/tags/v1.4.372.tar.gz
export PYTHONPATH=$work/markupsafe/src:$work/jinja/src PYTHONDONTWRITEBYTECODE=1
# Só o que foi compilado aqui, para nada do Homebrew entrar sem querer.
export PKG_CONFIG_PATH=$pre/lib/pkgconfig
[ "$(uname -s)" != Darwin ] || export PKG_CONFIG_LIBDIR=$pre/lib/pkgconfig CMAKE=/usr/bin/false
build() {
  python3 "$work/meson/meson.py" setup b --prefix="$pre" --libdir=lib --buildtype=release --default-library=static \
    --prefer-static --wrap-mode=nofallback -Dauto_features=disabled "$@"
  ninja -C b -j"$jobs" install
}
# O mpv exige estas bibliotecas de texto e vídeo, mesmo só com áudio.
get freetype 93cd47eb719c325107f2d3cf087d06299e944c3b48a40b55537302304dea1dd5 https://download.savannah.gnu.org/releases/freetype/freetype-2.15.0.tar.xz
license freetype LICENSE.TXT docs/FTL.TXT; build
get fribidi 1de5e8073d035388b71d0b2d452b1da1f8caeea8a7702997b401fe1b6250727f $gh/fribidi/fribidi/releases/download/v1.0.18/fribidi-1.0.18.tar.xz
license fribidi COPYING; build -Ddocs=false -Dbin=false -Dtests=false
get harfbuzz e2ec49090744383cdbe7df808c1cedaafba06a97be8dc4211fe546ba585f12cb $gh/harfbuzz/harfbuzz/releases/download/15.2.0/harfbuzz-15.2.0.tar.xz
license harfbuzz COPYING; build
get libass 2dca25c0e0c837ddf00b52011b3f82cac1e4ddd3ad018227806b0c2288864acc $gh/libass/libass/releases/download/0.17.5/libass-0.17.5.tar.xz
license libass COPYING; build -Drequire-system-font-provider=false
get libplacebo f9e62d3774a9c4cfd198ec3abaa88294aaade2e31c04d5ab02bcf4abc98b1df5 $gh/haasn/libplacebo/archive/refs/tags/v7.387.0.tar.gz
license libplacebo LICENSE; mkdir -p 3rdparty; rm -rf 3rdparty/fast_float; cp -R "$work/fast_float" 3rdparty/fast_float
CPATH=$work/vulkan-headers/include build -Ddemos=false
# Tem um pouco de C++, e o arquivo dela não avisa quem liga em C.
echo "Libs: -L\${libdir} -lplacebo $cxx" > "$work/libs"; sed -i.bak -e "/^Libs:/{r $work/libs" -e "d;}" "$pre/lib/pkgconfig/libplacebo.pc"
get ffmpeg 1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433 https://ffmpeg.org/releases/ffmpeg-9.1.tar.xz
license ffmpeg LICENSE.md COPYING.LGPLv2.1
pcm=pcm_s16le,pcm_s16be,pcm_s24le,pcm_s24be,pcm_s32le,pcm_s32be,pcm_f32le,pcm_f32be,pcm_f64le,pcm_f64be,pcm_u8,pcm_s8,pcm_alaw,pcm_mulaw
./configure --prefix="$pre" --disable-shared --enable-static --disable-everything --disable-autodetect --disable-network --disable-doc \
  --disable-debug --disable-ffplay --enable-zlib --enable-protocol=file,pipe,fd \
  --enable-demuxer=aac,aiff,ape,ass,asf,caf,dsf,flac,image2,image2pipe,image_jpeg_pipe,image_png_pipe,image_webp_pipe,image_bmp_pipe,image_gif_pipe,matroska,mov,mp3,mpc,mpc8,ogg,tak,tta,w64,wav,wv \
  --enable-decoder=aac,aac_latm,alac,ape,flac,mp1float,mp2float,mp3float,mp3,mpc7,mpc8,opus,tak,tta,vorbis,wavpack,wmav1,wmav2,wmapro,dsd_lsbf,dsd_msbf,dsd_lsbf_planar,dsd_msbf_planar,adpcm_ms,adpcm_ima_wav,mjpeg,png,webp,vp8,bmp,gif,$pcm \
  --enable-parser=aac,aac_latm,flac,mjpeg,mpegaudio,opus,png,tak,vorbis,vp8,webp,gif,bmp --enable-encoder=mjpeg,pcm_s16le,pcm_f32le --enable-muxer=image2pipe,pcm_s16le,pcm_f32le,null \
  --enable-filter=scale,crop,format,null,copy,trim,aresample,aformat,anull,atrim,volume,ebur128,equalizer,lowshelf,highshelf
make -j"$jobs"; make install
get mpv bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd $gh/mpv-player/mpv/archive/refs/tags/v0.42.0.tar.gz
license mpv Copyright LICENSE.LGPL
# shellcheck disable=SC2086
build -Dgpl=false -Dgl=disabled -Dlibmpv=false -Dbuild-date=false $audio

cd "$root"; to=$root/out/media; rm -rf "$to"; mkdir -p "$to"
for p in mpv ffmpeg ffprobe; do
  cp "$pre/bin/$p" "$to/"; strip "$to/$p"
  if [ "$(uname -s)" = Darwin ]; then
    codesign --force --sign - "$to/$p"
    if otool -L "$to/$p" | tail -n +2 | grep -vE '^[[:space:]]+(/usr/lib/|/System/)'; then echo "$p depende de algo que não vai no app" >&3; exit 1; fi
  elif readelf -d "$to/$p" | grep NEEDED | grep -vE 'lib(c|m|stdc\+\+|gcc_s|asound|pulse|z)\.so|ld-linux'; then echo "$p depende de algo que não vai no app" >&3; exit 1; fi
  "$to/$p" -version >/dev/null 2>&1 || "$to/$p" --version >/dev/null
done
cp -R "$work/licenses" "$to/licenses"
echo "$stamp" > "$to/ready"
[ -z "${OWNER:-}" ] || chown -R "$OWNER" "$to"
du -sh "$to" >&3
