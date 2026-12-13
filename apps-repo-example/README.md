# Repository aplikasi Nino

Letakkan file berikut di root repository GitHub aplikasi:

- `packages.txt`: daftar paket Debian, satu nama paket per baris; komentar diawali `#`.
- `install.sh`: opsional, executable, dijalankan sebagai root setelah paket diinstal.

Gunakan tag atau commit tetap sebagai `APPS_REPO_REF`, dan tinjau `install.sh` sebelum membangun ISO karena ia memiliki hak root di dalam image.
