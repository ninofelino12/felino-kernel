#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

[ -f config.env ] || { echo "Buat config.env dari config.env.example terlebih dahulu." >&2; exit 1; }
# shellcheck disable=SC1091
source config.env

: "${APPS_REPO_REF:=main}"
: "${DEBIAN_SUITE:=bookworm}"
: "${ARCH:=amd64}"

rm -rf build/apps
mkdir -p build/apps

if [ -n "${APPS_REPO_URL:-}" ]; then
  echo "[1/5] Mengambil repository aplikasi: $APPS_REPO_URL ($APPS_REPO_REF)"
  git clone --depth 1 --branch "$APPS_REPO_REF" "$APPS_REPO_URL" build/apps/repo
else
  echo "[1/5] Repository source aplikasi dilewati; memakai manifest URL artefak"
  mkdir -p build/apps/repo
fi

if [ ! -f build/apps/repo/packages.txt ]; then : > build/apps/repo/packages.txt; fi

rm -rf config/includes.chroot/opt/nino-apps
mkdir -p config/includes.chroot/opt/nino-apps
cp -a build/apps/repo/. config/includes.chroot/opt/nino-apps/

echo "[2/5] Mengambil artefak remote"
./scripts/fetch-artifacts.sh

# Hook membaca file ini saat root filesystem dibangun.
printf '%s\n' "$DISTRO_NAME" > config/includes.chroot/etc/nino-distro-name

 echo "[3/5] Menyiapkan live-build"
rm -rf config/auto
mkdir -p config/auto
cat > config/auto/config <<EOF
#!/bin/sh
set -e
lb config noauto \\
  --distribution "$DEBIAN_SUITE" \\
  --architectures "$ARCH" \\
  --binary-images iso-hybrid \\
  --archive-areas "main contrib non-free non-free-firmware" \\
  --apt-recommends false \\
  --bootappend-live "boot=live components username=nino hostname=nino" \\
  --debian-installer false
EOF
chmod +x config/auto/config

./config/auto/config

echo "[4/5] Membangun filesystem dan ISO"
lb build

mkdir -p build
cp live-image-"$ARCH".hybrid.iso "build/${DISTRO_NAME}-live-${ARCH}.hybrid.iso"
echo "[5/5] Selesai: build/${DISTRO_NAME}-live-${ARCH}.hybrid.iso"
