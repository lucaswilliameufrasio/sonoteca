#!/bin/sh
# Instala a Sonoteca na sua pasta pessoal, sem senha de administrador.
# Rodar de novo atualiza. Suas músicas, listas e curtidas não são tocadas.
set -eu
version=@VERSAO@
name=sonoteca-$version-linux-x86_64
url=${SONOTECA_RELEASE:-https://github.com/lucaswilliameufrasio/sonoteca/releases/download/v$version}
die() { echo "sonoteca: $1" >&2; exit 1; }

[ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ] || die "Só há versão para Linux x86_64."
grep -q avx2 /proc/cpuinfo || die "Este processador é antigo demais: a Sonoteca precisa de AVX2."
glibc=$(getconf GNU_LIBC_VERSION 2>/dev/null | cut -d' ' -f2)
[ -n "$glibc" ] && [ "$(printf '%s\n2.38\n' "$glibc" | sort -V | head -1)" = 2.38 ] || die "Precisa de glibc 2.38 ou mais nova (Ubuntu 24.04, Debian 13, Fedora 39)."
for c in curl tar sha256sum; do command -v $c >/dev/null || die "Instale o $c."; done

dir=${XDG_DATA_HOME:-$HOME/.local/share}/sonoteca-app
tmp=$(mktemp -d); trap 'rm -rf "$tmp" "$dir.novo"' EXIT
echo "Baixando a Sonoteca $version..."
curl -fL --progress-bar -o "$tmp/$name.tar.gz" "$url/$name.tar.gz"
curl -fsSL -o "$tmp/SHA256SUMS" "$url/SHA256SUMS"
(cd "$tmp" && grep "  $name.tar.gz\$" SHA256SUMS | sha256sum -c - >/dev/null) || die "O arquivo baixado não confere. Nada foi instalado."

rm -rf "$dir.novo"; mkdir -p "$dir.novo" "$HOME/.local/bin"
tar -xzf "$tmp/$name.tar.gz" -C "$dir.novo" --strip-components 1
rm -rf "$dir"; mv "$dir.novo" "$dir"
ln -sf "$dir/sonoteca" "$HOME/.local/bin/sonoteca"
"$dir/sonoteca" atalho
for c in mpv ffprobe; do command -v $c >/dev/null || echo "Falta instalar: $([ $c = mpv ] && echo mpv || echo ffmpeg)"; done
case ":$PATH:" in *":$HOME/.local/bin:"*) echo "Para abrir pelo terminal: sonoteca" ;; *) echo "Para abrir pelo terminal: $HOME/.local/bin/sonoteca" ;; esac
