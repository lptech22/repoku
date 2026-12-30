# RepoKu

Kelola repo GitHub langsung dari Termux, lewat menu. by LP Tech

## Tampilan

Gambar memakai data contoh.

**Termux**

| Daftar repo | Isi repo | Aksi file |
|---|---|---|
| ![Daftar repo](img/termux-utama.png) | ![Isi repo](img/termux-repo.png) | ![Aksi file](img/termux-aksi.png) |

**Web UI**

| Daftar repo | Isi repo | Mode gelap |
|---|---|---|
| ![Daftar repo](img/web-daftar.png) | ![Isi repo](img/web-repo.png) | ![Mode gelap](img/web-gelap.png) |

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
- Repo Arduino (ESP8266): struktur proyek otomatis, atau jadikan repo lama proyek Arduino
- Ubah repo publik ke privat dan sebaliknya
- Jelajahi folder, lengkap dengan waktu perubahan terakhir
- Edit file, buat folder
- Hapus file atau folder langsung dengan tombol hapus, selalu dengan konfirmasi
- Upload satu file, beberapa file dan folder sekaligus, atau semua isi folder
- Web UI bergaya Files iOS 26 (menu **Web UI**, butuh Python): jelajahi, preview file dengan tombol salin, editor layar penuh dengan nomor baris mode desktop yang bisa zoom, warna sintaks, baris tombol simbol, pratinjau dan penampil gambar, satu tombol upload dengan pemilih file Internal (banyak file dan folder sekaligus, ketuk ikon untuk preview), unduh, hapus, ganti nama repo, ubah publik/privat, buat repo, waktu perubahan, jalur folder, file baru, ganti nama, pindah, tekan lama untuk pilih beberapa, unduh folder sebagai ZIP, riwayat dan pulihkan versi, unduh ZIP, preview Markdown, urutkan daftar (A–Z, Z–A, terbaru, terlama), mode terang/gelap, info akun di header, ikon berbeda tiap format file, thumbnail gambar dan video
- Hosting web statis lewat GitHub Pages (Web UI: tombol ⋯, Termux: ketik **h** di dalam repo). Butuh `index.html`; repo privat butuh GitHub Pro
- Update langsung dari menu Termux

Saat Web UI aktif, tekan **Enter** atau ketuk link untuk membukanya lagi. **Ctrl+B** memindahkan server ke background; pilih menu **Web UI** lagi untuk **Buka** atau **Hentikan**. **Ctrl+C** menghentikan server. Server background berhenti sendiri saat sesi Termux yang menjalankannya ditutup.

## Repo Arduino (ESP8266)

Fitur ini menyiapkan susunan proyek Arduino di GitHub. **Generate BIN**: di Web UI tombol **⋯** pada repo, di Termux buka repo lalu ketik **4** (Generate) (tombol **x** untuk membatalkan), isi versi (kosong = naik otomatis). Bin disimpan di `bin/`; ketuk tombol unduh untuk menyimpannya ke folder Download, lalu flash di alamat `0x0`. Proses hanya bisa dihentikan lewat tombol **✕** lalu **Batalkan**; jangan tutup tab browser. Proyek yang dibuat dengan v2.2: jalankan **Jadikan proyek Arduino** sekali lagi untuk memperbarui resep kompilasi.

**Repo baru:** pilih **Buat repo** (nomor 1), isi nama, pilih **Arduino**, lalu pilih board (NodeMCU, Wemos D1 mini, atau ESP8266 generik).

**Repo lama:** buka menu repo (di Web UI tombol **⋯**), pilih **Jadikan proyek Arduino** (di Termux: **Arduino**, nomor 5). File yang sudah ada tidak ditimpa. Bagian yang hilang dibuat lagi.

```
nama-repo/
├── nama-repo.ino          program utama
├── engine/proyek.txt      board dan daftar library
├── library/               library buatan sendiri atau dari ZIP
├── bin/                   tempat hasil bin
├── README.md
└── .github/workflows/build.yml   resep kompilasi (tersembunyi di Web UI)
```

Isi `engine/proyek.txt`, satu library per baris (angka setelah `@` mengunci versi):

```
board=esp8266:esp8266:nodemcuv2
library=PubSubClient@2.8
library=ArduinoJson@7.0.4
```

Kode board: `nodemcuv2`, `d1_mini`, atau `generic`. Library bawaan ESP (misalnya `ESP8266WiFi`) tidak perlu ditulis.

**Izin GitHub:** fitur ini butuh izin `workflow`. Login baru sudah menyertakannya. Jika login lama, izin diminta sekali. Dari Web UI, jalankan dulu **Jadikan proyek Arduino** lewat menu Termux.

**Verifikasi:** jika muncul **Confirm access**, disarankan pilih **Send a code via email**. Cara lain juga bisa.

**Keamanan:** password WiFi atau token di dalam kode ikut tertanam di bin. Jangan simpan di repo publik.

## Tombol

| Tombol | Fungsi |
|---|---|
| 0–9 | Jalankan menu bernomor |
| ↑ ↓ | Pilih di daftar |
| ← → | Kembali / buka; di kotak aksi untuk memilih |
| Enter | Buka |
| ⌫ / Del | Hapus file atau folder yang disorot (di isi repo) |
| Esc | Kembali / batal |
| HOME | Ke halaman awal |
| Ctrl+O, Enter, Ctrl+X | Simpan dan keluar dari editor |

## Update

Saat RepoKu dibuka dan ada versi baru, muncul daftar perubahan dengan pilihan **Update** atau **Nanti**. Bisa juga lewat menu **Update**. Jika gagal, ulangi perintah instalasi.

## Uninstall

Installer menambahkan `terminal-onclick-url-open=true` ke `~/.termux/termux.properties` agar link bisa diketuk. Baris ini tidak dihapus saat uninstall.

Pilih menu **Uninstall** (ketik nomornya). Repo hasil clone, login GitHub, dan paket tidak dihapus. Untuk logout, pilih **Logout** dulu.

## File

`repoku.sh` (program) dan `web.html` (tampilan Web UI). Installer mengambil `web.html` otomatis.

## Lisensi

[MIT](LICENSE) © 2026 LP Tech
