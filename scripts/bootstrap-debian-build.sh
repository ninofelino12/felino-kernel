#!/usr/bin/env bash
set -Eeuo pipefail

# Bootstrap host Debian/Ubuntu untuk membangun Felino OS.
# Mengunduh kernel Debian dan paket dasar ke artifacts/debian-packages.
# Jalankan dari root repository: sudo ./scripts/bootstrap-debian-build.sh

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SUITE="${DEBIAN_SUITE:-bookworm}"
ARCH="${ARCH:-amd64}"
CACHE_DIR="${ROOT_DIR}/artifacts/debian-packages/${SUITE}/${ARCH}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Jalankan dengan sudo: sudo $0" >&2
  exit 1
fi

case "${ARCH}" in
  amd64|arm64|armhf|i386) ;;
  *) echo "Arsitektur tidak didukung: ${ARCH}" >&2; exit 1 ;;
esac

export DEBIAN_FRONTEND=noninteractive

HOST_PACKAGES=(
  live-build
  debootstrap
  xorriso
  squashfs-tools
  syslinux-common
  isolinux
  grub-pc-bin
  grub-efi-amd64-bin
  grub-efi-ia32-bin
  mtools
  dosfstools
  ca-certificates
  curl
  wget
  git
  gnupg
  apt-transport-https
)

# Paket yang dimasukkan ke root filesystem Felino.
FELINO_PACKAGES=(
  linux-image-${ARCH}
  linux-headers-${ARCH}
  systemd-sysv
  udev
  dbus
  sudo
  bash
  coreutils
  util-linux
  procps
  iproute2
  iputils-ping
  net-tools
  pciutils
  usbutils
  ca-certificates
  curl
  wget
  git
  openssh-client
  nano
  less
  file
  unzip
  xorg
  openbox
  xinit
  xterm
  fonts-liberation
)

printf '[1/4] Memasang tool build host...\n'
apt-get update
apt-get install -y --no-install-recommends "${HOST_PACKAGES[@]}"

printf '[2/4] Menyiapkan repository Debian %s...\n' "${SUITE}"
mkdir -p "${CACHE_DIR}"
apt-get update

printf '[3/4] Mengunduh kernel Debian dan aplikasi dasar...\n'
cd "${CACHE_DIR}"
for package in "${FELINO_PACKAGES[@]}"; do
  echo "  - ${package}"
  # apt-get download tidak menginstal paket ke host; hanya menyimpan .deb.
  apt-get download "${package}" || {
    echo "Peringatan: paket ${package} tidak tersedia untuk ${ARCH}; dilewati." >&2
  }
done

printf '[4/4] Menulis manifest paket...\n'
printf '%s\n' "${FELINO_PACKAGES[@]}" > packages.manifest
cat > metadata.txt <<EOF
suite=${SUITE}
architecture=${ARCH}
fetched_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
EOF

printf '\nSelesai. Paket tersedia di:\n%s\n' "${CACHE_DIR}"
printf 'Kernel utama: %s\n' "${CACHE_DIR}/linux-image-${ARCH}_*.deb"
