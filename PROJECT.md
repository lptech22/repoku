# RepoKu

- Tujuan: kelola repo GitHub dari Termux
- Repo: lptech22/repoku (branch main, publik)
- Stack: Bash, git, gh, gum, nano, curl
- File: repoku.sh (versi v1.39)

## Keputusan
- Update diambil dari raw GitHub; naikkan VERSI tiap rilis
- Kembali memakai Esc, halaman awal memakai tombol HOME
- Menu pilihan buatan sendiri (bukan gum choose)

- Update hanya dari menu Termux, tidak ada di Web UI
- Web UI: server Python lokal (127.0.0.1) di dalam repoku.sh, pakai token gh

## Status
- teruji: loading, isi repo (folder, waktu, warna kursor)
- jalan: instalasi via curl, update dari GitHub, uninstall, upload banyak file (belum diuji di Termux)
- belum diuji di Termux: hapus file/folder dengan tombol hapus
- belum diuji di Termux: Web UI
