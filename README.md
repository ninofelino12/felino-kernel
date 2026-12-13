# Nino Distro

Distro Linux minimalis berbasis Debian Live untuk perangkat x86_64.

## Perilaku utama

- Boot pertama langsung ke TTY/terminal, tanpa desktop environment.
- GUI tidak berjalan sebagai sesi desktop penuh.
- Perintah `chrome-gui` menyalakan Xorg + Openbox minimal dan hanya membuka Google Chrome.
- Aplikasi tambahan diambil dari `packages.txt` dan installer opsional pada repository GitHub saat image dibangun.

## Asumsi awal

- Arsitektur: `amd64`.
- Basis: Debian Bookworm Live.
- Mode boot: BIOS dan UEFI.
- Pengguna live: `nino`.
- Repository aplikasi default: `https://github.com/REPLACE-ME/nino-apps.git`.

Ganti nilai tersebut di `config.env` sebelum build.

## Build

Build image membutuhkan Linux dengan akses root, `live-build`, `debootstrap`, `xorriso`, dan koneksi internet. Jalankan:

```bash
sudo apt-get update
sudo apt-get install -y live-build debootstrap xorriso curl git ca-certificates
cp config.env.example config.env
# edit config.env dan isi APPS_REPO_URL
./build.sh
```

ISO akan dibuat di `build/nino-live-amd64.hybrid.iso`.

## Mengambil kernel Debian dan paket dasar

Untuk menyiapkan host build sekaligus mengunduh kernel Debian dan paket dasar ke cache lokal:

```bash
sudo ./scripts/bootstrap-debian-build.sh
```

Secara default skrip memakai Debian `bookworm` dan arsitektur `amd64`. Nilai dapat diubah:

```bash
sudo DEBIAN_SUITE=bookworm ARCH=amd64 ./scripts/bootstrap-debian-build.sh
```

Hasil unduhan berada di `artifacts/debian-packages/<suite>/<arch>/`. Skrip hanya mengunduh file `.deb`; paket tidak dipasang ke host kecuali toolchain build yang diperlukan.

## Uji cepat

Di VM (contoh QEMU):

```bash
qemu-system-x86_64 -m 2048 -enable-kvm \
  -cdrom build/nino-live-amd64.hybrid.iso
```

Pada terminal live:

```bash
chrome-gui
```

Untuk kembali ke terminal, tutup Chrome atau tekan `Ctrl+Alt+F1`.

## Format repository GitHub aplikasi

Repository aplikasi harus memiliki `packages.txt` dengan satu nama paket Debian per baris, serta `install.sh` opsional yang executable. `install.sh` dijalankan sebagai root di dalam filesystem image, jadi hanya gunakan repository yang dipercaya. Pin repository distro dan aplikasi ke tag atau commit tetap untuk build yang reproducible.
