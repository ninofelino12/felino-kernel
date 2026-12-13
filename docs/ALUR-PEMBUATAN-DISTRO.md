# Alur Pembuatan Distro Felino

Dokumen ini menjelaskan proses lengkap pembuatan ISO Felino: distro minimal berbasis Debian Live, boot pertama ke terminal, GUI opsional hanya untuk Chrome, Secure Shell di Chrome, dan aplikasi Go yang diambil sebagai artefak dari repository terpisah.

## 1. Arsitektur repository

Pisahkan source code aplikasi dari repository builder distro:

```text
Repository aplikasi Go                 Repository distro
felino-app/                            felino-kernel/
├── cmd/                               ├── config/
├── internal/                          │   ├── artifacts.txt
├── go.mod                             │   ├── package-lists/
└── .github/workflows/release.yml     │   └── hooks/
                                       ├── scripts/
                                       ├── build.sh
                                       └── README.md
```

Repository aplikasi menghasilkan release artifact. Repository `felino-kernel` hanya menyimpan alamat artifact, SHA-256, dan aturan instalasinya.

## 2. Prasyarat mesin build

Gunakan Debian atau Ubuntu 64-bit dengan akses root dan koneksi internet.

```bash
sudo apt-get update
sudo apt-get install -y git ca-certificates curl
```

Clone repository builder:

```bash
git clone https://github.com/ninofelino12/felino-kernel.git
cd felino-kernel
```

## 3. Siapkan source aplikasi Go di repository terpisah

Contoh struktur aplikasi:

```text
felino-app/
├── cmd/felino-app/main.go
├── go.mod
└── .github/workflows/release.yml
```

Build binary Linux `amd64`:

```bash
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
  go build -trimpath -ldflags="-s -w" \
  -o felino-app-linux-amd64 ./cmd/felino-app
```

Untuk distro Felino, binary statis lebih mudah dipasang daripada membawa Go runtime ke dalam ISO.

## 4. Publikasikan artifact aplikasi

Upload binary ke GitHub Release pada repository aplikasi, misalnya:

```text
https://github.com/ORG/felino-app/releases/download/v1.0.0/felino-app-linux-amd64
```

Hitung SHA-256 binary:

```bash
sha256sum felino-app-linux-amd64
```

Simpan nilai 64 karakter hasil perintah tersebut. Jangan memakai checksum yang dibuat dari source code atau file yang berbeda.

Jika aplikasi membutuhkan service systemd atau dependency Debian, buat `.deb` dan upload juga:

```text
https://github.com/ORG/felino-app/releases/download/v1.0.0/felino-app_1.0.0_amd64.deb
```

## 5. Daftarkan URL artifact di Felino

Edit:

```text
config/artifacts.txt
```

Format setiap baris:

```text
type|url|sha256|install_path
```

Contoh binary Go:

```text
binary|https://github.com/ORG/felino-app/releases/download/v1.0.0/felino-app-linux-amd64|0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef|/usr/local/bin/felino-app
```

Contoh `.deb`:

```text
deb|https://github.com/ORG/felino-app/releases/download/v1.0.0/felino-app_1.0.0_amd64.deb|abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789|
```

Aturan keamanan:

- Gunakan URL `https`.
- Selalu isi SHA-256.
- Pin versi ke GitHub Release/tag, jangan gunakan URL `latest` untuk build produksi.
- Jangan menaruh password, private key, token, atau credential di URL.

## 6. Tambahkan paket dasar distro

Paket yang selalu ada di image ditulis di:

```text
config/package-lists/nino.list.chroot
```

Contoh:

```text
sudo
curl
git
xorg
openbox
xinit
xterm
```

Paket dari repository APT aplikasi dapat ditambahkan melalui `packages.txt` pada repository aplikasi terpisah jika `APPS_REPO_URL` digunakan.

## 7. Konfigurasi repository aplikasi opsional

Jika hanya memakai URL artifact, kosongkan `APPS_REPO_URL` di `config.env`:

```env
APPS_REPO_URL=
APPS_REPO_REF=main
```

Jika membutuhkan `packages.txt` atau `install.sh` dari repository terpisah:

```env
APPS_REPO_URL=https://github.com/ORG/felino-app.git
APPS_REPO_REF=v1.0.0
```

Source code tetap tidak harus diambil oleh builder; repository tersebut cukup berisi file instalasi yang memang diperlukan.

## 8. Pasang tool build dan ambil paket Debian

Jalankan:

```bash
sudo ./scripts/bootstrap-debian-build.sh
```

Skrip ini memasang tool seperti `live-build`, `debootstrap`, `xorriso`, dan GRUB, lalu mengunduh kernel Debian serta paket dasar ke:

```text
artifacts/debian-packages/bookworm/amd64/
```

## 9. Uji download artifact sebelum build

Jalankan pengambilan artifact secara terpisah:

```bash
./scripts/fetch-artifacts.sh config/artifacts.txt
```

Skrip akan:

1. Membaca setiap baris manifest.
2. Menolak URL selain HTTPS.
3. Mengunduh artifact.
4. Memverifikasi SHA-256.
5. Menulis manifest internal ke `config/includes.chroot/opt/felino-artifacts/manifest.txt`.

Jika checksum salah, proses berhenti dan ISO tidak dibuat.

## 10. Build ISO

Buat salinan konfigurasi:

```bash
cp config.env.example config.env
```

Sesuaikan `config.env`, lalu jalankan:

```bash
./build.sh
```

Alur otomatis `build.sh`:

```text
config.env
   ↓
clone repository aplikasi opsional
   ↓
ambil dan verifikasi URL artifact
   ↓
siapkan live-build
   ↓
instal kernel dan paket Debian
   ↓
instal binary/.deb aplikasi
   ↓
instal Chrome + Secure Shell
   ↓
bangun filesystem SquashFS
   ↓
buat ISO hybrid BIOS/UEFI
```

Output:

```text
build/nino-live-amd64.hybrid.iso
```

## 11. Uji ISO di mesin virtual

Dengan QEMU:

```bash
qemu-system-x86_64 \
  -enable-kvm \
  -m 2048 \
  -cdrom build/nino-live-amd64.hybrid.iso
```

Checklist pengujian:

- [ ] ISO berhasil boot.
- [ ] Sistem masuk ke TTY dan login sebagai `nino`.
- [ ] Perintah `ssh user@server` tersedia.
- [ ] Perintah `chrome-gui` membuka Chrome.
- [ ] Perintah `chrome-ssh user@server:22` membuka Secure Shell.
- [ ] Browser dapat mengakses internet.
- [ ] Binary Go tersedia pada path instalasinya.
- [ ] `.deb` terpasang tanpa dependency error.
- [ ] Tidak ada secret yang masuk ke image.

## 12. Workflow pemakaian sehari-hari

Jika hanya mengubah aplikasi Go:

```text
1. Ubah source di felino-app
2. Build binary
3. Buat GitHub Release baru
4. Hitung SHA-256
5. Update config/artifacts.txt
6. Jalankan ./build.sh
7. Uji ISO di QEMU
```

Jika mengubah sistem Felino:

```text
1. Ubah config/, scripts/, atau build.sh
2. Jalankan pemeriksaan sintaks
3. Jalankan ./build.sh
4. Uji ISO di QEMU
5. Commit dan push ke felino-kernel
```

## 13. Rilis ISO

Setelah pengujian berhasil:

```bash
sha256sum build/nino-live-amd64.hybrid.iso
```

Buat GitHub Release pada repository `felino-kernel` dan upload:

- `nino-live-amd64.hybrid.iso`
- file checksum, misalnya `SHA256SUMS`
- catatan versi dan perubahan

Contoh membuat file checksum:

```bash
sha256sum build/nino-live-amd64.hybrid.iso > build/SHA256SUMS
```

## 14. Pemulihan jika build gagal

Jika artifact gagal diunduh:

- Periksa URL release.
- Pastikan release bersifat publik atau kredensial tersedia.
- Hitung ulang SHA-256.
- Pastikan arsitektur artifact `amd64`.

Jika paket tidak ditemukan:

- Pastikan nama paket benar.
- Pastikan suite Debian sesuai.
- Periksa repository APT.

Jika Chrome tidak membuka:

- Pastikan ISO memiliki `xorg`, `openbox`, dan `xinit`.
- Jalankan `chrome-gui` dari TTY sebagai user `nino`.
- Periksa log `/tmp/nino-openbox.log`.

Jika Secure Shell tidak terpasang:

- Jalankan Chrome sekali dengan koneksi internet.
- Buka `chrome://policy` dan periksa kebijakan `ExtensionInstallForcelist`.
- Pastikan ID ekstensi adalah `iodihamcpbpeioajjeobimgagajmlibd`.
