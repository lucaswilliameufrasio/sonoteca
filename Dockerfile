# Toolchain do Blood 0.0.21 com o que a janela do app precisa, para x86_64 e aarch64.
# Tudo o que é baixado é conferido por SHA-256.
FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      clang-19 lld-19 llvm-19 ca-certificates curl git unzip libc6-dev \
      libwayland-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev \
      mesa-vulkan-drivers \
    && rm -rf /var/lib/apt/lists/* \
    && for t in clang wasm-ld ld.lld llvm-ar; do ln -sf /usr/bin/$t-19 /usr/local/bin/$t; done
ARG BLOOD_VERSION=0.0.21
ARG WGPU_VERSION=29.0.1.1
RUN set -eu; arch=$(uname -m); \
    case $arch in \
      x86_64) name=x86_64; blood=d04da5052614a835d88a8b8f8e6a49d1a0351bdb8d20b0428f71d397247ab53c; \
        wgpu=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a ;; \
      aarch64) name=arm64; blood=6b64e1616218c160e4d42788cf559bff881f454b457e60e7df96f60ffa298870; \
        wgpu=015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a ;; \
      *) echo "sem Blood para $arch" >&2; exit 1 ;; \
    esac; \
    cd /tmp; \
    curl -fsSL -o b.tgz https://github.com/anomalyco/blood/releases/download/v${BLOOD_VERSION}/blood-${BLOOD_VERSION}-linux-$name.tar.gz; \
    curl -fsSL -o w.zip https://github.com/gfx-rs/wgpu-native/releases/download/v${WGPU_VERSION}/wgpu-linux-$arch-release.zip; \
    printf '%s  %s\n' $blood b.tgz $wgpu w.zip | sha256sum -c -; \
    mkdir -p /opt/blood /usr/local/include/webgpu; tar xzf b.tgz -C /opt/blood; unzip -q w.zip -d w; \
    find w -name '*.h' -exec cp {} /usr/local/include/webgpu/ \; ; cp w/lib/libwgpu_native.so /usr/local/lib/; \
    ldconfig; rm -rf b.tgz w.zip w
COPY cc-ui /usr/local/bin/cc-ui
ENV PATH=/opt/blood:$PATH BLOOD_CC=/usr/local/bin/cc-ui HOME=/cache
WORKDIR /work
