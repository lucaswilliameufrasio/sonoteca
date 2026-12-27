#!/bin/sh
# Instala a Sonoteca na sua pasta pessoal, sem senha de administrador.
# Rodar de novo atualiza. Suas músicas, listas e curtidas não são tocadas.
set -eu
version=@VERSION@
url=${SONOTECA_RELEASE:-https://github.com/lucaswilliameufrasio/sonoteca/releases/download/v$version}
die() { echo "sonoteca: $1" >&2; exit 1; }
arch=$(uname -m)
sum() { sha256sum "$@"; }
case $(uname -s)-$arch in
  Linux-x86_64|Linux-aarch64)
    file=sonoteca-$version-linux-$arch.tar.gz; dir=${XDG_DATA_HOME:-$HOME/.local/share}/sonoteca-app; app=$dir
    if [ "$arch" = x86_64 ]; then grep -q avx2 /proc/cpuinfo || die "Este processador é antigo demais: a Sonoteca precisa de AVX2."
    else grep -q 'atomics.*asimddp' /proc/cpuinfo || die "Este processador é antigo demais: a Sonoteca precisa de ARMv8.2 com dotprod, como no Raspberry Pi 5."; fi
    glibc=$(getconf GNU_LIBC_VERSION 2>/dev/null | cut -d' ' -f2)
    [ -n "$glibc" ] && [ "$(printf '%s\n2.38\n' "$glibc" | sort -V | head -1)" = 2.38 ] || die "Precisa de glibc 2.38 ou mais nova (Ubuntu 24.04, Debian 13, Fedora 39)."
    unpack() { tar -xzf "$1" -C "$2" --strip-components 1; }; need="tar sha256sum" ;;
  Darwin-arm64)
    file=Sonoteca-$version-macos-arm64.app.zip; dir=$HOME/Applications/Sonoteca.app; app=$dir/Contents/Resources
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ] || die "Precisa do macOS 15 ou mais novo."
    sum() { shasum -a 256 "$@"; }
    unpack() { ditto -x -k "$1" "$2.zip" && rmdir "$2" && mv "$2.zip/Sonoteca.app" "$2" && rmdir "$2.zip"; }; need=ditto ;;
  *) die "Só há versão para Linux (x86_64 e arm64) e para Mac com Apple Silicon." ;;
esac
for c in curl $need; do command -v $c >/dev/null || die "Instale o $c."; done

tmp=$(mktemp -d); trap 'rm -rf "$tmp" "$dir.novo" "$dir.novo.zip"' EXIT
echo "Baixando a Sonoteca $version..."
curl -fL --progress-bar -o "$tmp/$file" "$url/$file"
curl -fsSL -o "$tmp/SHA256SUMS" "$url/SHA256SUMS"
(cd "$tmp" && grep "  $file\$" SHA256SUMS | sum -c - >/dev/null) || die "O arquivo baixado não confere. Nada foi instalado."

rm -rf "$dir.novo" "$dir.novo.zip"; mkdir -p "$dir.novo" "$HOME/.local/bin"
unpack "$tmp/$file" "$dir.novo"
rm -rf "$dir"; mv "$dir.novo" "$dir"
ln -sf "$app/sonoteca" "$HOME/.local/bin/sonoteca"
if [ "$arch" = arm64 ]; then
  echo "Pronto: a Sonoteca está em Aplicativos, na sua pasta pessoal."
  PATH=$PATH:/opt/homebrew/bin:/usr/local/bin; hint=" (com o Homebrew: brew install mpv ffmpeg)"
else "$app/sonoteca" shortcut; hint=; fi
for c in mpv ffprobe; do command -v $c >/dev/null || echo "Falta instalar: $([ $c = mpv ] && echo mpv || echo ffmpeg)$hint"; done
case ":$PATH:" in *":$HOME/.local/bin:"*) echo "Para abrir pelo terminal: sonoteca" ;; *) echo "Para abrir pelo terminal: $HOME/.local/bin/sonoteca" ;; esac
