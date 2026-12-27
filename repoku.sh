#!/data/data/com.termux/files/usr/bin/bash
# RepoKu v1.31 by LP Tech
VERSI="v1.31"
URL="https://github.com/login/device"
SUMBER_UPDATE="https://raw.githubusercontent.com/lptech22/repoku/main/repoku.sh"

pasang() {
  [ -n "$PREFIX" ] || { echo "Jalankan di Termux."; exit 1; }
  echo "Memasang RepoKu $VERSI..."
  local p kurang=()
  for p in git gh gum nano curl; do command -v "$p" >/dev/null || kurang+=("$p"); done
  if [ ${#kurang[@]} -gt 0 ]; then
    pkg install -y "${kurang[@]}" || { echo "Gagal. Jalankan: pkg update"; exit 1; }
  fi
  cp "$0" "$PREFIX/bin/repoku" && chmod +x "$PREFIX/bin/repoku" || exit 1
  printf '#!%s\nexec "%s" --web\n' "$PREFIX/bin/bash" "$PREFIX/bin/repoku" >"$PREFIX/bin/rkweb" && chmod +x "$PREFIX/bin/rkweb" || exit 1
  echo "Selesai. Ketik: repoku (menu) atau rkweb (Web UI)"
}

sudah_login() { gh auth token -h github.com >/dev/null 2>&1; }
ambil_nama()  { NAMA=""; if sudah_login; then NAMA=$(muat "Memeriksa akun..." gh api user -q .login 2>/dev/null) || NAMA=""; fi; }

# ---- animasi loading ----
PUTARAN=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
bingkai() { printf '\r%s %s' "${PUTARAN[$1 % 10]}" "$2" >/dev/tty; }  # nomor, teks
putar() {  # teks, pid
  local i=0
  while kill -0 "$2" 2>/dev/null; do bingkai $((i++)) "$1"; sleep 0.1; done
  printf '\r\e[K' >/dev/tty
  wait "$2"
}
muat() {  # teks, perintah...
  local teks=$1; shift
  "$@" &
  putar "$teks" $!
}
ok()    { gum style --foreground 114 "✓ $*"; }
gagal() { gum style --foreground 203 "✗ $*"; }
info()  { gum style --foreground 220 "! $*"; }
export GUM_INPUT_CURSOR_FOREGROUND=212 GUM_CONFIRM_SELECTED_BACKGROUND=212
kotak() { gum style --border rounded --border-foreground 212 --padding "0 2" "$@"; }
pulang() { clear; exec "$0"; }  # ke halaman awal
cek_home() {  # dipanggil setelah Esc; sisa urutan tombol di SISA
  local ekor=""
  SISA=""; read -rsn2 -t 0.05 SISA </dev/tty
  [[ $SISA == "[1" || $SISA == "[3" || $SISA == "[7" ]] && { read -rsn1 -t 0.05 ekor </dev/tty; SISA+=$ekor; }
  case "$SISA" in "[H"|OH|"[1~"|"[7~") pulang ;; esac
}
jeda() {
  local k
  echo; printf 'Enter untuk kembali'
  while IFS= read -rsn1 k </dev/tty; do
    [ -z "$k" ] && break
    [[ $k == $'\e' ]] && cek_home
  done
  echo
}

tengah() {  # teks, lebar, warna
  local pad=$(( ($2 - ${#1}) / 2 ))
  [ $pad -gt 0 ] || pad=0
  printf '%*s\e[%sm%s\e[0m\n' "$pad" "" "$3" "$1"
}

kepala() {
  clear
  local akun="○ Belum login" warna="1;38;5;220" lebar garis
  sudah_login && akun="● ${NAMA:-Login (offline)}" warna="1;38;5;51"
  lebar=$(stty size 2>/dev/null </dev/tty | cut -d' ' -f2)
  [[ $lebar =~ ^[1-9][0-9]*$ ]] || lebar=40
  printf -v garis '%*s' "$lebar" ""
  garis=${garis// /━}
  printf '\e[38;5;212m%s\e[0m\n' "$garis"
  tengah "RepoKu $VERSI" "$lebar" "1"
  tengah "by LP Tech" "$lebar" "38;5;245"
  tengah "$akun" "$lebar" "$warna"
  printf '\e[38;5;212m%s\e[0m\n' "$garis"
}

alur_kode() {  # argumen: perintah gh auth
  local log pid kode="" i batal=0 hasil
  log=$(mktemp) || return
  kepala
  # pasang gh sebagai penyimpan login git, supaya tidak ditanya lagi
  gh auth setup-git -h github.com -f >/dev/null 2>&1
  GH_BROWSER=true gh "$@" </dev/null >"$log" 2>&1 &
  pid=$!
  trap 'batal=1; kill $pid 2>/dev/null' INT
  for i in {1..300}; do
    kode=$(grep -oE '\b[A-Z0-9]{4}-[A-Z0-9]{4}\b' "$log" | head -n1)
    [ -n "$kode" ] && break
    kill -0 $pid 2>/dev/null || break
    bingkai "$i" "Mengambil kode..."
    sleep 0.1
  done
  printf '\r\e[K' >/dev/tty
  if [ -n "$kode" ] && [ $batal = 0 ]; then
    kepala
    kotak "Kode:  $kode"
    echo
    echo "1. Salin kode (tekan lama)"
    echo "2. Enter, browser terbuka"
    echo "3. Tempel kode, pilih Authorize"
    echo
    read -rp "Tekan Enter untuk melanjutkan " _
    if [ $batal = 0 ]; then
      termux-open-url "$URL" 2>/dev/null || echo "Buka: $URL"
    fi
  else
    kill $pid 2>/dev/null
  fi
  putar "Menunggu... (Ctrl+C batal)" $pid; hasil=$?
  trap - INT
  echo
  if [ $hasil != 0 ]; then
    if [ $batal = 1 ]; then gagal "Dibatalkan"; else gagal "Gagal"; tail -n 2 "$log"; fi
  fi
  rm -f "$log"
  [ $hasil = 0 ]
}

masuk() {
  if alur_kode auth login -h github.com -p https -w && sudah_login; then
    ambil_nama; ok "Login berhasil"
  fi
  jeda
}

daftar_repo() {
  local data pilih
  while true; do
    kepala
    data=$(muat "Memuat daftar repo..." gh repo list --limit 200 --json name,visibility -q 'sort_by(.visibility != "PRIVATE") | .[] | "\(.name)  [\(.visibility | ascii_downcase)]"') || { gagal "Gagal memuat (cek internet)"; jeda; return; }
    kepala
    [ -n "$data" ] || { echo "Belum ada repo."; jeda; return; }
    local daftar privat; mapfile -t daftar <<<"$data"
    privat=$(grep -c '\[private\]$' <<<"$data")
    menu "Repo: ${#daftar[@]} ($privat privat, $((${#daftar[@]} - privat)) publik)" "${daftar[@]}" "← Kembali" || return
    pilih=$PILIH
    [ "$pilih" = "← Kembali" ] && return
    menu_repo "${pilih%% *}"
  done
}

# ---- file di repo ----
siap_repo() {  # salinan kerja terbaru di folder sementara
  butuh_nama || return 1
  DIR="$HOME/.cache/repoku/$1"
  rm -rf "$DIR"; mkdir -p "${DIR%/*}"
  muat "Memuat repo..." gh repo clone "$NAMA/$1" "$DIR" -- -q --filter=blob:none >/dev/null 2>&1 || { gagal "Gagal memuat repo"; jeda; return 1; }
  local id; id=$(muat "Menyiapkan..." gh api user -q .id 2>/dev/null)
  git -C "$DIR" config user.name "$NAMA"
  git -C "$DIR" config user.email "${id:+$id+}$NAMA@users.noreply.github.com"
}

kirim() {  # pesan commit
  muat "Menyiapkan file..." git -C "$DIR" add -A
  if git -C "$DIR" diff --cached --quiet; then
    info "Tidak ada perubahan"
  elif git -C "$DIR" commit -qm "$1" && muat "Mengirim ke GitHub..." git -C "$DIR" push -q origin HEAD; then
    ok "Terkirim ke GitHub"
  else
    gagal "Gagal mengirim"
  fi
  jeda
}

pilih_sumber() {  # hasil di array SUMBER
  local di="$HOME" p n teks lebar isi layar i ITEM LABEL TAMPIL POS AWAL BUKA
  local mode="" terakhir="" jumlah kuning=$'\e[1;38;5;220m' polos=$'\e[0m'
  local -A tandai=()
  [ -d "$HOME/storage/shared" ] && di="$HOME/storage/shared"
  layar=$(kepala)  # disimpan agar layar tidak lambat saat menandai file
  while true; do
    printf '%s\n' "$layar"
    lebar=$(stty size 2>/dev/null </dev/tty | cut -d' ' -f2)
    [[ $lebar =~ ^[1-9][0-9]*$ ]] || lebar=40
    ITEM=("✕ Batal" "[Upload semua isi folder ini]" "[Pilih beberapa file]")
    LABEL=("${ITEM[@]}"); TAMPIL=("${ITEM[@]}")
    if [ -n "$mode" ]; then
      jumlah=0
      for n in "${tandai[@]}"; do [ -n "$n" ] && ((jumlah++)); done
      LABEL[2]="${ITEM[2]}  (→ buka)"
      TAMPIL[2]=$kuning${LABEL[2]}$polos
      ITEM+=("[Upload]"); LABEL+=("[Upload $jumlah item]"); TAMPIL+=("[Upload $jumlah item]")
    fi
    ITEM+=("../"); LABEL+=("../"); TAMPIL+=("../")
    isi=$(ls -1p "$di" 2>/dev/null | sort -f)
    while IFS= read -r n; do  # folder dulu, lalu file
      [ -n "$n" ] || continue
      teks=$n
      [ -n "${tandai[$n]}" ] && teks="✓ $n"
      ((${#teks} > lebar - 3)) && teks="${teks:0:lebar/2}…${teks: -(lebar - lebar/2 - 4)}"
      ITEM+=("$n"); LABEL+=("$teks")
      if [ -n "${tandai[$n]}" ]; then teks=$kuning$teks$polos
      elif [[ $n == */ ]]; then teks=$'\e[1;38;5;39m'$teks$polos; fi
      TAMPIL+=("$teks")
    done < <(grep '/$' <<<"$isi"; grep -v '/$' <<<"$isi")
    AWAL=0  # kursor tetap di pilihan sebelumnya
    for i in "${!ITEM[@]}"; do [ "${ITEM[i]}" = "$terakhir" ] && AWAL=$i; done
    BUKA=""
    pilih_isi "$di" || return 1
    p=${ITEM[POS]}; terakhir=$p
    if [ -n "$BUKA" ]; then  # panah kanan hanya untuk membuka folder
      [[ $p == */ ]] && { di="$di/${p%/}"; tandai=(); }
      continue
    fi
    case "$p" in
      "✕ Batal") return 1 ;;
      "[Upload semua isi folder ini]")
        mapfile -t SUMBER < <(find "$di/" -mindepth 1 -maxdepth 1 ! -name .git | sed 's|//|/|' | sort)
        [ ${#SUMBER[@]} -gt 0 ] && return 0
        info "Folder ini kosong"; sleep 1 ;;
      "[Pilih beberapa file]")
        if [ -n "$mode" ]; then mode=""; tandai=(); else mode=1; fi ;;
      "[Upload]")
        SUMBER=()
        for n in "${ITEM[@]}"; do [ -n "${tandai[$n]}" ] && SUMBER+=("$di/${n%/}"); done
        [ ${#SUMBER[@]} -gt 0 ] && return 0
        info "Belum ada yang ditandai"; sleep 1 ;;
      "../") di=$(dirname "$di"); tandai=() ;;
      *)
        if [ -z "$mode" ]; then
          [[ $p == */ ]] && { di="$di/${p%/}"; continue; }
          SUMBER=("$di/$p"); return 0
        fi
        if [ -n "${tandai[$p]}" ]; then tandai[$p]=""; else tandai[$p]=1; fi ;;
    esac
  done
}

daftar_timpa() {  # sumber, folder tujuan
  local induk f r
  induk=$(dirname "$1")
  find "$1" -name .git -prune -o -type f -print | while IFS= read -r f; do
    r=${f#"$induk"/}
    [ -e "$2/$r" ] && echo "  $r"
  done
}

semua_timpa() {  # folder tujuan
  local s
  for s in "${SUMBER[@]}"; do daftar_timpa "$s" "$1"; done
}

upload() {
  local tujuan nama
  pilih_sumber || return
  siap_repo "$1" || return
  local daftar; mapfile -t daftar < <(cd "$DIR" && find . -mindepth 1 -name .git -prune -o -type d -print | sed 's|^\./||' | sort)
  menu "Simpan ke folder" "/ (utama)" "${daftar[@]}" || return
  tujuan=$PILIH
  [ "$tujuan" = "/ (utama)" ] && tujuan="."
  if [ -n "$(muat "Memeriksa ukuran..." find "${SUMBER[@]}" -type f -size +100M 2>/dev/null | head -n1)" ]; then
    gagal "Ada file lebih dari 100 MB"; jeda; return
  fi
  local tanya="Upload" lama sembunyi
  sembunyi=$(printf '%s\n' "${SUMBER[@]##*/}" | grep '^\.')
  [ -z "$sembunyi" ] || info "File tersembunyi ikut: ${sembunyi//$'\n'/, }"
  lama=$(muat "Memeriksa file..." semua_timpa "$DIR/$tujuan")
  if [ -n "$lama" ]; then
    info "$(echo "$lama" | wc -l) file akan tertimpa:"
    echo "$lama" | head -n 8
    tanya="Timpa dan upload"
  fi
  if ((${#SUMBER[@]} > 1)); then nama="${#SUMBER[@]} item"; else nama=$(basename "${SUMBER[0]}"); fi
  gum confirm "$tanya $nama?" --affirmative "Ya" --negative "Tidak" || return
  muat "Menyalin file..." cp -r "${SUMBER[@]}" "$DIR/$tujuan/" || { gagal "Gagal menyalin"; jeda; return; }
  # buang .git bawaan folder yang diupload
  find "$DIR" -mindepth 2 -name .git -prune -exec rm -rf {} +
  kirim "Upload $nama"
}

buat_folder() {
  local f
  kepala
  f=$(gum input --header "Nama folder (kosong = batal)" --placeholder "assets/img") || return
  [ -n "$f" ] || return
  case "/$f/" in
    //*|*/../*|*/./*|*/.git/*) gagal "Nama tidak valid"; jeda; return ;;
  esac
  siap_repo "$1" || return
  if [ -e "$DIR/$f" ]; then gagal "Sudah ada"; jeda; return; fi
  mkdir -p "$DIR/$f" && touch "$DIR/$f/.gitkeep" && kirim "Buat folder $f"
}

naik() { di=${di%/}; [[ $di == */* ]] && di="${di%/*}/" || di=""; }  # folder induk

waktu_ubah() {  # folder; hasil: waktu<TAB>nama
  git -C "$DIR" -c core.quotePath=false log --format=@%ct --name-only --no-renames -- "${1:-.}" 2>/dev/null |
    awk -v d="$1" '/^@/ { t = substr($0, 2); next }
      NF { n = substr($0, length(d) + 1); i = index(n, "/"); if (i) n = substr(n, 1, i)
           if (t + 0 > m[n] + 0) m[n] = t }
      END { for (n in m) print m[n] "\t" n }'
}

lalu() {  # selisih detik
  if   (($1 < 60));       then echo "baru saja"
  elif (($1 < 3600));     then echo "$(($1 / 60)) mnt lalu"
  elif (($1 < 86400));    then echo "$(($1 / 3600)) jam lalu"
  elif (($1 < 2592000));  then echo "$(($1 / 86400)) hari lalu"
  elif (($1 < 31536000)); then echo "$(($1 / 2592000)) bln lalu"
  else echo "$(($1 / 31536000)) thn lalu"; fi
}

susun_isi() {  # folder; hasil di array NAMA_ISI, LABEL, TAMPIL
  local isi n t w teks baris lebar maks kiri sekarang
  local -A ubah=()
  while IFS=$'\t' read -r t n; do ubah["$n"]=$t; done < <(waktu_ubah "$1")
  lebar=$(stty size 2>/dev/null </dev/tty | cut -d' ' -f2)
  [[ $lebar =~ ^[1-9][0-9]*$ ]] || lebar=40
  ((lebar -= 3))  # ruang kursor gum
  printf -v sekarang '%(%s)T' -1
  isi=$(ls -1Ap "$DIR/$1" | grep -vx '\.git/' | sort -f)
  NAMA_ISI=("← Kembali"); LABEL=("${NAMA_ISI[@]}"); TAMPIL=("${NAMA_ISI[@]}")
  while IFS= read -r n; do
    [ -n "$n" ] || continue
    w=""; t=${ubah["$n"]}
    [ -n "$t" ] && w=$(lalu $((sekarang - t)))
    teks=$n; maks=$((lebar - ${#w} - 1))
    if ((${#teks} > maks && maks > 8)); then  # nama panjang: potong di tengah
      kiri=$((maks / 2)); teks="${n:0:kiri}…${n: -(maks - kiri - 1)}"
    fi
    printf -v baris '%*s' $((lebar - ${#teks} - ${#w} > 1 ? lebar - ${#teks} - ${#w} : 1)) ""
    NAMA_ISI+=("$n"); LABEL+=("$teks$baris$w")
    if [[ $n == */ ]]; then teks=$'\e[1;38;5;39m'$teks$'\e[0m'; fi
    TAMPIL+=("$teks$baris"$'\e[38;5;245m'"$w"$'\e[0m')
  done < <(grep '/$' <<<"$isi"; grep -v '/$' <<<"$isi")
}

# menu sendiri: baris di bawah kursor memakai warna kursor
pilih_isi() {  # judul; pakai LABEL dan TAMPIL; hasil: nomor di POS
  local n=${#LABEL[@]} tinggi=14 atas=0 i tombol SISA baris
  baris=$(stty size 2>/dev/null </dev/tty | cut -d' ' -f1)
  [[ $baris =~ ^[0-9]+$ ]] && ((baris - 8 < tinggi)) && tinggi=$((baris > 11 ? baris - 8 : 3))
  ((n < tinggi)) && tinggi=$n
  POS=${AWAL:-0}
  ((POS >= n)) && POS=$((n - 1))
  [ -z "$1" ] || printf '\e[1;38;5;46m%s\e[0m\n' "$1"
  while true; do
    ((POS < atas)) && atas=$POS
    ((POS >= atas + tinggi)) && atas=$((POS - tinggi + 1))
    printf '\e[?7l'  # baris panjang dipotong, tidak turun baris
    for ((i = atas; i < atas + tinggi; i++)); do
      if ((i == POS)); then printf '\e[38;5;212m> %s\e[0m\e[K\n' "${LABEL[i]}"
      else printf '  %s\e[K\n' "${TAMPIL[i]}"; fi
    done
    printf '\e[?7h'
    IFS= read -rsn1 tombol </dev/tty || return 1
    if [[ $tombol == $'\e' ]]; then
      cek_home
      case "$SISA" in
        "") return 1 ;;                                   # Esc
        "[A"|OA) tombol=k ;;
        "[B"|OB) tombol=j ;;
        "[C"|OC) tombol=l ;;
        "[3~") tombol=$'\x7f' ;;                        # Delete
      esac
    fi
    case "$tombol" in
      "") return 0 ;;                                     # Enter
      k) POS=$(((POS - 1 + n) % n)) ;;
      j) POS=$(((POS + 1) % n)) ;;
      l) [ -n "$mode" ] && { BUKA=1; return 0; } ;;       # panah kanan
      $'\x7f'|$'\b') [ -n "$bisa_hapus" ] && { HAPUS=1; return 0; } ;;  # tombol hapus
    esac
    printf '\e[%dA' "$tinggi"
  done
}

menu() {  # judul, pilihan...; hasil di PILIH
  local judul=$1; shift
  local LABEL=("$@") TAMPIL=("$@") POS AWAL=0
  PILIH=""
  pilih_isi "$judul" || return 1
  PILIH=${LABEL[POS]}
}

hapus_item() {  # path di repo (folder diakhiri /); gagal jika dibatalkan
  local p=${1%/} tanya="Hapus file $1?" jumlah
  if [[ $1 == */ ]]; then
    jumlah=$(find "$DIR/$p" -type f | wc -l)
    tanya="Hapus folder $1 beserta isinya ($((jumlah)) file)?"
  fi
  gum confirm "$tanya" --default=false --affirmative "Ya" --negative "Tidak" || return 1
  rm -rf -- "$DIR/$p" && kirim "Hapus $1"
}

lihat_file() {
  local f aksi pesan di="" POS AWAL=0 HAPUS
  local NAMA_ISI LABEL TAMPIL
  siap_repo "$1" || return
  while true; do
    # folder bisa hilang setelah file terakhirnya dihapus
    while [ ! -d "$DIR/$di" ]; do naik; done
    kepala
    susun_isi "$di"
    HAPUS=""
    if bisa_hapus=1 pilih_isi "$1/$di"; then f=${NAMA_ISI[POS]}; else f="← Kembali"; fi
    if [ -n "$HAPUS" ]; then  # tombol hapus pada pilihan di bawah kursor
      AWAL=$POS
      [ "$f" = "← Kembali" ] && continue
      echo
      hapus_item "$di$f" && { siap_repo "$1" || return; }
      continue
    fi
    AWAL=0
    case "$f" in
      "← Kembali") [ -n "$di" ] || return; naik; continue ;;
      */) di="$di$f"; continue ;;
    esac
    f="$di$f"
    kepala; kotak "$f"
    menu "" "Edit" "Hapus" "← Kembali" || continue
    aksi=$PILIH
    case "$aksi" in
      Edit)
        if [ -s "$DIR/$f" ] && ! grep -Iq . "$DIR/$f"; then gagal "Bukan file teks"; jeda; continue; fi
        nano "$DIR/$f"
        git -C "$DIR" diff --quiet && continue
        pesan=$(gum input --header "Pesan commit" --value "Update $f") || pesan=""
        if [ -n "$pesan" ]; then kirim "$pesan"; fi
        siap_repo "$1" || return ;;
      Hapus)
        hapus_item "$f" || continue
        siap_repo "$1" || return ;;
    esac
  done
}

ubah_visibilitas() {  # repo, tujuan: public|private
  local galat
  kepala
  if [ "$2" = public ]; then info "Kode dan riwayat commit $1 bisa dilihat siapa saja."
  else info "Bintang dan GitHub Pages $1 bisa hilang, link publik berhenti."; fi
  gum confirm "Ubah $1 ke $2?" --default=false --affirmative "Ya" --negative "Tidak" || return 1
  if galat=$(muat "Mengubah visibilitas..." gh repo edit "$NAMA/$1" --visibility "$2" --accept-visibility-change-consequences 2>&1); then
    ok "Repo $1 sekarang $2"; jeda; return 0
  fi
  gagal "$galat"; jeda; return 1
}

menu_repo() {
  local pilih vis ubah
  vis=$(muat "Memeriksa repo..." gh repo view "$NAMA/$1" --json visibility -q .visibility 2>/dev/null)
  while true; do
    case "$vis" in
      PUBLIC)  ubah="Ubah ke private" ;;
      PRIVATE) ubah="Ubah ke public" ;;
      *) ubah="" ;;
    esac
    kepala; kotak "$1${vis:+  [${vis,,}]}"
    menu "" "Lihat / edit file" "Upload" "Buat folder" "Clone ke HP" ${ubah:+"$ubah"} "Hapus repo" "← Kembali" || return
    pilih=$PILIH
    case "$pilih" in
      "Lihat / edit file") lihat_file "$1" ;;
      "Upload")      upload "$1" ;;
      "Buat folder") buat_folder "$1" ;;
      "Clone ke HP") clone_repo "$1" ;;
      "Ubah ke public")  ubah_visibilitas "$1" public && vis=PUBLIC ;;
      "Ubah ke private") ubah_visibilitas "$1" private && vis=PRIVATE ;;
      "Hapus repo")  hapus_repo "$1" && return ;;
      *) return ;;
    esac
  done
}

buat_repo() {
  local nama jenis opsi
  kepala
  nama=$(gum input --header "Nama repo (kosong = batal)" --placeholder "proyek-baru") || return
  [ -n "$nama" ] || return
  if ! [[ $nama =~ ^[A-Za-z0-9._-]+$ ]]; then
    gagal "Pakai huruf, angka, titik, - atau _"; jeda; return
  fi
  menu "" "Privat" "Publik" "✕ Batal" || return
  jenis=$PILIH
  case "$jenis" in
    Privat) opsi=--private ;;
    Publik) opsi=--public ;;
    *) return ;;
  esac
  if muat "Membuat repo..." gh repo create "$nama" $opsi --add-readme >/dev/null; then ok "Repo $nama dibuat"; else gagal "Gagal membuat repo"; fi
  jeda
}

clone_repo() {
  local induk="$HOME/RepoKu" tujuan
  [ -d "$HOME/storage/downloads" ] && induk="$HOME/storage/downloads/RepoKu"
  tujuan="$induk/$1"
  if [ -e "$tujuan" ]; then
    gagal "Folder sudah ada: $tujuan"
  elif mkdir -p "$induk" && muat "Mengunduh repo..." gh repo clone "$NAMA/$1" "$tujuan" -- -q; then
    # folder di memori HP perlu ditandai aman untuk git
    git config --global --add safe.directory "$tujuan"
    ok "Tersimpan di $tujuan"
  else
    gagal "Clone gagal"
  fi
  jeda
}

hapus_repo() {
  local ketik galat
  kepala; gagal "Hapus permanen: $1"
  ketik=$(gum input --header "Ketik nama repo untuk konfirmasi" --placeholder "$1") || return 1
  [ "$ketik" = "$1" ] || { gagal "Nama tidak cocok, batal"; jeda; return 1; }
  if ! galat=$(muat "Menghapus repo..." gh repo delete "$NAMA/$1" --yes 2>&1); then
    if [[ $galat == *delete_repo* ]]; then
      echo "Perlu izin hapus repo (cukup sekali)."
      gum confirm "Beri izin?" --affirmative "Ya" --negative "Tidak" || return 1
      alur_kode auth refresh -h github.com -s delete_repo || { jeda; return 1; }
      galat=$(muat "Menghapus repo..." gh repo delete "$NAMA/$1" --yes 2>&1) || { gagal "$galat"; jeda; return 1; }
    else
      gagal "$galat"; jeda; return 1
    fi
  fi
  ok "Repo $1 dihapus"; jeda
}

keluar_akun() {
  gum confirm "Logout?" --affirmative "Ya" --negative "Tidak" || return
  if muat "Logout..." gh auth logout -h github.com >/dev/null 2>&1; then
    NAMA=""; ok "Berhasil logout"
  else
    gagal "Logout gagal"
  fi
  jeda
}

butuh_nama() {
  [ -n "$NAMA" ] || ambil_nama
  [ -n "$NAMA" ] || { gagal "Cek internet"; jeda; return 1; }
}

bantuan() {
  kepala
  cat <<TEKS
Pilih menu: tombol panah, lalu Enter
Kembali   : tombol Esc
Hapus     : di isi repo, sorot lalu tekan hapus
Awal      : tombol HOME

Login   : salin kode, tempel di browser
Repo    : Daftar repo, lalu pilih repo
Cepat   : ketik repoku nama-repo
Upload  : pilih file/folder dari HP
Web UI  : ketik rkweb, Ctrl+C berhenti
Edit    : Ctrl+O, Enter, Ctrl+X
Clone   : tersimpan di folder RepoKu
Update  : ambil versi baru dari GitHub

Versi $VERSI, by LP Tech
TEKS
  jeda
}

perbarui() {
  local file baru
  kepala
  file=$(mktemp) || return
  if ! muat "Memeriksa update..." curl -fsSL "$SUMBER_UPDATE" -o "$file"; then
    gagal "Gagal mengunduh (cek internet)"; rm -f "$file"; jeda; return
  fi
  baru=$(sed -n 's/^VERSI="\(v[0-9.]*\)".*/\1/p' "$file" | head -n1)
  if [ -z "$baru" ] || ! bash -n "$file" 2>/dev/null; then
    gagal "File update rusak"; rm -f "$file"; jeda; return
  fi
  if [ "$(printf '%s\n%s\n' "$VERSI" "$baru" | sort -V | tail -n1)" = "$VERSI" ]; then
    info "Sudah terbaru ($VERSI)"; rm -f "$file"; jeda; return
  fi
  gum confirm "Update $VERSI ke $baru?" --affirmative "Ya" --negative "Tidak" || { rm -f "$file"; return; }
  if bash "$file"; then
    rm -f "$file"; ok "Berhasil update ke $baru"; jeda
    exec "$PREFIX/bin/repoku"
  fi
  rm -f "$file"; gagal "Update gagal"; jeda
}

copot() {
  kepala
  info "Menghapus RepoKu dari Termux."
  echo "Repo hasil clone, login GitHub, dan paket tidak dihapus."
  gum confirm "Uninstall RepoKu?" --default=false --affirmative "Ya" --negative "Tidak" || return
  if rm -f "$PREFIX/bin/repoku" "$PREFIX/bin/rkweb" && rm -rf "$HOME/.cache/repoku"; then
    ok "RepoKu dihapus"; exit 0
  fi
  gagal "Gagal menghapus"; jeda
}

buka_langsung() {  # nama repo
  local repo
  kepala
  sudah_login || { gagal "Login dulu lewat menu Login GitHub"; jeda; return; }
  butuh_nama || return
  repo=$(muat "Membuka repo..." gh repo view "$NAMA/$1" --json name -q .name 2>/dev/null) ||
    { gagal "Repo $1 tidak ditemukan"; jeda; return; }
  menu_repo "$repo"
}

web_ui() {
  local token kunci lanjut=$REPOKU_KEY port=$REPOKU_PORT status
  unset REPOKU_KEY REPOKU_PORT
  kunci=${lanjut:-$(head -c 18 /dev/urandom | base64 | tr '+/' '-_')}
  mkdir -p "$HOME/.cache/repoku"
  kepala
  if ! command -v python3 >/dev/null; then
    gum confirm "Web UI butuh Python. Pasang sekarang?" --affirmative "Ya" --negative "Tidak" || return
    pkg install -y python || { gagal "Gagal memasang Python"; jeda; return; }
  fi
  token=$(gh auth token -h github.com 2>/dev/null) || { gagal "Login dulu"; jeda; return; }
  trap : INT  # Ctrl+C menghentikan server saja
  GH_TOKEN=$token WEB_KEY=$kunci WEB_PORT=${port:-8765} WEB_LANJUT=$lanjut WEB_VERSI=$VERSI WEB_SUMBER=$SUMBER_UPDATE \
    WEB_PORTFILE="$HOME/.cache/repoku/port" python3 - <<'REPOKU_PY'
import os, re, sys, json, secrets, subprocess, tempfile, threading, urllib.request, urllib.error
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

TOKEN = os.environ["GH_TOKEN"]
KEY = os.environ["WEB_KEY"]
VERSI = os.environ["WEB_VERSI"]
restart = False

def terbaru():
    with urllib.request.urlopen(os.environ["WEB_SUMBER"], timeout=60) as r:
        isi = r.read()
    m = re.search(rb'^VERSI="(v[0-9]+(?:\.[0-9]+)*)"', isi, re.M)
    if not m:
        raise ValueError("File update rusak")
    return m.group(1).decode(), isi

def angka(v):
    return [int(x) for x in v[1:].split(".")]

HTML = r'''<!doctype html><html lang="id"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><title>RepoKu</title>
<style>
:root{color-scheme:light;--bg:#f2f2f7;--card:#fff;--fg:#000;--sub:#8a8a8e;--line:#3c3c4330;--blue:#0088ff;--red:#ff383c;--glass:#ffffffa6;--edge:#fff}
html[data-theme=dark]{color-scheme:dark;--bg:#000;--card:#1c1c1e;--fg:#fff;--sub:#98989f;--line:#54545880;--blue:#0091ff;--red:#ff4245;--glass:#2c2c2e99;--edge:#ffffff26}
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.3 -apple-system,system-ui,Roboto,sans-serif}
main{max-width:720px;margin:auto;padding:calc(env(safe-area-inset-top) + 72px) 16px 120px}
button,input,textarea{font:inherit;color:inherit;border:0;background:none}
button{cursor:pointer}
h1{font-size:34px;margin:8px 0 14px;overflow-wrap:anywhere}
.glass{background:var(--glass);backdrop-filter:blur(20px) saturate(1.8);-webkit-backdrop-filter:blur(20px) saturate(1.8);box-shadow:inset 0 1px 1px var(--edge),0 8px 30px #0002;border-radius:99px}
header,footer{position:fixed;left:0;right:0;max-width:720px;margin:auto;padding:0 16px;display:flex;gap:10px;z-index:2}
header{top:calc(env(safe-area-inset-top) + 12px)}#update{margin-left:auto}#update[hidden]+#reload{margin-left:auto}#update.new{position:relative}#update.new::after{content:"";position:absolute;top:9px;right:9px;width:9px;height:9px;border-radius:50%;background:var(--red)}
footer{bottom:calc(env(safe-area-inset-bottom) + 14px)}
.ic{width:46px;height:46px;flex:none;display:grid;place-items:center;padding:0}
[hidden]{display:none!important}
.ic svg,.more svg{display:block;width:24px;height:24px;fill:none;stroke:currentColor;stroke-width:2.2;stroke-linecap:round;stroke-linejoin:round}
#q{flex:1;min-width:0;padding:0 18px;height:52px;outline:0}
footer .ic{width:52px;height:52px;color:var(--blue)}
#list{background:var(--card);border-radius:26px;overflow:hidden}
.row{display:flex;align-items:center;gap:12px;padding:0 8px 0 14px;user-select:none}
.row:focus{background:var(--line);outline:0}
.row svg{width:38px;height:34px;flex:none}
.tx{flex:1;min-width:0;padding:13px 0;border-bottom:.5px solid var(--line);overflow-wrap:anywhere}
.tx small{display:block;color:var(--sub);font-size:13px}
.more{color:var(--sub);padding:12px 8px}.row .more svg{width:22px;height:22px}
#list.grid{background:none;display:grid;grid-template-columns:repeat(auto-fill,minmax(100px,1fr));gap:14px}
.grid .row{flex-direction:column;gap:4px;padding:8px 2px;border-radius:18px;text-align:center}
.grid svg{width:72px;height:64px}.grid .tx{border:0;padding:0;font-size:14px;width:100%}.grid .more{padding:0 14px}
.empty{padding:40px 20px;text-align:center;color:var(--sub);grid-column:1/-1}
dialog.glass{border:0;padding:10px;width:calc(100% - 20px);max-width:440px;max-height:85vh;margin:auto auto calc(env(safe-area-inset-bottom) + 10px);border-radius:34px;color:var(--fg);background:color-mix(in srgb,var(--card) 90%,transparent)}
dialog::backdrop{background:#0006}
dialog.glass{opacity:0;translate:0 40px;transition:opacity .28s,translate .38s cubic-bezier(.2,.9,.3,1.15),display .38s allow-discrete,overlay .38s allow-discrete}
dialog.glass[open]{opacity:1;translate:0 0}@starting-style{dialog.glass[open]{opacity:0;translate:0 40px}}
dialog::backdrop{transition:background .3s}@starting-style{dialog[open]::backdrop{background:#0000}}
dialog p{margin:8px 12px;text-align:center;color:var(--sub);font-size:14px;overflow-wrap:anywhere}
dialog h2{margin:12px 12px 4px;text-align:center;font-size:18px;overflow-wrap:anywhere}
dialog button,dialog input{display:block;width:100%;min-height:50px;padding:12px 18px;margin-top:8px;border-radius:99px;background:#7878802e}
dialog .go{background:var(--blue);color:#fff}dialog .bad{color:var(--red)}
dialog.alert{margin:auto;max-width:320px;padding:14px}
.pair{display:flex;gap:8px;margin-top:8px}.pair button{flex:1}.pair .bad{background:var(--red);color:#fff}
textarea{display:block;width:100%;height:55vh;padding:12px;border-radius:20px;background:var(--card);font:13px/1.5 ui-monospace,monospace;white-space:pre}
#toast{position:fixed;left:50%;translate:-50%;bottom:90px;padding:12px 20px;z-index:3;width:max-content;max-width:90%}
#toast{transition:opacity .25s,translate .3s}
#toast:empty{opacity:0;pointer-events:none;translate:-50% 16px}
.load::before{content:"";display:inline-block;width:15px;height:15px;margin-right:10px;vertical-align:-2px;border:2.5px solid var(--line);border-top-color:var(--blue);border-radius:50%;animation:spin .8s linear infinite}
@keyframes spin{to{rotate:360deg}}
button{transition:scale .18s,background-color .25s}button:active{scale:.93}
.row{transition:background-color .2s,scale .18s}.row:active{scale:.98;background:var(--line)}
.enter .row,.enter .empty{animation:in .4s cubic-bezier(.2,.8,.3,1) backwards;animation-delay:calc(var(--n,0)*30ms)}
@keyframes in{from{opacity:0;transform:translateY(12px)}}
h1.enter,#count.enter{animation:in .35s backwards}
#reload.busy svg{animation:spin .8s linear infinite}
.sk{height:62px;margin:8px;border-radius:18px;grid-column:1/-1;background:linear-gradient(100deg,#7878801c 30%,#78788040 50%,#7878801c 70%) 0/300% 100%;animation:shim 1.3s linear infinite}
@keyframes shim{from{background-position:100% 0}to{background-position:0 0}}
#count{margin:-8px 4px 14px;color:var(--sub);font-size:15px}
#theme{position:relative}#theme svg{grid-area:1/1;transition:opacity .4s,transform .7s cubic-bezier(.2,.8,.2,1)}
#theme .moon,html[data-theme=dark] #theme .sun{opacity:0;transform:rotate(-90deg) scale(.5)}
html[data-theme=dark] #theme .moon{opacity:1;transform:none}
#pin{position:absolute;left:50%;top:50%;width:1px;height:1px;view-transition-name:theme-pin;pointer-events:none}
::view-transition-old(root),::view-transition-new(root){animation:none;mix-blend-mode:normal}
::view-transition-new(root){clip-path:circle(0 at 0 0)}
#akun{display:flex;align-items:center;gap:8px;margin:0;color:var(--sub);font-size:15px}
#akun img{width:28px;height:28px;border-radius:50%}
html:has(dialog[open]){overflow:hidden;overscroll-behavior:none}
dialog,textarea{overscroll-behavior:contain}dialog::backdrop{touch-action:none}
@media(prefers-reduced-motion:reduce){*,*::before{animation:none!important;transition:none!important}}
</style></head><body>
<header><button class="glass ic" id="back" aria-label="Kembali"></button><button class="glass ic" id="update" aria-label="Update RepoKu"></button><button class="glass ic" id="reload" aria-label="Muat ulang"></button><button class="glass ic" id="theme" aria-label="Ganti mode terang atau gelap"></button><button class="glass ic" id="view" aria-label="Ganti tampilan"></button></header>
<main><p id="akun" hidden></p><h1 id="title"></h1><p id="count"></p><div id="list"></div></main>
<footer><input class="glass" id="q" type="search" placeholder="Cari" aria-label="Cari"><button class="glass ic" id="add" aria-label="Tambah"></button></footer>
<dialog class="glass" id="dlg"></dialog><div class="glass" id="toast" role="status"></div><input type="file" id="up" multiple hidden><input type="file" id="updir" webkitdirectory hidden>
<script>
const $=id=>document.getElementById(id), key=location.hash.slice(1)||sessionStorage.k;
sessionStorage.k=key; history.replaceState(history.state||{base:1},'',location.pathname);
let repo=null, path='', items=[], grid=false, busy=false;
const ICON={repo:'<svg viewBox="0 0 38 34"><path fill="#d8901c" d="M2 7a4 4 0 014-4h9l4 4h13a4 4 0 014 4v17a4 4 0 01-4 4H6a4 4 0 01-4-4z"/><path fill="#ffc83d" d="M2 14a4 4 0 014-4h26a4 4 0 014 4v14a4 4 0 01-4 4H6a4 4 0 01-4-4z"/><path fill="#ffe08a" d="M3 12.500a4 4 0 013-2.500h26a4 4 0 013 2.500z"/></svg>',
dir:'<svg viewBox="0 0 38 34"><path fill="#3fa9f5" d="M2 7a4 4 0 014-4h8l4 4h14a4 4 0 014 4v2H2z"/><rect x="2" y="10" width="34" height="22" rx="4" fill="#6cc4ff"/></svg>',
file:'<svg viewBox="0 0 38 34"><path fill="#fff" stroke="#999" d="M9 1.5h14l7 7V30a2.5 2.5 0 01-2.500 2.500h-18A2.500 2.500 0 017 30V4a2.500 2.500 0 012-2.500z"/><path stroke="#bbb" d="M12 14h13M12 19h13M12 24h9"/></svg>'};
const PATH={back:'<path d="M15 5l-7 7 7 7"/>',reload:'<path d="M20 12a8 8 0 1 1-2.340-5.660L20 8.700"/><path d="M20 4v4.700h-4.700"/>',
sun:'<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M2 12h2M20 12h2M4.900 4.900l1.400 1.400M17.700 17.700l1.400 1.400M4.900 19.100l1.400-1.400M17.700 6.300l1.400-1.400"/>',
moon:'<path d="M20 14.500A8.500 8.500 0 019.500 4a8.500 8.500 0 1010.500 10.500z"/>',
grid:'<path d="M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z"/>',list:'<path d="M9 6h11M9 12h11M9 18h11M4 6h.010M4 12h.010M4 18h.010"/>',
add:'<path d="M12 5v14M5 12h14"/>',update:'<path d="M12 4v11M7 10l5 5 5-5M5 20h14"/>',more:'<path stroke-width="3.500" d="M5 12h.010M12 12h.010M19 12h.010"/>'};
const icon=(e,n)=>e.innerHTML='<svg viewBox="0 0 24 24" aria-hidden="true">'+PATH[n]+'</svg>';
for(const [id,n] of [['back','back'],['reload','reload'],['view','grid'],['add','add'],['update','update']])icon($(id),n);
const el=(tag,text,cls)=>{const e=document.createElement(tag);e.textContent=text||'';if(cls)e.className=cls;return e};
const toast=t=>{
  const e=$('toast'), wait=t.endsWith('…')||t.startsWith('Mengupload ');
  e.textContent=t; e.classList.toggle('load',wait); clearTimeout(toast.t);
  if(t&&!wait)toast.t=setTimeout(()=>e.textContent='',4000);
};
async function api(p,method='GET',body,raw){
  const r=await fetch('/gh/'+p,{method,body:body&&JSON.stringify(body),headers:{'X-Key':key,Accept:raw?'application/vnd.github.raw+json':'application/vnd.github+json'}});
  if(!r.ok){const e=new Error((await r.json().catch(()=>({}))).message||'Gagal ('+r.status+')');e.status=r.status;throw e}
  return raw?r.blob():r.status==204?null:r.json();
}
const enc=p=>p.split('/').map(encodeURIComponent).join('/'), base=()=>'repos/'+repo.full_name, cur=n=>path?path+'/'+n:n;
const ref=()=>'?ref='+encodeURIComponent(repo.default_branch);
async function load(){
  const at=[repo,path]; $('title').textContent=repo?path.split('/').pop()||repo.name:'RepoKu';
  $('back').hidden=!repo; $('akun').hidden=$('update').hidden=!!repo; $('q').value=''; items=[]; animate($('title')); draw('Memuat…');
  try{
    let data=[];
    if(repo){try{data=await api(base()+'/contents/'+enc(path)+ref())}catch(e){if(e.status!=404||path)throw e}}
    else for(let n=1;;n++){const d=await api('user/repos?affiliation=owner&sort=updated&per_page=100&page='+n);data.push(...d);if(d.length<100)break}
    if(at[0]!==repo||at[1]!==path)return;
    items=repo?data.sort((a,b)=>(b.type=='dir')-(a.type=='dir')||a.name.localeCompare(b.name)):data;
    draw(0,true); animate($('count'));
    if(repo)waktu(items,at);
  }catch(e){draw(e.message)}
}
const size=b=>b<1024?b+' B':b<1048576?(b/1024).toFixed(1)+' KB':(b/1048576).toFixed(1)+' MB';
function lalu(t){
  const s=(Date.now()-new Date(t))/1000;
  if(s<60)return 'baru saja';
  for(const [d,u] of [[31536000,'tahun'],[2592000,'bulan'],[86400,'hari'],[3600,'jam'],[60,'menit']])if(s>=d)return Math.floor(s/d)+' '+u+' lalu';
}
function info(i){
  const a=!repo?(i.private?'Privat':'Publik'):i.type=='dir'?'Folder':size(i.size), t=repo?i.when:i.pushed_at||i.updated_at;
  return t?a+', diubah '+lalu(t):a;
}
const times=new Map(), labels=new WeakMap();
async function waktu(list,at){  // commit terakhir tiap item, 5 sekaligus
  const b=base(), br=repo.default_branch, queue=[...list];
  const worker=async()=>{
    for(let i;(i=queue.shift())&&at[0]===repo&&at[1]===path;){
      const k=b+'/'+br+'/'+i.path+'@'+i.sha;
      try{
        if(!times.has(k))times.set(k,(await api(b+'/commits?per_page=1&sha='+encodeURIComponent(br)+'&path='+encodeURIComponent(i.path)))[0]?.commit.committer.date);
        i.when=times.get(k); const sm=labels.get(i); if(sm)sm.textContent=info(i);
      }catch(e){}
    }
  };
  await Promise.all([1,2,3,4,5].map(worker));
}
function count(shown){
  const q=$('q').value, c=(f)=>items.filter(f).length;
  if(q)return shown.length+' dari '+items.length+' cocok';
  if(!repo)return items.length+' repo, '+c(i=>i.private)+' privat, '+c(i=>!i.private)+' publik';
  return c(i=>i.type=='dir')+' folder, '+c(i=>i.type!='dir')+' file';
}
function animate(node){node.classList.remove('enter');void node.offsetWidth;node.classList.add('enter')}
function draw(msg,fresh){
  const L=$('list'), q=$('q').value.toLowerCase(), shown=items.filter(i=>i.name.toLowerCase().includes(q));
  L.className=grid?'grid':''; L.replaceChildren(); if(fresh)animate(L);
  $('count').textContent=msg?'':count(shown); $('reload').classList.toggle('busy',msg=='Memuat…');
  if(msg=='Memuat…'){for(let k=0;k<4;k++)L.append(el('div',0,'sk'));return}
  if(msg||!shown.length)return L.append(el('div',msg||(q?'Tidak ditemukan':'Kosong. Ketuk + untuk menambah.'),'empty'));
  let n=0;
  for(const i of shown){
    const row=el('div',0,'row'), dir=!repo||i.type=='dir', tx=el('div',i.name,'tx');
    row.tabIndex=0; row.innerHTML=ICON[!repo?'repo':dir?'dir':'file']; row.style.setProperty('--n',Math.min(n++,12));
    const sm=el('small',info(i)); labels.set(i,sm); tx.append(sm); row.append(tx);
    const open=()=>{if(!repo)go(i,'');else if(dir)go(repo,i.path);else edit(i)};
    row.onclick=open;
    {
      const m=el('button','','more'); icon(m,'more'); m.setAttribute('aria-label','Opsi '+i.name);
      m.onclick=e=>{e.stopPropagation();(repo?actions:repoActions)(i)}; row.append(m);
      row.oncontextmenu=e=>{e.preventDefault();(repo?actions:repoActions)(i)};
    }
    row.onkeydown=e=>{if(e.target!==row)return;if(e.key=='Enter')open();if(e.key=='Delete'||e.key=='Backspace'){e.preventDefault();repo?remove(i):deleteRepo(i)}};
    L.append(row);
  }
}
function popup(cls,nodes){
  const d=$('dlg'); d.className='glass '+cls; d.replaceChildren(...nodes); if(!d.open)d.showModal();
}
function button(text,fn,cls){const b=el('button',text,cls);b.onclick=()=>{$('dlg').close();fn()};return b}
const sheet=(title,list,...extra)=>popup('',[el('p',title),...extra,...list.map(a=>button(...a)),button('Batal',()=>{})]);
function ask(title,msg,label,fn,cls='go',...extra){
  const pair=el('div',0,'pair'); pair.append(button('Batal',()=>{}),button(label,fn,cls));
  popup('alert',[el('h2',title),el('p',msg),...extra,pair]);
}
function field(value,hint){const n=el('input');n.value=value;n.placeholder=hint;n.autocapitalize='off';n.spellcheck=false;return n}
async function run(label,fn,done){
  if(busy)return toast('Tunggu proses sebelumnya');
  busy=true; toast(label+'…');
  try{await fn();toast(done)}catch(e){toast(e.message)}
  busy=false; load();
}
function actions(i){
  sheet(i.name,[...(i.type=='dir'?[]:[['Unduh',()=>download(i)]]),['Hapus',()=>remove(i),'bad']]);
}
async function download(i){
  try{const a=el('a');a.href=URL.createObjectURL(await api(base()+'/contents/'+enc(i.path)+ref(),'GET',0,true));a.download=i.name;a.click()}catch(e){toast(e.message)}
}
async function commit(b,br,msg,build){  // satu commit untuk banyak file
  const head=(await api(b+'/git/ref/heads/'+enc(br))).object.sha;
  const root=(await api(b+'/git/commits/'+head)).tree.sha;
  const all=await api(b+'/git/trees/'+root+'?recursive=1');
  if(all.truncated)throw new Error('Repo terlalu besar, pakai menu Termux');
  const made=await api(b+'/git/trees','POST',{base_tree:root,tree:await build(all.tree)});
  const c=await api(b+'/git/commits','POST',{message:msg,tree:made.sha,parents:[head]});
  await api(b+'/git/refs/heads/'+enc(br),'PATCH',{sha:c.sha});
}
function remove(i){
  const dir=i.type=='dir', b=base(), br=repo.default_branch, msg='Hapus '+i.path;
  ask(dir?'Hapus folder?':'Hapus file?',i.name+(dir?' beserta semua isinya':'')+' akan dihapus dari GitHub.','Hapus',()=>run('Menghapus',()=>
    !dir?api(b+'/contents/'+enc(i.path),'DELETE',{message:msg,sha:i.sha,branch:br})
    :commit(b,br,msg,all=>all.filter(t=>t.type!='tree'&&t.path.startsWith(i.path+'/')).map(t=>({path:t.path,mode:t.mode,type:t.type,sha:null}))),'Terhapus'),'bad');
}
function repoActions(r){
  sheet(r.full_name,[['Ganti nama',()=>renameRepo(r)],[r.private?'Ubah ke publik':'Ubah ke privat',()=>visibility(r)],['Hapus repo',()=>deleteRepo(r),'bad']]);
}
function renameRepo(r){
  const n=field(r.name,'Nama baru');
  ask('Ganti nama repo','Alamat clone dan GitHub Pages bisa berubah.','Ganti',()=>{
    const v=n.value.trim();
    if(!/^[A-Za-z0-9._-]+$/.test(v)||v=='.'||v=='..')return toast('Pakai huruf, angka, titik, - atau _');
    if(v!==r.name)run('Mengganti nama',()=>api('repos/'+r.full_name,'PATCH',{name:v}),'Nama diganti');
  },'go',n);
}
function visibility(r){
  const to=r.private?'publik':'privat';
  ask('Ubah ke '+to+'?',r.private?'Kode dan riwayat commit '+r.name+' bisa dilihat siapa saja.':'Bintang dan GitHub Pages '+r.name+' bisa hilang.','Ubah',
    ()=>run('Mengubah',()=>api('repos/'+r.full_name,'PATCH',{private:!r.private}),'Sekarang '+to),r.private?'bad':'go');
}
function deleteRepo(r){
  const n=field('',r.name);
  ask('Hapus repo permanen?','Ketik '+r.name+' untuk konfirmasi.','Hapus',()=>{
    if(n.value!==r.name)return toast('Nama tidak cocok, batal');
    run('Menghapus repo',async()=>{try{await api('repos/'+r.full_name,'DELETE')}catch(e){
      if(e.status==403)throw new Error('Belum ada izin. Hapus sekali lewat menu Termux, lalu buka Web UI lagi.');throw e}},'Repo dihapus');
  },'bad',n);
}
$('updir').onchange=()=>{
  const files=[...$('updir').files].filter(f=>!('/'+f.webkitRelativePath).includes('/.git/')); $('updir').value='';
  if(!files.length)return toast('Folder kosong atau tidak bisa dibaca');
  if(files.length>500||files.some(f=>f.size>25e6))return toast('Maksimal 500 file, 25 MB per file');
  const b=base(), br=repo.default_branch, name=files[0].webkitRelativePath.split('/')[0], to=cur(name);
  const hidden=files.filter(f=>('/'+f.webkitRelativePath).includes('/.')).length;
  ask('Upload folder?',name+' berisi '+files.length+' file'+(hidden?', termasuk '+hidden+' file tersembunyi':'')+'. File bernama sama akan ditimpa.','Upload',
    ()=>run('Mengupload folder',()=>commit(b,br,'Upload folder '+to,async all=>{
      const old=new Map(all.map(t=>[t.path,t])), tree=[];
      for(const f of files){
        const p=cur2(to,f), parts=p.split('/');
        if(old.get(p)?.type=='tree'||parts.some((_,k)=>k&&old.get(parts.slice(0,k).join('/'))?.type=='blob'))throw new Error('Bentrok file dan folder: '+p);
        toast('Mengupload '+(tree.length+1)+'/'+files.length);
        const blob=await api(b+'/git/blobs','POST',{content:await b64(f),encoding:'base64'});
        tree.push({path:p,mode:old.get(p)?.mode||'100644',type:'blob',sha:blob.sha});
      }
      return tree;
    }),'Folder terupload'));
};
const cur2=(to,f)=>to+f.webkitRelativePath.slice(f.webkitRelativePath.indexOf('/'));
const b64=blob=>new Promise((ok,no)=>{const r=new FileReader();r.onload=()=>ok(r.result.split(',')[1]||'');r.onerror=no;r.readAsDataURL(blob)});
const target=()=>({b:base(),br:repo.default_branch});
const put=async(t,p,blob,sha,msg)=>api(t.b+'/contents/'+enc(p),'PUT',{message:msg,content:await b64(blob),sha,branch:t.br});
async function edit(i){
  if(i.size>1048576)return actions(i);
  const to=target(), view=path;
  let text;
  try{text=new TextDecoder('utf-8',{fatal:true,ignoreBOM:true}).decode(await(await api(base()+'/contents/'+enc(i.path)+ref(),'GET',0,true)).arrayBuffer());if(text.includes('\0'))throw 0}
  catch(e){return actions(i)}
  if(!repo||base()!==to.b||path!==view)return;
  const t=el('textarea'), crlf=text.includes('\r\n'); t.value=text; t.spellcheck=false; const awal=t.value;
  sheet(i.name,[['Simpan',()=>{if(t.value!==awal)run('Menyimpan',()=>put(to,i.path,new Blob([crlf?t.value.replace(/\n/g,'\r\n'):t.value]),i.sha,'Update '+i.path),'Tersimpan')},'go']],t);
}
$('add').onclick=()=>!repo?newRepo():sheet('Tambah',[['Upload file',()=>$('up').click()],['Upload folder',()=>$('updir').click()],['Folder baru',newFolder]]);
function newRepo(){
  const n=field('','nama-repo'), v=el('button','Privat');
  let priv=true; v.onclick=()=>{priv=!priv;v.textContent=priv?'Privat':'Publik'};
  ask('Repo baru','Ketuk Privat atau Publik untuk mengganti.','Buat',()=>{
    const name=n.value.trim();
    if(!/^[A-Za-z0-9._-]+$/.test(name)||name=='.'||name=='..')return toast('Pakai huruf, angka, titik, - atau _');
    run('Membuat repo',()=>api('user/repos','POST',{name,private:priv,auto_init:true}),'Repo dibuat');
  },'go',n,v);
}
function newFolder(){
  const n=field('','Nama folder'), to=target(), dir=path;
  ask('Folder baru','','Buat',()=>{
    const v=n.value.trim(), p=(dir?dir+'/':'')+v;
    if(!v||v.includes('/')||['.','..','.git'].includes(v))return toast('Nama folder tidak valid');
    if(items.some(i=>i.name==v))return toast('Nama sudah dipakai');
    run('Membuat folder',()=>put(to,p+'/.gitkeep',new Blob([]),undefined,'Buat folder '+p),'Folder dibuat');
  },'go',n);
}
$('up').onchange=()=>{
  const files=[...$('up').files]; $('up').value='';
  if(!files.length)return;
  if(files.some(f=>f.size>25e6))return toast('Maksimal 25 MB per file');
  const old=n=>items.find(i=>i.name==n);
  if(files.some(f=>old(f.name)?.type=='dir'))return toast('Ada nama yang sama dengan folder');
  const shas=Object.fromEntries(items.map(i=>[i.name,i.sha]));
  const to=target(), dir=path, at=n=>dir?dir+'/'+n:n;
  const send=()=>run('Mengupload '+files.length+' file',async()=>{for(const f of files)await put(to,at(f.name),f,shas[f.name],'Upload '+at(f.name))},'Terupload');
  const n=files.filter(f=>old(f.name)).length;
  n?ask('Timpa file?',n+' file akan tertimpa.','Timpa',send,'bad'):send();
};
function go(r,p){repo=r;path=p;history.pushState({repo,path},'');load()}
addEventListener('pointerdown',()=>{if(history.state?.base)history.pushState({repo:null,path:''},'')},true);
addEventListener('popstate',e=>{
  if($('dlg').open)$('dlg').close();
  if(e.state?.base)toast('Sudah di halaman utama');
  repo=e.state?.repo||null; path=e.state?.path||''; load();
});
$('back').onclick=()=>history.back();
$('reload').onclick=()=>load();
$('view').onclick=()=>{grid=!grid;icon($('view'),grid?'list':'grid');draw()};
$('q').oninput=()=>draw();
const root=document.documentElement;
$('theme').innerHTML=['sun','moon'].map(n=>'<svg class="'+n+'" viewBox="0 0 24 24" aria-hidden="true">'+PATH[n]+'</svg>').join('')+'<span id="pin"></span>';
function setTheme(t){root.dataset.theme=t;try{localStorage.tema=t}catch(e){}}
let tema; try{tema=localStorage.tema}catch(e){}
setTheme(tema||(matchMedia('(prefers-color-scheme:dark)').matches?'dark':'light'));
let switching=false;
$('theme').onclick=()=>{
  if(switching)return;
  const next=root.dataset.theme=='dark'?'light':'dark';
  if(!document.startViewTransition||matchMedia('(prefers-reduced-motion:reduce)').matches)return setTheme(next);
  switching=true;
  const vt=document.startViewTransition(()=>setTheme(next));
  vt.ready.then(()=>{
    const r=$('pin').getBoundingClientRect();
    let x=r.left+.5, y=r.top+.5;
    const g=getComputedStyle(root,'::view-transition-group(theme-pin)').transform;
    if(g&&g!='none'){const m=new DOMMatrix(g);x=m.m41+.5;y=m.m42+.5}
    const box=getComputedStyle(root,'::view-transition-group(root)');
    const w=parseFloat(box.width)||innerWidth, h=parseFloat(box.height)||innerHeight;
    const end=Math.hypot(Math.max(x,w-x),Math.max(y,h-y));
    root.animate({clipPath:['circle(0px at '+x+'px '+y+'px)','circle('+end+'px at '+x+'px '+y+'px)']},
      {duration:800,easing:'ease-in-out',fill:'forwards',pseudoElement:'::view-transition-new(root)'});
  }).catch(()=>{});
  vt.finished.finally(()=>switching=false);
};
api('user').then(u=>{
  const img=el('img'); img.src=u.avatar_url; img.alt='';
  $('akun').replaceChildren(img,el('span',u.name?u.name+' (@'+u.login+')':'@'+u.login));
}).catch(()=>{});
async function upd(method='GET'){
  const r=await fetch('/update',{method,headers:{'X-Key':key}}), d=await r.json().catch(()=>({}));
  if(!r.ok)throw new Error(d.message||'Gagal cek update');
  $('update').classList.toggle('new',d.ada&&method=='GET'); return d;
}
$('update').onclick=async()=>{
  if(busy)return toast('Tunggu proses sebelumnya');
  toast('Memeriksa update…');
  try{
    const d=await upd(); toast('');
    if(!d.ada)return toast('Sudah versi terbaru ('+d.versi+')');
    ask('Update RepoKu?',d.versi+' ke '+d.baru+'. Server akan menyala ulang.','Update',async()=>{
      busy=true; toast('Memasang update…');
      try{
        await upd('POST');
        for(let k=0;k<30;k++){
          await new Promise(ok=>setTimeout(ok,1000));
          try{if((await upd()).versi===d.baru)return location.reload()}catch(e){}
        }
        toast('Belum tersambung. Cek Termux, lalu ketik rkweb.');
      }catch(e){toast(e.message)}
      busy=false;
    });
  }catch(e){toast(e.message)}
};
upd().catch(()=>{});
repo=history.state?.repo||null; path=history.state?.path||'';
load();
</script></body></html>'''

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def reply(self, code, body, kind="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def update(self):
        global restart
        try:
            baru, isi = terbaru()
            ada = angka(baru) > angka(VERSI)
            if self.command == "POST" and ada:
                with tempfile.TemporaryDirectory() as d:
                    f = os.path.join(d, "repoku.sh")
                    with open(f, "wb") as out:
                        out.write(isi)
                    for cmd in (["bash", "-n", f], ["bash", f]):
                        if subprocess.run(cmd, stdin=subprocess.DEVNULL, timeout=240).returncode:
                            raise ValueError("Update gagal, coba lewat menu Termux")
                restart = True
            self.reply(200, json.dumps({"versi": VERSI, "baru": baru, "ada": ada}).encode())
        except Exception as e:
            self.reply(502, json.dumps({"message": str(e) if isinstance(e, ValueError) else "Gagal mengunduh update. Cek internet."}).encode())
        if restart:
            threading.Thread(target=self.server.shutdown).start()

    def handle_any(self):
        port = self.server.server_address[1]
        if self.headers.get("Host") not in (f"127.0.0.1:{port}", f"localhost:{port}"):
            return self.reply(403, b"{}")
        if self.path == "/" and self.command == "GET":
            return self.reply(200, HTML.encode(), "text/html; charset=utf-8")
        key_ok = secrets.compare_digest(self.headers.get("X-Key", "").encode(), KEY.encode())
        if self.path == "/update" and self.command in ("GET", "POST") and key_ok:
            return self.update()
        p = self.path[4:]
        route = p.split("?")[0]
        ok = self.path.startswith("/gh/") and ".." not in route and (
            (route == "user" and self.command == "GET") or (route == "user/repos" and self.command in ("GET", "POST")) or route.startswith("repos/"))
        if self.command == "DELETE" and "/contents/" not in route and not re.fullmatch(r"repos/[^/]+/[^/]+", route):
            ok = False
        if not ok or not key_ok:
            return self.reply(403, b'{"message":"Akses ditolak. Buka lagi dari menu Web UI."}')
        n = int(self.headers.get("Content-Length") or 0)
        req = urllib.request.Request("https://api.github.com/" + p, self.rfile.read(n) if n else None, method=self.command)
        req.add_header("Authorization", "Bearer " + TOKEN)
        req.add_header("Accept", self.headers.get("Accept", "application/vnd.github+json"))
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                self.reply(r.status, r.read(), r.headers.get("Content-Type", "application/json"))
        except urllib.error.HTTPError as e:
            self.reply(e.code, e.read())
        except OSError:
            self.reply(502, b'{"message":"Tidak bisa menghubungi GitHub. Cek internet."}')

    do_GET = do_PUT = do_POST = do_PATCH = do_DELETE = handle_any

try:
    server = ThreadingHTTPServer(("127.0.0.1", int(os.environ["WEB_PORT"])), H)
except OSError:
    server = ThreadingHTTPServer(("127.0.0.1", 0), H)
url = f"http://127.0.0.1:{server.server_address[1]}/#{KEY}"
print("Web UI aktif:", url)
print("Ctrl+C untuk berhenti")
with open(os.environ["WEB_PORTFILE"], "w") as f:
    f.write(str(server.server_address[1]))
if not os.environ.get("WEB_LANJUT"):
    os.system(f"termux-open-url '{url}' 2>/dev/null")
try:
    server.serve_forever()
except KeyboardInterrupt:
    print("\nWeb UI berhenti")
server.server_close()
if restart:
    sys.exit(42)
REPOKU_PY
  status=$?
  trap - INT
  if [ $status = 42 ]; then  # habis update: jalankan versi baru
    REPOKU_KEY=$kunci REPOKU_PORT=$(cat "$HOME/.cache/repoku/port") exec "$PREFIX/bin/repoku" --web
  fi
  jeda
}

utama() {
  local c pilih
  for c in git gh gum curl; do
    command -v "$c" >/dev/null || { echo "Jalankan: pkg install $c"; exit 1; }
  done
  ambil_nama
  [ "$1" != --web ] || { web_ui; exit; }
  [ -z "$1" ] || buka_langsung "$1"
  while true; do
    kepala
    if sudah_login; then
      menu "" "Daftar repo" "Buat repo" "Web UI" "Logout" "Update" "Bantuan" "Uninstall" "Tutup"
    else
      menu "" "Login GitHub" "Update" "Bantuan" "Uninstall" "Tutup"
    fi
    pilih=$PILIH
    case "$pilih" in
      "Login GitHub") masuk ;;
      "Daftar repo")  butuh_nama && daftar_repo ;;
      "Buat repo")    buat_repo ;;
      "Web UI")       web_ui ;;
      "Logout")       keluar_akun ;;
      "Update")       perbarui ;;
      "Bantuan")      bantuan ;;
      "Uninstall")    copot ;;
      *) clear; exit 0 ;;
    esac
  done
}

if [ "$(basename "$0")" = "repoku" ]; then utama "$@"; else pasang; fi
