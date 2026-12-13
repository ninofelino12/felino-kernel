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

Ganti nilai tersebut di `config.env` sebelum build. Source code aplikasi tidak perlu berada di repository ini.

## Build

Build image membutuhkan Linux dengan akses root, `live-build`, `debootstrap`, `xorriso`, dan koneksi internet. Jalankan:

```bash
sudo apt-get update
sudo apt-get install -y live-build debootstrap xorriso curl git ca-certificates
cp config.env.example config.env
# edit config.env bila ingin memakai packages.txt/install.sh dari repo aplikasi terpisah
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

## Browser dan SSH bersamaan

Image memasang ekstensi **Secure Shell** Chrome secara otomatis melalui kebijakan Chrome. Setelah masuk ke GUI, ekstensi dapat dibuka dengan:

```bash
chrome-ssh
```

Untuk langsung membuka target tertentu:

```bash
chrome-ssh admin@server.example.com:22
```

Atau tetapkan target melalui environment variable:

```bash
export FELINO_SSH_TARGET=admin@server.example.com:22
chrome-ssh
```

Format ini membuka direct link Secure Shell `chrome-extension://...#user@host:port`. Password tidak pernah disimpan di skrip; masukkan password pada prompt Secure Shell atau gunakan SSH key.

Browser biasa tetap dapat digunakan dengan `chrome-gui`. SSH native juga tersedia langsung dari terminal:

```bash
ssh user@server
```

Dengan layout TTY ini, gunakan `Ctrl+Alt+F1` untuk terminal utama dan `Ctrl+Alt+F7` untuk kembali ke sesi grafis jika diperlukan. Secure Shell menggunakan ID ekstensi Chrome Web Store `iodihamcpbpeioajjeobimgagajmlibd`.

## Format repository GitHub aplikasi

Ada tiga lokasi untuk daftar atau artefak aplikasi:

1. `config/package-lists/nino.list.chroot` untuk paket bawaan distro.
2. `packages.txt` di root repository aplikasi GitHub untuk nama paket Debian dari repository APT.
3. `artifacts/*.deb` di repository aplikasi untuk paket `.deb` milik Anda.

Contoh struktur repository aplikasi:

```text
nino-apps/
├── packages.txt
├── artifacts/
│   └── aplikasi-kustom_1.0.0_amd64.deb
└── install.sh
```

`install.sh` bersifat opsional, executable, dan dijalankan sebagai root di dalam filesystem image. Karena itu, hanya gunakan repository yang dipercaya. Pin repository distro dan aplikasi ke tag atau commit tetap untuk build yang reproducible.

### Artefak dari URL repository aplikasi

Untuk menjaga source code tetap di repository terpisah, isi `config/artifacts.txt` hanya dengan URL release artefak dan SHA-256-nya:

```text
binary|https://github.com/ORG/felino-app/releases/download/v1.0.0/felino-app-linux-amd64|SHA256_64_HEX|/usr/local/bin/felino-app
deb|https://github.com/ORG/felino-app/releases/download/v1.0.0/felino-app_1.0.0_amd64.deb|SHA256_64_HEX|
```

`binary` dipasang sebagai executable pada `install_path`, sedangkan `deb` dipasang dengan `dpkg`. URL wajib HTTPS dan SHA-256 wajib diisi. Build akan mengunduh serta memverifikasi artefak sebelum memasukkannya ke ISO.

## Membuat daftar semua artefak

Simpan binary Go, paket `.deb`, arsip, atau artefak lain di folder `artifacts/`, lalu buat manifest:

```bash
./scripts/list-artifacts.sh artifacts artifacts.manifest
```

Manifest berisi path, ukuran byte, SHA-256, dan tipe file. Contoh hasil:

```text
# path  size_bytes  sha256  type
artifacts/felino-app  8421376  ...  ELF 64-bit LSB pie executable
artifacts/felino_1.0.0_amd64.deb  1234567  ...  Debian binary package
```
