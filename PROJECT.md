# RepoKu

- Tujuan: kelola repo GitHub dari Termux
- Repo: lptech22/repoku (branch main, publik)
- Stack: Bash, git, gh, gum, nano, curl
- File: repoku.sh (versi v1.50)

## Keputusan
- Update diambil dari raw GitHub; naikkan VERSI tiap rilis
- Kembali memakai Esc, halaman awal memakai tombol HOME
- Menu pilihan buatan sendiri (bukan gum choose)

- Update hanya dari menu Termux, tidak ada di Web UI
- Web UI: server Python lokal (127.0.0.1) di dalam repoku.sh, pakai token gh
- Mode pilih: satu baris ikon X (batal), Pilih semua, ☰; isi ☰: Unduh ZIP, Pindah, Hapus
- Latar baris mode pilih sama dengan kolom pencarian (blur)
- Halaman pindah: bar bawah sama seperti mode pilih (ikon X, Folder baru, ikon pindah)
- Urutan: tombol teks sejajar jalur, dropdown A–Z, Z–A, Terbaru, Terlama; pilihan terakhir disimpan di cookie, awal A–Z; folder di atas; ada juga di halaman upload dan pindah
- Semua dropdown: ketuk di luar hanya menutup, tidak memicu apa pun di bawahnya

## Upload di Web UI (v1.46)
- Satu tombol Upload membuka pemilih file sendiri, hanya memori Internal
- Centang di kanan, muncul setelah tekan lama; bar: Batal, Pilih semua, Upload (n)
- Mode centang: ketuk file = centang/lepas; folder dicentang hanya lewat bulatan, ketuk folder = masuk
- Mode biasa: ketuk file = upload file itu (dengan konfirmasi)
- Centang tersimpan saat pindah folder; semua masuk ke folder repo yang dibuka; nama kembar ditolak
- File bernama sama ditimpa setelah konfirmasi; .git dilewati, .env diberi peringatan
- Batas 500 file, 25 MB per file; tombol kembali HP naik satu folder
- Aturan folder ini hanya untuk pemilih file, mode pilih di repo tetap

## Status
- teruji: loading, isi repo (folder, waktu, warna kursor)
- jalan: instalasi via curl, update dari GitHub, uninstall, upload banyak file (belum diuji di Termux)
- belum diuji di Termux: hapus file/folder dengan tombol hapus
- v1.45 (menu ☰, ketuk luar menutup dropdown, halaman pindah): lolos uji
- v1.47 (pemilih file sendiri, tombol konfirmasi diperkecil): menunggu uji di Termux
- v1.48 (urutan daftar): menunggu uji di Termux
- v1.49 (urutan di halaman upload dan pindah): menunggu uji di Termux
- v1.50 (thumbnail gambar dan video di isi repo, upload, pindah): menunggu uji di Termux
