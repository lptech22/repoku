# RepoKu

Kelola repo GitHub langsung dari Termux, lewat menu. by LP Tech

## Instalasi

Salin satu baris ini ke Termux:

```bash
curl -fsSL https://raw.githubusercontent.com/lptech22/repoku/main/repoku.sh -o r.sh && bash r.sh && rm r.sh
```

Setelah selesai, ketik:

```bash
repoku
```

Untuk langsung membuka satu repo:

```bash
repoku nama-repo
```

Untuk langsung membuka Web UI:

```bash
rkweb
```

Agar bisa upload dari memori HP (menu Termux dan Web UI) dan clone ke folder Download, jalankan sekali:

```bash
termux-setup-storage
```

## Fitur

- Login GitHub dengan kode perangkat
- Daftar (privat dulu, lalu publik), buat, clone, dan hapus repo
- Clone ke `Internal/RepoKu` atau folder pilihan, bisa dihubungkan ke repo
- Folder terhubung: **Commit** (HP ke GitHub) dan **Pull** (GitHub ke HP), selalu dengan konfirmasi
- Di Web UI: tombol ⋯ pada repo (di daftar atau di dalam repo) untuk Clone, Commit, dan Pull
- Ubah repo publik ke privat dan sebaliknya
- Jelajahi folder, lengkap dengan waktu perubahan terakhir
- Edit file, buat folder
- Hapus file atau folder langsung dengan tombol hapus, selalu dengan konfirmasi
- Upload satu file, beberapa file dan folder sekaligus, atau semua isi folder
- Web UI bergaya Files iOS 26 (menu **Web UI**, butuh Python): jelajahi, preview file dengan tombol salin, editor layar penuh dengan nomor baris mode desktop yang bisa zoom, warna sintaks, baris tombol simbol, pratinjau dan penampil gambar, satu tombol upload dengan pemilih file Internal (banyak file dan folder sekaligus, ketuk ikon untuk preview), unduh, hapus, ganti nama repo, ubah publik/privat, buat repo, waktu perubahan, jalur folder, file baru, ganti nama, pindah, tekan lama untuk pilih beberapa, unduh folder sebagai ZIP, riwayat dan pulihkan versi, unduh ZIP, preview Markdown, urutkan daftar (A–Z, Z–A, terbaru, terlama), mode terang/gelap, info akun di header, ikon berbeda tiap format file, thumbnail gambar dan video
- Update langsung dari menu Termux

Saat Web UI aktif, tekan **Enter** atau ketuk link untuk membukanya lagi. **Ctrl+B** memindahkan server ke background; pilih menu **Web UI** lagi untuk **Buka** atau **Hentikan**. **Ctrl+C** menghentikan server. Server background berhenti sendiri saat sesi Termux yang menjalankannya ditutup.

## Tombol

| Tombol | Fungsi |
|---|---|
| ↑ ↓ | Pilih |
| Enter | Buka |
| ⌫ / Del | Hapus file atau folder yang disorot (di isi repo) |
| Esc | Kembali / batal |
| HOME | Ke halaman awal |
| Ctrl+O, Enter, Ctrl+X | Simpan dan keluar dari editor |

## Update

Saat RepoKu dibuka dan ada versi baru, muncul daftar perubahan dengan pilihan **Update** atau **Nanti**. Bisa juga lewat menu **Update**. Jika gagal, ulangi perintah instalasi.

## Uninstall

Installer menambahkan `terminal-onclick-url-open=true` ke `~/.termux/termux.properties` agar link bisa diketuk. Baris ini tidak dihapus saat uninstall.

Pilih menu **Uninstall**. Repo hasil clone, login GitHub, dan paket tidak dihapus. Untuk logout, pilih **Logout** dulu.
