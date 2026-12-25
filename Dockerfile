# Toolchain do Blood com o que a janela do app precisa. A base vem do Dockerfile do blood-lab.
FROM blood-lab:0.0.21
RUN apt-get update && apt-get install -y --no-install-recommends unzip \
      libwayland-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev \
      mesa-vulkan-drivers \
    && rm -rf /var/lib/apt/lists/*
ARG WGPU_VERSION=29.0.1.1
ARG WGPU_SHA256=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a
RUN curl -fsSL -o /tmp/w.zip https://github.com/gfx-rs/wgpu-native/releases/download/v${WGPU_VERSION}/wgpu-linux-x86_64-release.zip \
    && echo "${WGPU_SHA256}  /tmp/w.zip" | sha256sum -c - \
    && unzip -q /tmp/w.zip -d /tmp/w && mkdir -p /usr/local/include/webgpu \
    && find /tmp/w -name '*.h' -exec cp {} /usr/local/include/webgpu/ \; && cp /tmp/w/lib/libwgpu_native.so /usr/local/lib/ \
    && ldconfig && rm -rf /tmp/w /tmp/w.zip
COPY cc-ui /usr/local/bin/cc-ui
ENV BLOOD_CC=/usr/local/bin/cc-ui
