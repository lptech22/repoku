# RepoKu

- Tujuan: kelola repo GitHub dari Termux
- Repo: lptech22/repoku (branch main, publik)
- Stack: Bash, git, gh, gum, nano, curl
- File: repoku.sh (versi v3.4), web.html (tampilan Web UI, versinya harus sama)

## Keputusan
- Installer memasang semua paket, termasuk Python, satu per satu dengan spinner; akhir installer hanya "Ketik: repoku"
- Web UI: versi di bawah nama akun; username panjang dipotong, versi tetap utuh
- Setelah Tahap 2 (v1.52): ukuran dan waktu ubah di halaman upload dan pindah; preview lewat ketuk ikon di upload
- Notifikasi update saat repoku dibuka (bukan rkweb), changelog dari CHANGELOG.md, pilihan Update / Nanti
- Rilis: tambah entri teratas di CHANGELOG.md; upload repoku.sh dulu, baru CHANGELOG.md
- Installer menyalakan ketuk link di termux.properties, kecuali kuncinya sudah ada
- Folder terhubung: bawaan Internal/RepoKu/nama-repo, dicatat di ~/.config/repoku/terhubung, satu folder per repo, selalu mulai dari isi repo
- Commit: catatan kosong diisi tanggal dan waktu; Commit dan Pull selalu pakai konfirmasi
- git memakai login gh lewat variabel GIT_CONFIG_* di repoku.sh; tidak pernah meminta username
- Web UI memanggil repoku --aksi (lewat POST /aksi), jadi Clone, Commit, Pull memakai fungsi yang sama dengan menu
- Setiap perubahan menaikkan versi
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
- teruji: loading, isi repo (folder, waktu, warna kursor), instalasi via curl, update dari GitHub, uninstall
- teruji: upload banyak file, tombol hapus, v1.45, v1.47, v1.48, v1.49, v1.50
- teruji: v1.51 Tahap 1 (tampilan installer) dan versi di Web UI
- teruji: v1.51 Tahap 2 (notifikasi update)
- teruji: v1.52 Tahap 3 (ukuran dan waktu di upload dan pindah)
- teruji: v1.52 Tahap 4 (preview di upload)
- teruji: v1.53 (Enter buka lagi, ketuk link, warna)
- teruji: v1.54 Tahap 1 (clone dan hubungkan)
- teruji: v1.54 Tahap 2 (Commit dan Pull di menu Termux)
- v1.54 Tahap 3 (Clone, Commit, Pull di Web UI): berfungsi, ada revisi
- teruji: v1.54 revisi 1 (daftar bernomor +/−, warna toast)
- teruji: v1.54 revisi 2 (tombol ⋯ Clone/Commit/Pull di dalam repo)
- teruji: v1.54 revisi 3 (pilih folder sama seperti halaman upload, file redup)
- teruji: v2.0 (tombol centang, username berjalan, jalur digeser)
- teruji: v2.1 (Ctrl+B Web UI di background, berhenti jika sesi Termux ditutup)
- menyusul: undo/redo
- v2.2 (repo Arduino: engine/proyek.txt, library/, bin/, build.yml tersembunyi di Web UI): teruji
- v2.3 (Generate BIN di Web UI, tampilan baru): teruji, sudah diupload ke GitHub
- v2.4 (Generate BIN di menu Termux, cache paket board): teruji
- aturan: fitur/menu Termux dan Web UI harus sinkron/sama
- menyusul: audit kesamaan menu Termux dan Web UI, undo/redo, ESP32
- Lisensi: MIT, pemegang hak cipta LP Tech (file LICENSE, bagian Lisensi di README.md); tanpa naik versi
- v2.5 (web.html dipisah, dipasang ke $PREFIX/share/repoku): teruji, sudah di GitHub. Setiap rilis: upload web.html bersama repoku.sh, CHANGELOG.md terakhir
- v2.6 (teruji bersama v2.7): Termux isi di atas + menu bernomor di bawah, nomor biru urut ke bawah, merah untuk Hapus/Uninstall; menu repo 3 kolom jika lebar >= 46, selain itu 2; halaman awal selalu 2 kolom
- v2.7 (teruji di HP, termasuk v2.6): gaya mengacu go.sh; bingkai/kursor biru, gembok untuk repo privat, menu aksi dan konfirmasi mendatar; menu statis di dasar layar, tidak bergeser saat diusap, panah kanan buka dan kiri kembali
- v2.8 (menunggu uji): perbaikan pilihan kotak aksi/konfirmasi yang kosong; gambar tampilan di img/ (data contoh) dan bagian Tampilan di README
- v2.9 (menunggu uji, sekaligus v2.8): kotak kelola file/konfirmasi hapus menggantikan menu di layar repo
- v3.0 (menunggu uji di HP): Hosting GitHub Pages di Web UI dan menu Termux (v3.1: tombol h)
- v3.3 (menunggu uji): header Web UI, username hanya di halaman utama; di dalam repo nama repo + gembok jika privat
