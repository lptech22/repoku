#!/data/data/com.termux/files/usr/bin/bash
# RepoKu v2.0 by LP Tech
VERSI="v2.3"
URL="https://github.com/login/device"
SUMBER_UPDATE="https://raw.githubusercontent.com/lptech22/repoku/main/repoku.sh"
SUMBER_LOG="https://raw.githubusercontent.com/lptech22/repoku/main/CHANGELOG.md"
# git di RepoKu memakai login gh, tanpa mengubah pengaturan git pengguna
export GIT_TERMINAL_PROMPT=0 GIT_CONFIG_COUNT=2
export GIT_CONFIG_KEY_0=credential.https://github.com.helper GIT_CONFIG_VALUE_0=
export GIT_CONFIG_KEY_1=credential.https://github.com.helper GIT_CONFIG_VALUE_1='!gh auth git-credential'

pasang() {
  [ -n "$PREFIX" ] || { echo "Jalankan di Termux."; exit 1; }
  local p c log hijau=$'\e[38;5;114m✓\e[0m'
  log=$(mktemp) || exit 1
  clear
  printf '\e[1;38;5;212mMemasang RepoKu %s\e[0m\n\n' "$VERSI"
  for p in git gh gum nano curl python; do
    c=$p; [ "$p" != python ] || c=python3
    if ! command -v "$c" >/dev/null; then
      if ! DEBIAN_FRONTEND=noninteractive muat "Memasang $p..." pkg install -y -o Dpkg::Options::=--force-confold "$p" </dev/null >"$log" 2>&1; then
        printf '\e[38;5;203m✗ Gagal memasang %s\e[0m\n\n' "$p"
        tail -n 5 "$log"; rm -f "$log"
        printf '\nCoba: pkg update, lalu pasang ulang.\n'
        exit 1
      fi
    fi
    echo "$hijau $p"
  done
  rm -f "$log"
  cp "$0" "$PREFIX/bin/repoku" && chmod +x "$PREFIX/bin/repoku" || exit 1
  printf '#!%s\nexec "%s" --web\n' "$PREFIX/bin/bash" "$PREFIX/bin/repoku" >"$PREFIX/bin/rkweb" && chmod +x "$PREFIX/bin/rkweb" || exit 1
  echo "$hijau perintah repoku"
  # agar link bisa diketuk; pilihan yang sudah ada tidak diubah
  local atur="$HOME/.termux/termux.properties"
  if ! grep -qsE '^[[:space:]]*terminal-onclick-url-open[[:space:]]*[=:]' "$atur"; then
    mkdir -p "${atur%/*}" && printf '\nterminal-onclick-url-open=true\n' >>"$atur" &&
      { termux-reload-settings 2>/dev/null; echo "$hijau ketuk link di Termux"; }
  fi
  printf '\n\e[1;38;5;46mSelesai\e[0m\nKetik: \e[1;38;5;51mrepoku\e[0m\n'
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

matikan_salin() { gh config set clipboard disabled >/dev/null 2>&1; }  # gh baru bisa macet saat menyalin kode tanpa Termux:API

panduan_verifikasi() {
  echo
  info "Jika muncul Confirm access:"
  echo "Pilih Send a code via email (saran,"
  echo "lebih mudah). Cara lain juga bisa."
}

alur_kode() {  # argumen: perintah gh auth
  local log pid kode="" i batal=0 hasil
  log=$(mktemp) || return
  kepala
  # pasang gh sebagai penyimpan login git, supaya tidak ditanya lagi
  gh auth setup-git -h github.com -f >/dev/null 2>&1
  matikan_salin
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
    panduan_verifikasi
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
    if [ $batal = 1 ]; then gagal "Dibatalkan"; else gagal "Gagal"; grep . "$log" | tail -n 3; fi
  fi
  rm -f "$log"
  [ $hasil = 0 ]
}

masuk() {
  if alur_kode auth login -h github.com -p https -w -s workflow && sudah_login; then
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
  atur_identitas "$DIR"
}

atur_identitas() {  # folder
  local id; id=$(muat "Menyiapkan..." gh api user -q .id 2>/dev/null)
  git -C "$1" config user.name "$NAMA"
  git -C "$1" config user.email "${id:+$id+}$NAMA@users.noreply.github.com"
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
    local hub; hub=$(folder_terhubung "$1")
    kepala; kotak "$1${vis:+  [${vis,,}]}" ${hub:+"Terhubung: $(tampil_jalur "$hub")"}
    menu "" "Lihat / edit file" "Upload" "Buat folder" "Clone ke HP" ${hub:+"Commit" "Pull"} ${ubah:+"$ubah"} "Jadikan proyek Arduino" "Hapus repo" "← Kembali" || return
    pilih=$PILIH
    case "$pilih" in
      "Lihat / edit file") lihat_file "$1" ;;
      "Upload")      upload "$1" ;;
      "Buat folder") buat_folder "$1" ;;
      "Clone ke HP") clone_repo "$1" ;;
      "Commit")      commit_lokal "$hub" ;;
      "Pull")        pull_lokal "$hub" ;;
      "Ubah ke public")  ubah_visibilitas "$1" public && vis=PUBLIC ;;
      "Ubah ke private") ubah_visibilitas "$1" private && vis=PRIVATE ;;
      "Jadikan proyek Arduino") pilih_papan && jadikan_arduino "$1" "$PAPAN" ;;
      "Hapus repo")  hapus_repo "$1" && return ;;
      *) return ;;
    esac
  done
}

izin_workflow() { gh api -i user 2>/dev/null | grep -i '^x-oauth-scopes:' | grep -qw workflow; }

minta_izin() {  # gh tampil langsung, supaya kode dan pesan errornya terlihat
  kepala
  info "Beri izin workflow (sekali saja)"
  echo "Salin kode yang muncul, tekan Enter, tempel di browser."
  panduan_verifikasi
  echo
  matikan_salin
  env -u GH_TOKEN -u GITHUB_TOKEN BROWSER=termux-open-url gh auth refresh -h github.com -s workflow
}

pilih_papan() {  # hasil di PAPAN
  menu "" "NodeMCU" "Wemos D1 mini" "ESP8266 generik" "✕ Batal" || return 1
  case $PILIH in
    NodeMCU) PAPAN=nodemcuv2 ;;
    "Wemos D1 mini") PAPAN=d1_mini ;;
    "ESP8266 generik") PAPAN=generic ;;
    *) return 1 ;;
  esac
}

jadikan_arduino() {  # repo, papan; file yang sudah ada tidak ditimpa
  if ! izin_workflow; then
    if [ -n "$DARI_WEB" ]; then gagal "Beri izin dulu: menu Termux, buka repo, Jadikan proyek Arduino"; return 1; fi
    minta_izin && izin_workflow || { gagal "Izin workflow belum diberikan"; jeda; return 1; }
  fi
  siap_repo "$1" || return 1
  mkdir -p "$DIR/engine" "$DIR/library" "$DIR/bin" "$DIR/.github/workflows"
  touch "$DIR/library/.gitkeep" "$DIR/bin/.gitkeep"
  compgen -G "$DIR/*.ino" >/dev/null ||
    printf 'void setup() {\n  Serial.begin(115200);\n}\n\nvoid loop() {\n}\n' >"$DIR/$1.ino"
  [ -f "$DIR/engine/proyek.txt" ] ||
    printf 'board=esp8266:esp8266:%s\n# Library, satu per baris, contoh:\n# library=PubSubClient@2.8\n' "$2" >"$DIR/engine/proyek.txt"
  if [ ! -f "$DIR/README.md" ] || [ "$(grep -c . "$DIR/README.md")" -le 1 ]; then
    printf '# %s\n\nProyek Arduino (ESP8266).\n\n- Program: file .ino\n- Pengaturan: engine/proyek.txt\n- Library sendiri: library/\n- Hasil bin: bin/ (flash di alamat 0x0)\n' "$1" >"$DIR/README.md"
  fi
  cat >"$DIR/.github/workflows/build.yml" <<'YML'
name: Generate BIN
on:
  workflow_dispatch:
    inputs:
      versi:
        description: Versi, contoh v1.0
        required: true
permissions:
  contents: write
jobs:
  build:
    runs-on: ubuntu-latest
    env:
      NAMA: ${{ github.event.repository.name }}
      VERSI: ${{ inputs.versi }}
      ESP: https://arduino.esp8266.com/stable/package_esp8266com_index.json
    steps:
      - uses: actions/checkout@v4
        with:
          path: ${{ github.event.repository.name }}
      - uses: arduino/setup-arduino-cli@v2
      - name: Pasang board
        run: |
          arduino-cli core update-index --additional-urls "$ESP"
          arduino-cli core install esp8266:esp8266 --additional-urls "$ESP"
      - name: Pasang library
        run: |
          sed -n 's/^library=//p' "$NAMA/engine/proyek.txt" | tr -d '\r' | while read -r lib || [ -n "$lib" ]; do
            arduino-cli lib install "$lib" || { echo "::error file=engine/proyek.txt::Library tidak bisa dipasang: $lib"; exit 1; }
          done
      - name: Kompilasi
        run: |
          set -o pipefail
          [ -f "$NAMA/$NAMA.ino" ] || { echo "::error::File utama harus bernama $NAMA.ino"; exit 1; }
          papan=$(sed -n 's/^board=//p' "$NAMA/engine/proyek.txt" | tr -d '\r')
          if ! arduino-cli compile --fqbn "$papan" --libraries "$NAMA/library" --output-dir out "$NAMA" 2>&1 | tee log; then
            sed -nE "s#^.*/$NAMA/([^:]+):([0-9]+):[0-9]+: (fatal )?error: (.*)#::error file=\1,line=\2::\4#p" log | head -n 10
            grep -q 'error:' log || echo "::error::$(grep . log | tail -n 3 | tr '\n' ' ')"
            exit 1
          fi
      - name: Simpan bin
        run: |
          [[ $VERSI =~ ^v[0-9]+(\.[0-9]+)*$ ]]
          cp out/*.ino.bin "$NAMA/bin/$NAMA-$VERSI.bin"
          cd "$NAMA"
          git config user.name github-actions
          git config user.email github-actions@users.noreply.github.com
          git add bin
          git commit -m "BIN $VERSI"
          git pull --rebase
          git push
YML
  kirim "Jadikan proyek Arduino"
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
  local PAPAN=""
  menu "" "Biasa" "Arduino" "✕ Batal" || return
  case $PILIH in
    Biasa) ;;
    Arduino) pilih_papan || return ;;
    *) return ;;
  esac
  if muat "Membuat repo..." gh repo create "$nama" $opsi --add-readme >/dev/null; then ok "Repo $nama dibuat"; else gagal "Gagal membuat repo"; jeda; return; fi
  if [ -n "$PAPAN" ]; then jadikan_arduino "$nama" "$PAPAN"; else jeda; fi
}

INTERNAL="$HOME/storage/shared"
WEB_CATATAN="$HOME/.config/repoku/web"  # server background: pid, lalu link
CATATAN="$HOME/.config/repoku/terhubung"  # baris: pemilik/repo<TAB>folder

tampil_jalur() { echo "${1/#"$INTERNAL"/Internal}"; }

folder_terhubung() {  # repo; kosong jika tidak ada atau foldernya sudah hilang
  local d
  d=$(awk -F'\t' -v r="$NAMA/$1" '$1 == r { print $2 }' "$CATATAN" 2>/dev/null)
  [ -n "$d" ] && [ -d "$d/.git" ] && echo "$d"
}

hubungkan() {  # repo, folder
  git config --global --add safe.directory "$(realpath "$2")"
  atur_identitas "$2"
  mkdir -p "${CATATAN%/*}" && touch "$CATATAN" &&
    awk -F'\t' -v r="$NAMA/$1" '$1 != r' "$CATATAN" >"$CATATAN.baru" &&
    printf '%s\t%s\n' "$NAMA/$1" "$2" >>"$CATATAN.baru" && mv "$CATATAN.baru" "$CATATAN"
}

pilih_folder() {  # jelajahi Internal; hasil di FOLDER
  local di=$INTERNAL daftar atas
  while true; do
    kepala
    mapfile -t daftar < <(ls -1p "$di" 2>/dev/null | grep '/$' | sort -f)
    atas=(); [ "$di" = "$INTERNAL" ] || atas=("../")
    menu "$(tampil_jalur "$di")" "✓ Pakai folder ini" "${atas[@]}" "${daftar[@]}" "✕ Batal" || return 1
    case "$PILIH" in
      "✓ Pakai folder ini") FOLDER=$di; return 0 ;;
      "✕ Batal") return 1 ;;
      "../") di=${di%/*} ;;
      *) di="$di/${PILIH%/}" ;;
    esac
  done
}

clone_repo() {
  local induk="$HOME/RepoKu" tujuan FOLDER hubung="" lama
  butuh_nama || return
  kepala
  if [ -d "$INTERNAL" ]; then
    induk="$INTERNAL/RepoKu"
    menu "Lokasi clone" "Internal/RepoKu (bawaan)" "Pilih folder lain" "✕ Batal" || return
    case "$PILIH" in
      "Pilih folder lain") pilih_folder || return; induk=$FOLDER ;;
      "✕ Batal") return ;;
    esac
  fi
  tujuan="$induk/$1"
  kepala
  [ -d "$INTERNAL" ] || info "Memori HP belum diizinkan, disimpan di folder Termux"
  if [ -e "$tujuan" ]; then gagal "Folder sudah ada: $(tampil_jalur "$tujuan")"; jeda; return; fi
  menu "Hubungkan folder ini?" "Ya, hubungkan" "Tidak, salin file saja" "✕ Batal" || return
  case "$PILIH" in
    "Ya, hubungkan") hubung=1 ;;
    "✕ Batal") return ;;
  esac
  lama=$(folder_terhubung "$1")
  [ -z "$hubung" ] || [ -z "$lama" ] || info "Hubungan lama diganti: $(tampil_jalur "$lama")"
  gum confirm "Clone $1 ke $(tampil_jalur "$tujuan")?" --affirmative "Ya" --negative "Tidak" || return
  clone_ke "$induk" "$1" "$hubung"
  jeda
}

clone_ke() {  # folder induk, repo, hubung (1 atau kosong)
  local tujuan="$1/$2"
  if [ -e "$tujuan" ]; then
    gagal "Folder sudah ada: $(tampil_jalur "$tujuan")"
  elif ! { mkdir -p "$1" && muat "Mengunduh repo..." gh repo clone "$NAMA/$2" "$tujuan" -- -q; }; then
    gagal "Clone gagal"
  elif [ -z "$3" ]; then
    rm -rf "$tujuan/.git"
    ok "Tersimpan di $(tampil_jalur "$tujuan")"
  elif hubungkan "$2" "$tujuan"; then
    ok "Tersimpan dan terhubung: $(tampil_jalur "$tujuan")"
  else
    gagal "Tersimpan, tetapi gagal dihubungkan"
  fi
}

web_aksi() {  # aksi, pemilik/repo; dipanggil Web UI, memakai fungsi yang sama dengan menu
  local aksi=$1 repo=${2#*/} d
  NAMA=${2%%/*}
  kepala() { :; }; jeda() { :; }; muat() { shift; "$@"; }
  ok() { echo "✓ $*"; }; gagal() { echo "✗ $*"; }; info() { echo "$*"; }
  gum() {  # jawaban datang dari browser
    if [ "$1" = input ]; then printf '%s\n' "$WEB_CATATAN"
    elif [ -z "$WEB_YAKIN" ]; then echo "?yakin"; return 1; fi
  }
  menu() { PILIH=$WEB_VERSI; [ -n "$PILIH" ] || { echo "?versi"; return 1; }; }
  case $aksi in
    arduino) unset GH_TOKEN; DARI_WEB=1; jadikan_arduino "$repo" "$WEB_PAPAN" ;;
    status) d=$(folder_terhubung "$repo") && tampil_jalur "$d" ;;
    commit|pull)
      if d=$(folder_terhubung "$repo"); then "${aksi}_lokal" "$d"; else gagal "Folder tidak terhubung"; fi ;;
    clone)
      if [ ! -d "$INTERNAL" ]; then gagal "Jalankan termux-setup-storage dulu"
      elif [[ /$WEB_INDUK/ == */../* ]]; then gagal "Folder tidak valid"
      else clone_ke "$INTERNAL${WEB_INDUK:+/$WEB_INDUK}" "$repo" "$WEB_HUBUNG"; fi ;;
  esac
}

tampil_ubah() {  # baris "status<TAB>file", hasil git --numstat
  local s f t k d n=0 jumlah
  local -A tambah=() kurang=()
  while IFS=$'\t' read -r t k f; do
    [ -z "$f" ] || { tambah["$f"]=$t; kurang["$f"]=$k; }
  done <<<"$2"
  jumlah=$(grep -c . <<<"$1")
  printf '\n%s file berubah\n' "$jumlah"
  while IFS=$'\t' read -r s f; do
    [ -n "$f" ] || continue
    case $s in A) s=baru k=46 ;; D) s=hapus k=203 ;; *) s=ubah k=220 ;; esac
    t=${tambah["$f"]}; d=""
    if [ "$t" = - ]; then d="  biner"
    else
      [ "${t:-0}" = 0 ] || d+=$'  \e[38;5;46m'"+$t"$'\e[0m'
      t=${kurang["$f"]}
      [ "${t:-0}" = 0 ] || d+=$'  \e[38;5;203m'"−$t"$'\e[0m'
    fi
    printf '%d. \e[38;5;%sm%s  %s\e[0m%s\n' $((++n)) "$k" "$f" "$s" "$d"
  done <<<"$1"
  echo
}

commit_lokal() {  # folder terhubung
  local g=(git -C "$1" -c core.quotePath=false) atas="" daftar angka pesan maju=0 n f
  kepala
  muat "Memeriksa GitHub..." "${g[@]}" fetch -q || { gagal "Gagal (cek internet)"; jeda; return; }
  if "${g[@]}" rev-parse -q --verify '@{u}' >/dev/null; then
    atas='@{u}'
    [ "$("${g[@]}" rev-list --count 'HEAD..@{u}')" = 0 ] || { gagal "GitHub lebih baru. Pull dulu."; jeda; return; }
    maju=$("${g[@]}" rev-list --count '@{u}..HEAD')
  fi
  muat "Menyiapkan file..." "${g[@]}" add -A || { gagal "Gagal membaca folder"; jeda; return; }
  daftar=$("${g[@]}" diff --cached --name-status --no-renames $atas)
  if [ -z "$daftar" ] && [ "$maju" = 0 ]; then info "Tidak ada perubahan"; jeda; return; fi
  while IFS=$'\t' read -r _ f; do
    [ -f "$1/$f" ] && [ "$(stat -c %s "$1/$f")" -gt 104857600 ] && { gagal "Lebih dari 100 MB: $f"; "${g[@]}" reset -q; jeda; return; }
    [[ ${f##*/} == .env* ]] && info "Awas, file rahasia ikut: $f"
  done <<<"$daftar"
  angka=$("${g[@]}" diff --cached --numstat --no-renames $atas)
  tampil_ubah "$daftar" "$angka"
  n=$(grep -c . <<<"$daftar")
  if pesan=$(gum input --header "Catatan commit (kosong = tanggal dan waktu)") &&
     gum confirm "Commit dan kirim $n file?" --affirmative "Ya" --negative "Tidak"; then
    [ -n "$pesan" ] || pesan=$(date '+%d-%m-%Y %H:%M')
    if { "${g[@]}" diff --cached --quiet || "${g[@]}" commit -qm "$pesan"; } &&
       muat "Mengirim ke GitHub..." "${g[@]}" push -q origin HEAD; then
      ok "Terkirim ke GitHub"
    else
      gagal "Gagal mengirim. Coba Commit lagi."
    fi
    jeda
  else
    "${g[@]}" reset -q
  fi
}

pull_lokal() {  # folder terhubung
  local g=(git --literal-pathspecs -C "$1" -c core.quotePath=false) dasar f p pakai=""
  local punyaku mereka beda ambil=() bentrok=()
  local -A aku=() lain=()
  kepala
  muat "Memeriksa GitHub..." "${g[@]}" fetch -q || { gagal "Gagal (cek internet)"; jeda; return; }
  dasar=$("${g[@]}" merge-base HEAD '@{u}' 2>/dev/null) || { gagal "Riwayat tidak bisa dibandingkan"; jeda; return; }
  [ "$("${g[@]}" rev-list --count 'HEAD..@{u}')" != 0 ] || { info "Sudah terbaru"; jeda; return; }
  muat "Membandingkan..." "${g[@]}" add -A || { gagal "Gagal membaca folder"; jeda; return; }
  mapfile -d '' -t punyaku < <("${g[@]}" diff --cached --name-only --no-renames -z "$dasar")
  mapfile -d '' -t mereka < <("${g[@]}" diff --name-only --no-renames -z "$dasar" '@{u}')
  mapfile -d '' -t beda < <("${g[@]}" diff --cached --name-only --no-renames -z '@{u}')
  for f in "${punyaku[@]}"; do aku["$f"]=1; done
  for f in "${beda[@]}"; do lain["$f"]=1; done
  for f in "${mereka[@]}"; do
    p=$f
    while [[ $p == */* ]]; do
      p=${p%/*}
      [ -f "$1/$p" ] && [ -n "${aku["$p"]}" ] && { gagal "Bentrok file dan folder: $p"; "${g[@]}" reset -q; jeda; return; }
    done
    [ -d "$1/$f" ] && [ -n "$(find "$1/$f" -type f -print -quit)" ] && "${g[@]}" cat-file -e "@{u}:$f" 2>/dev/null &&
      { gagal "Bentrok file dan folder: $f"; "${g[@]}" reset -q; jeda; return; }
    if [ -n "${aku["$f"]}" ]; then
      [ -z "${lain["$f"]}" ] || bentrok+=("$f")
    elif [ -e "$1/$f" ] && ! "${g[@]}" cat-file -e "$dasar:$f" 2>/dev/null; then
      bentrok+=("$f")  # file yang diabaikan git tetapi ada di HP
    else
      ambil+=("$f")
    fi
  done
  tampil_ubah "$("${g[@]}" diff --name-status --no-renames "$dasar" '@{u}')" \
    "$("${g[@]}" diff --numstat --no-renames "$dasar" '@{u}')"
  if ((${#bentrok[@]})); then
    info "Berubah di HP dan GitHub:"
    for p in "${!bentrok[@]}"; do printf '%d. \e[38;5;203m%s\e[0m\n' $((p + 1)) "${bentrok[p]}"; done
    menu "Pakai versi mana?" "Versi HP" "Versi GitHub" "✕ Batal" || PILIH=""
    case "$PILIH" in
      "Versi HP") pakai=hp ;;
      "Versi GitHub") pakai=gh; ambil+=("${bentrok[@]}") ;;
      *) "${g[@]}" reset -q; return ;;
    esac
  fi
  gum confirm "Pull ${#mereka[@]} perubahan${pakai:+ (bentrok: ${PILIH,,})}?" --affirmative "Ya" --negative "Tidak" ||
    { "${g[@]}" reset -q; return; }
  # pindah ke versi GitHub tanpa menyentuh file HP, lalu ambil hanya yang perlu
  "${g[@]}" reset -q '@{u}' || { gagal "Pull gagal"; jeda; return; }
  local salin=() gagal_salin=""
  for f in "${ambil[@]}"; do
    if "${g[@]}" cat-file -e "@{u}:$f" 2>/dev/null; then salin+=("$f"); else rm -f -- "$1/$f"; fi
  done
  for f in "${salin[@]}"; do "${g[@]}" checkout -q '@{u}' -- "$f" || gagal_salin=1; done
  if [ -z "$gagal_salin" ]; then ok "Folder HP sudah diperbarui"; else gagal "Sebagian file gagal disalin"; fi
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
Web UI  : ketik rkweb
          Ctrl+B background, Ctrl+C berhenti
Edit    : Ctrl+O, Enter, Ctrl+X
Clone   : pilih lokasi, bisa dihubungkan
Commit  : kirim folder terhubung ke GitHub
Pull    : ambil versi terbaru ke folder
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
  [ "$1" = langsung ] || gum confirm "Update $VERSI ke $baru?" --affirmative "Ya" --negative "Tidak" || { rm -f "$file"; return; }
  web_henti
  if bash "$file"; then
    rm -f "$file"; ok "Berhasil update ke $baru"; jeda
    exec "$PREFIX/bin/repoku"
  fi
  rm -f "$file"; gagal "Update gagal"; jeda
}

cek_update() {  # sekali saja per pembukaan, tidak diulang oleh tombol HOME
  [ -z "$REPOKU_DICEK" ] || return
  export REPOKU_DICEK=1
  local isi baru PILIH
  isi=$(muat "Memeriksa update..." curl -fsSL --max-time 3 "$SUMBER_LOG" 2>/dev/null) || return
  isi=${isi//$'\r'/}
  baru=$(sed -n 's/^## \(v[0-9.]*\).*/\1/p' <<<"$isi" | head -n1)
  [ -n "$baru" ] && [ "$(printf '%s\n%s\n' "$VERSI" "$baru" | sort -V | tail -n1)" != "$VERSI" ] || return
  kepala
  info "Update tersedia: $VERSI ke $baru"
  echo
  awk -v v="## $VERSI" '$0 == v { exit } { sub(/^## /, ""); print }' <<<"$isi" | head -n 20
  echo
  menu "" "Update" "Nanti" || return
  [ "$PILIH" != Update ] || perbarui langsung
}

copot() {
  kepala
  info "Menghapus RepoKu dari Termux."
  echo "Repo hasil clone, login GitHub, dan paket tidak dihapus."
  gum confirm "Uninstall RepoKu?" --default=false --affirmative "Ya" --negative "Tidak" || return
  web_henti
  if rm -f "$PREFIX/bin/repoku" "$PREFIX/bin/rkweb" && rm -rf "$HOME/.cache/repoku" "${CATATAN%/*}"; then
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

web_status() {  # berhasil jika server background masih jalan; hasil di WEB_PID dan WEB_URL
  WEB_PID="" WEB_URL=""
  [ -f "$WEB_CATATAN" ] || return 1
  { read -r WEB_PID; read -r WEB_URL; } <"$WEB_CATATAN"
  [ -n "$WEB_PID" ] && kill -0 "$WEB_PID" 2>/dev/null &&
    curl -fs --max-time 2 -o /dev/null "${WEB_URL%%#*}" && return 0
  rm -f "$WEB_CATATAN"; return 1
}

web_henti() {
  web_status || return 0
  kill "$WEB_PID" 2>/dev/null; rm -f "$WEB_CATATAN"
}

web_ui() {
  local token kunci rc
  KE_MENU=""
  if web_status; then
    kepala
    info "Web UI berjalan di background"
    menu "" "Buka" "Hentikan" || { KE_MENU=1; return; }
    if [ "$PILIH" = Hentikan ]; then
      web_henti; ok "Web UI berhenti"; jeda
    else
      printf '\033[4;38;5;39m%s\033[0m\n' "$WEB_URL"
      termux-open-url "$WEB_URL" 2>/dev/null; jeda
    fi
    KE_MENU=1; return
  fi
  kunci=$(head -c 18 /dev/urandom | base64 | tr '+/' '-_')
  kepala
  if ! command -v python3 >/dev/null; then
    gum confirm "Web UI butuh Python. Pasang sekarang?" --affirmative "Ya" --negative "Tidak" || return
    pkg install -y python || { gagal "Gagal memasang Python"; jeda; return; }
  fi
  token=$(gh auth token -h github.com 2>/dev/null) || { gagal "Login dulu"; jeda; return; }
  trap : INT  # Ctrl+C menghentikan server saja
  mkdir -p "${WEB_CATATAN%/*}"
  WEB_CATATAN=$WEB_CATATAN GH_TOKEN=$token WEB_KEY=$kunci RK_VERSI=$VERSI RK_SKRIP=$0 python3 - <<'REPOKU_PY'
import os, re, sys, time, tty, termios, json, secrets, subprocess, threading, urllib.request, urllib.error, urllib.parse
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

TOKEN = os.environ["GH_TOKEN"]
KEY = os.environ["WEB_KEY"]

HTML = r'''<!doctype html><html lang="id"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover,interactive-widget=resizes-content"><title>RepoKu</title>
<style>
:root{color-scheme:light;--bg:#f2f2f7;--card:#fff;--fg:#000;--sub:#8a8a8e;--line:#3c3c4330;--blue:#0088ff;--red:#ff383c;--glass:#ffffffa6;--edge:#fff}
html[data-theme=dark]{color-scheme:dark;--bg:#000;--card:#1c1c1e;--fg:#fff;--sub:#98989f;--line:#54545880;--blue:#0091ff;--red:#ff4245;--glass:#2c2c2e99;--edge:#ffffff26}
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.3 -apple-system,system-ui,Roboto,sans-serif}
main{max-width:720px;margin:auto;padding:calc(env(safe-area-inset-top) + 82px) 16px 120px}
button,input,textarea{font:inherit;color:inherit;border:0;background:none}
button{cursor:pointer}
#path{display:flex;flex-wrap:wrap;align-items:center;margin:0 4px 8px;font-size:14px;color:var(--sub)}
#path button{padding:6px 2px;color:var(--blue);overflow-wrap:anywhere;text-align:left}#path b{color:var(--fg);overflow-wrap:anywhere;padding:6px 2px}#path span{padding:0 4px}
.glass{background:var(--glass);backdrop-filter:blur(20px) saturate(1.8);-webkit-backdrop-filter:blur(20px) saturate(1.8);box-shadow:inset 0 1px 1px var(--edge),0 8px 30px #0002;border-radius:99px}
header,footer{position:fixed;left:0;right:0;max-width:720px;margin:auto;padding:0 16px;display:flex;gap:10px;z-index:2}
header{top:calc(env(safe-area-inset-top) + 10px);left:12px;right:12px;max-width:696px;align-items:center;gap:4px;padding:8px;border-radius:99px;background:var(--glass);backdrop-filter:blur(20px) saturate(1.8);-webkit-backdrop-filter:blur(20px) saturate(1.8);box-shadow:inset 0 1px 1px var(--edge),0 8px 30px #0002}
header .ic{width:42px;height:42px;border-radius:50%;color:var(--blue);background:color-mix(in srgb,var(--blue) 14%,transparent)}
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
dialog p.log{white-space:pre-wrap;text-align:left}
dialog p{margin:8px 12px;text-align:center;color:var(--sub);font-size:14px;overflow-wrap:anywhere}
dialog h2{margin:12px 12px 4px;text-align:center;font-size:18px;overflow-wrap:anywhere}
dialog button,dialog input{display:block;width:100%;min-height:50px;padding:12px 18px;margin-top:8px;border-radius:99px;background:#7878802e}
dialog button{color:var(--blue);font-weight:600;background:color-mix(in srgb,var(--blue) 14%,transparent)}
dialog .go{background:var(--blue);color:#fff}dialog .bad{background:var(--red);color:#fff}dialog .batal{color:var(--red);background:color-mix(in srgb,var(--red) 14%,transparent)}
dialog.alert{margin:auto;max-width:320px;padding:14px}
dialog.alert{overflow:visible}#full>p.log{flex:1;overflow:auto;white-space:pre-wrap;padding:0 20px 90px;overflow-wrap:anywhere}
dialog .duo{display:flex;gap:8px}dialog .pilihan{flex:1;min-width:0;position:relative}dialog .pilihan button{padding:12px 8px}
dialog .opsi{position:absolute;left:0;right:0;top:calc(100% + 6px);z-index:5;border-radius:22px;background:var(--card);box-shadow:0 8px 30px #0005;overflow:hidden}dialog .opsi button{margin:0;border-radius:0;background:none}
.pair{display:flex;gap:8px;margin-top:8px}.pair button{flex:1;min-height:42px;padding:8px 12px;font-size:15px;white-space:nowrap}
#full{position:fixed;inset:0;z-index:3;display:flex;flex-direction:column;gap:10px;background:var(--bg);padding:calc(env(safe-area-inset-top) + 10px) 12px calc(env(safe-area-inset-bottom) + 10px)}
html:has(#full:not([hidden])){overflow:hidden}
.bar{display:flex;align-items:center;gap:8px;width:100%;max-width:696px;margin:0 auto}.bar b{flex:1;min-width:0;overflow:hidden;white-space:nowrap;text-overflow:ellipsis;padding-left:10px;min-height:44px;line-height:44px}
.bar:not(.bawah){padding:8px;border-radius:99px;background:var(--glass);box-shadow:inset 0 1px 1px var(--edge),0 8px 30px #0002}
#full .bar .pakai{margin-left:auto;height:44px;border-radius:50%;color:#24a148;background:color-mix(in srgb,#24a148 14%,transparent)}
.bar .ikon{width:44px;flex:none;padding:0;display:grid;place-items:center}.ikon svg{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:2.2;stroke-linecap:round;stroke-linejoin:round}
.bar button{min-height:44px;padding:0 14px;white-space:nowrap;border-radius:99px;font-weight:600;color:var(--blue);background:color-mix(in srgb,var(--blue) 14%,transparent)}
.bar .go{background:var(--blue);color:#fff}.bar .bad{background:var(--red);color:#fff}.bar .batal{color:var(--red);background:color-mix(in srgb,var(--red) 14%,transparent)}.bar.bawah button{flex:1}
.kode{flex:1;min-height:0;display:flex;background:var(--card);border-radius:20px;overflow:hidden;font:var(--fs,13px)/1.54 ui-monospace,monospace;-webkit-text-size-adjust:none;text-size-adjust:none}
.kode pre{margin:0;padding:10px 8px 60px;text-align:right;color:var(--sub);font:inherit;overflow:hidden;border-right:.5px solid var(--line);user-select:none}
.kode textarea{flex:1;min-width:0;padding:10px;font:inherit;white-space:pre;resize:none;outline:0;overscroll-behavior:contain}
.foto{flex:1;min-height:0;display:grid;grid-template:minmax(0,1fr)/minmax(0,1fr);place-items:center;color:var(--sub)}.foto img,.foto video{max-width:100%;max-height:100%}.foto audio{width:100%}
.intip{position:fixed;inset:0;z-index:1;display:flex;flex-direction:column;gap:10px;background:var(--bg);padding:calc(env(safe-area-inset-top) + 10px) 12px calc(env(safe-area-inset-bottom) + 10px)}
.md{flex:1;min-height:0;width:100%;border:0;border-radius:20px;background:var(--card)}
.riwayat{flex:1;overflow:auto;display:flex;flex-direction:column;gap:8px}.riwayat button{text-align:left;padding:12px 16px;border-radius:18px;background:var(--card);overflow-wrap:anywhere}.riwayat small{display:block;color:var(--sub)}
.row.dipilih{background:color-mix(in srgb,var(--blue) 18%,transparent)}.row .centang{width:24px;height:24px;flex:none;border-radius:50%;border:2px solid var(--line);margin-right:8px;display:grid;place-items:center;color:#fff;font-size:14px}.row.dipilih .centang{background:var(--blue);border-color:var(--blue)}
#seleksi{display:flex;flex-direction:column;gap:8px}#seleksi[hidden]{display:none}.bar .tengah{flex:1}
#seleksi .jumlah{align-self:center;padding:5px 14px;border-radius:99px;background:var(--card);box-shadow:0 2px 10px #0003;font-size:14px}
.tirai{position:fixed;inset:0;z-index:1;touch-action:none}
#seleksi .bar,.bar.dock{backdrop-filter:blur(20px) saturate(1.8);-webkit-backdrop-filter:blur(20px) saturate(1.8)}
.menu-pilih{position:relative;z-index:2;align-self:flex-end;width:min(220px,100%);margin-right:max(0px,calc(50% - 348px));display:flex;flex-direction:column;background:var(--card);border-radius:18px;box-shadow:0 8px 30px #0005;overflow:hidden}
.menu-pilih button{padding:14px 18px;text-align:left;color:var(--blue);font-weight:600}.menu-pilih button+button{border-top:.5px solid var(--line)}.menu-pilih .bad{color:var(--red)}
#seleksi{position:fixed;left:12px;right:12px;bottom:calc(env(safe-area-inset-bottom) + 14px);z-index:2}
.kode.desktop textarea{touch-action:pan-x pan-y}
.pop,.zoom{position:fixed;z-index:1;display:flex;background:var(--card);box-shadow:0 4px 18px #0005;border-radius:12px;overflow:hidden}
.pop button,.zoom button{padding:10px 12px;font-size:14px;white-space:nowrap}.pop button+button,.zoom button+button{border-left:.5px solid var(--line)}.pop .bad{color:var(--red)}
.zoom{right:20px;bottom:calc(env(safe-area-inset-bottom) + 90px)}.zoom button{min-width:44px}
:root{--e-bg:#fff;--e-fg:#000;--e-gut:#237893;--kw:#0000ff;--str:#a31515;--com:#008000;--num:#098658;--tag:#800000;--attr:#e50000;--fn:#795e26}
html[data-theme=dark]{--e-bg:#1e1e1e;--e-fg:#d4d4d4;--e-gut:#858585;--kw:#569cd6;--str:#ce9178;--com:#6a9955;--num:#b5cea8;--tag:#569cd6;--attr:#9cdcfe;--fn:#dcdcaa}
.kode{background:var(--e-bg);color:var(--e-fg)}.kode pre{color:var(--e-gut)}.kode textarea{color:var(--e-fg);background:none;tab-size:2}
.isi{position:relative;flex:1;min-width:0}.isi textarea,.kode .warna{position:absolute;inset:0;width:100%;height:100%;margin:0;padding:10px 10px 60px;border:0;font:inherit;letter-spacing:0;white-space:pre;tab-size:2}
.kode .warna{color:var(--e-fg);text-align:left;pointer-events:none}.isi.berwarna textarea{color:transparent;caret-color:var(--e-fg)}.isi textarea::selection{background:#3390ff55}
.warna i{font-style:normal}.warna .kw{color:var(--kw)}.warna .str{color:var(--str)}.warna .com{color:var(--com)}.warna .num{color:var(--num)}.warna .tag{color:var(--tag)}.warna .attr{color:var(--attr)}.warna .fn{color:var(--fn)}
.tombol-kode{display:flex;gap:6px;overflow-x:auto;flex:none}.tombol-kode button{flex:none;min-width:40px;height:40px;border-radius:10px;background:var(--card);font:16px ui-monospace,monospace}
.status{display:flex;justify-content:space-between;padding:0 8px;color:var(--sub);font-size:12px}
body:has(#seleksi:not([hidden])) #toast{bottom:150px}
.jelajah{flex:1;overflow:auto;background:var(--card);border-radius:26px;overscroll-behavior:contain}.jelajah .row.redup{opacity:.4}.jelajah .row>.panah{margin-left:auto;padding:0 10px;color:var(--sub);font-size:22px}
#full .jalur{display:flex;flex-wrap:wrap;align-items:center;font-size:14px;color:var(--sub);padding:0 6px}#full .jalur button{color:var(--blue);padding:6px 2px}#full .jalur b,#full .jalur span{padding:6px 3px;color:var(--fg)}
#full .jelajah .row .centang{position:relative;margin-left:auto}#full .jelajah .row .centang::before{content:"";position:absolute;inset:-12px}
.bar .petunjuk{flex:1;text-align:center;color:var(--sub);font-size:14px}
#atas{display:flex;align-items:center;gap:8px;margin:0 4px 8px}#atas>#path,#atas>#count{flex:1;min-width:0;margin:0}
.baris{display:flex;align-items:center;gap:8px;padding-right:6px}#full .baris .jalur{flex:1;min-width:0}
#lagi{padding:6px;color:var(--blue)}#lagi svg{width:22px;height:22px}
#atas>#path,#full .jalur{flex-wrap:nowrap;overflow-x:auto;scrollbar-width:none}
#path>*,#full .jalur>*{flex:none;white-space:nowrap}#atas>button,.baris>button{flex:none}
#urut,#full .urut{margin-left:auto;padding:6px 2px;font-size:14px;color:var(--blue);white-space:nowrap}
.menu-urut{position:fixed;z-index:3;width:170px;display:flex;flex-direction:column;background:var(--card);border-radius:18px;box-shadow:0 8px 30px #0005;overflow:hidden}
.menu-urut button{padding:12px 16px;text-align:left;font-size:15px;color:var(--blue)}.menu-urut button+button{border-top:.5px solid var(--line)}.menu-urut [aria-checked=true]{font-weight:700}
dialog .privat{background:#d97706;color:#fff}dialog .publik{background:#16803c;color:#fff}
.row .thumb{position:relative;width:38px;height:34px;flex:none;border-radius:8px;overflow:hidden;background:#7878801f}.thumb img{display:block;width:100%;height:100%;object-fit:cover}.grid .thumb{width:72px;height:64px}
.thumb.video::after{content:"\25B6\FE0E";position:absolute;inset:0;display:grid;place-items:center;color:#fff;font-size:14px;text-shadow:0 0 4px #000}
#toast{position:fixed;left:50%;translate:-50%;bottom:90px;padding:12px 20px;z-index:4;width:max-content;max-width:90%}
#toast{transition:opacity .25s,translate .3s}
#toast.ok{background:#1e8e3e;color:#fff}#toast.salah{background:#d93025;color:#fff}
#toast:empty{opacity:0;pointer-events:none;translate:-50% 16px}
.load::before{content:"";display:inline-block;width:15px;height:15px;margin-right:10px;vertical-align:-2px;border:2.5px solid var(--line);border-top-color:var(--blue);border-radius:50%;animation:spin .8s linear infinite}
.gkartu{display:flex;gap:14px;align-items:center;background:var(--card);border-radius:24px;padding:14px 16px}.gkartu div{min-width:0}.gkartu b{display:block;overflow-wrap:anywhere}.gkartu small{color:var(--sub)}
.gchip{width:46px;height:46px;flex:none;border-radius:16px;display:grid;place-items:center;color:var(--blue);background:color-mix(in srgb,var(--blue) 14%,transparent)}
.gsvg svg,.gchip svg,.gbtn svg,.gdot svg{width:24px;height:24px;fill:none;stroke:currentColor;stroke-width:2.2;stroke-linecap:round;stroke-linejoin:round}
.gen{flex:1;min-height:0;overflow:auto;display:flex;flex-direction:column;gap:12px;width:100%;max-width:696px;margin:0 auto;--w:var(--blue)}.gen.ok{--w:#24a148}.gen.salah{--w:var(--red)}.gen>*{flex:none}
.gpersen{font-size:34px;font-weight:700;text-align:right;color:var(--w);padding:0 4px}
.gjalur{height:10px;border-radius:9px;background:var(--line);overflow:hidden;margin:-6px 4px 0}
.gjalur i{display:block;height:100%;width:0;border-radius:9px;transition:width .8s;background:linear-gradient(100deg,var(--w) 40%,color-mix(in srgb,var(--w),#fff 55%) 50%,var(--w) 60%) 0/300% 100%;animation:shim 1.6s linear infinite}
.gtahap{background:var(--card);border-radius:24px;padding:8px 16px}
.glangkah{display:flex;align-items:center;gap:14px;height:42px;position:relative}.glangkah+.glangkah::before{content:"";position:absolute;left:12px;top:-9px;height:18px;width:2px;background:var(--line)}
.gdot{width:26px;height:26px;flex:none;border-radius:50%;border:2px solid var(--line);display:grid;place-items:center;color:#fff}.gdot svg{width:16px;height:16px;stroke-width:3}
.glangkah.tunggu{color:var(--sub)}.glangkah.aktif{font-weight:700}.aktif .gdot{border-color:color-mix(in srgb,var(--blue) 22%,transparent);border-top-color:var(--blue);animation:spin .8s linear infinite}
.selesai .gdot{background:#24a148;border-color:#24a148}.gagal .gdot{background:var(--red);border-color:var(--red)}
.gpesan{text-align:center;color:var(--sub);font-size:14px;padding:0 12px;white-space:pre-wrap;overflow-wrap:anywhere}.gen.salah .gpesan{text-align:left;color:var(--red);background:color-mix(in srgb,var(--red) 10%,transparent);border-radius:18px;padding:12px 16px}
.gbawah{display:flex;justify-content:space-between;width:100%;max-width:696px;margin:0 auto;padding:0 6px}
.gbtn{width:60px;height:60px;border-radius:50%;display:grid;place-items:center}.gbtn.tutup{color:var(--red);background:color-mix(in srgb,var(--red) 14%,transparent)}
.gbtn.unduh{color:var(--blue);background:color-mix(in srgb,var(--blue) 18%,transparent)}.gbtn.unduh.mati{color:var(--sub);background:var(--line)}
@keyframes spin{to{rotate:360deg}}
button{transition:scale .18s,background-color .25s}button:active{scale:.93}
.row{transition:background-color .2s,scale .18s}.row:active{scale:.98;background:var(--line)}
.enter .row,.enter .empty{animation:in .4s cubic-bezier(.2,.8,.3,1) backwards;animation-delay:calc(var(--n,0)*30ms)}
@keyframes in{from{opacity:0;transform:translateY(12px)}}
#path.enter,#count.enter{animation:in .35s backwards}
#reload.busy svg{animation:spin .8s linear infinite}
.sk{height:62px;margin:8px;border-radius:18px;grid-column:1/-1;background:linear-gradient(100deg,#7878801c 30%,#78788040 50%,#7878801c 70%) 0/300% 100%;animation:shim 1.3s linear infinite}
@keyframes shim{from{background-position:100% 0}to{background-position:0 0}}
#count{margin:0 4px 14px;color:var(--sub);font-size:15px}
#theme{position:relative}#theme svg{grid-area:1/1;transition:opacity .4s,transform .7s cubic-bezier(.2,.8,.2,1)}
#theme .moon,html[data-theme=dark] #theme .sun{opacity:0;transform:rotate(-90deg) scale(.5)}
html[data-theme=dark] #theme .moon{opacity:1;transform:none}
#pin{position:absolute;left:50%;top:50%;width:1px;height:1px;view-transition-name:theme-pin;pointer-events:none}
::view-transition-old(root),::view-transition-new(root){animation:none;mix-blend-mode:normal}
::view-transition-new(root){clip-path:circle(0 at 0 0)}
#akun{flex:1;min-width:0;display:flex;align-items:center;gap:10px;padding:0 4px}
#akun img{width:38px;height:38px;flex:none;border-radius:50%}
#akun div{min-width:0}
#akun b,#akun small{display:block;overflow:hidden;white-space:nowrap;text-overflow:ellipsis}
#akun b{font-size:16px}#akun small{display:flex;color:var(--sub);font-size:13px}
#akun small span{min-width:0;overflow:hidden;white-space:nowrap}#akun small span b{display:inline-block;font:inherit}
#akun small span.jalan b{animation:jalan var(--lama) linear infinite}#akun small span.jalan i{font-style:normal;padding-right:32px}
@keyframes jalan{to{transform:translateX(-50%)}}
@media(prefers-reduced-motion:reduce){#akun small span{overflow-x:auto}}#akun small i{flex:none;font-style:normal;white-space:pre}
html:has(dialog[open]){overflow:hidden;overscroll-behavior:none}
dialog,textarea{overscroll-behavior:contain}dialog::backdrop{touch-action:none}
@media(prefers-reduced-motion:reduce){*,*::before{animation:none!important;transition:none!important}}
</style></head><body>
<header><div id="akun"></div><button class="ic" id="reload" aria-label="Muat ulang"></button><button class="ic" id="theme" aria-label="Ganti mode terang atau gelap"></button><button class="ic" id="view" aria-label="Ganti tampilan"></button></header>
<main><div id="atas"><nav id="path" aria-label="Jalur folder" hidden></nav><p id="count"></p><button id="urut" aria-haspopup="menu"></button><button id="lagi" class="ic" aria-label="Aksi repo" hidden></button></div><div id="list"></div></main>
<footer><input class="glass" id="q" type="search" placeholder="Cari" aria-label="Cari"><button class="glass ic" id="add" aria-label="Tambah"></button></footer>
<div id="seleksi" hidden></div><div id="full" hidden></div><dialog class="glass" id="dlg"></dialog><div class="glass" id="toast" role="status"></div>
<script>
const $=id=>document.getElementById(id), key=location.hash.slice(1)||sessionStorage.k;
sessionStorage.k=key; history.replaceState(history.state||{base:1},'',location.pathname);
let repo=null, path='', items=[], grid=false, busy=false;
const ICON={repo:'<svg viewBox="0 0 38 34" aria-hidden="true"><path fill="#7c5ce0" d="M10 2h20a2 2 0 012 2v24a2 2 0 01-2 2H10a4 4 0 01-4-4V6a4 4 0 014-4z"/><path fill="#fff" d="M10 24h19v4H10a2 2 0 010-4z"/><path fill="#ffc83d" d="M13 2h6v13l-3-3-3 3z"/></svg>',
dir:'<svg viewBox="0 0 38 34"><path fill="#3fa9f5" d="M2 7a4 4 0 014-4h8l4 4h14a4 4 0 014 4v2H2z"/><rect x="2" y="10" width="34" height="22" rx="4" fill="#6cc4ff"/></svg>'};
// ikon per format: warna + tanda; format lain memakai nama ekstensinya
const JENIS={html:['#e44d26','HTML','htm'],css:['#1572b6','CSS','scss sass less'],js:['#e8b400','JS','mjs cjs'],ts:['#3178c6','TS'],
jsx:['#0fa3c7','JSX','tsx'],json:['#7b61c9','{ }'],md:['#34495e','MD','markdown'],py:['#2b6ca3','PY'],sh:['#2f8f46','>_','bash zsh'],
txt:['#7d8590','TXT','log'],yml:['#c2410c','YML','yaml toml ini conf env properties'],xml:['#0f766e','XML'],php:['#6e72b8','PHP'],
java:['#c96a12','JAVA','jar'],kt:['#8b3fd1','KT','kts gradle'],c:['#53679e','C','h'],cpp:['#00599c','C++','cc hpp'],go:['#0092b8','GO'],
rs:['#9c4a1f','RS'],sql:['#b83280','SQL','db sqlite'],csv:['#1d7a46','CSV','tsv xls xlsx'],doc:['#2b579a','DOC','docx'],
pdf:['#d32f2f','PDF'],apk:['#3a9d5d','APK'],git:['#e0533d','GIT','gitignore gitattributes gitmodules gitkeep'],
img:['#0d9488','<path d="M11 28l6-8 4 5 3-3 4 6z"/><circle cx="23" cy="17" r="2.5"/>','png jpg jpeg gif webp svg ico bmp'],
zip:['#8d6e3f','<path d="M17 13h4v3h-4zM19 16h4v3h-4zM17 19h4v3h-4zM19 22h4v3h-4z"/>','rar 7z tar gz xz'],
audio:['#d6336c','<path d="M17 25V15l10-2v10h-2v-7l-6 1.2V25z"/><circle cx="16.500" cy="25" r="3"/><circle cx="24.500" cy="23" r="3"/>','mp3 wav ogg m4a flac'],
video:['#6741d9','<path d="M15 14l12 8-12 8z"/>','mp4 mkv webm mov avi']};
const EXT={};
for(const [k,[,,lain]] of Object.entries(JENIS))for(const e of [k,...(lain?lain.split(' '):[])])EXT[e]=JENIS[k];
function fileIcon(name){
  const ext=name.includes('.')?name.split('.').pop().toLowerCase():'';
  const [warna,tanda]=EXT[ext]||['#8a8a8e',ext.replace(/[^a-z0-9]/g,'').slice(0,4).toUpperCase()];
  const isi=tanda.startsWith('<path')?'<g fill="#fff">'+tanda+'</g>':tanda?'<text x="19" y="26" text-anchor="middle" fill="#fff" font-family="sans-serif" font-weight="700" font-size="'+(tanda.length>3?7.5:tanda.length>2?9:11)+'">'+tanda.replace('>','&gt;')+'</text>':'<path stroke="#fff" stroke-width="2" d="M12 16h13M12 21h13M12 26h9"/>';
  return '<svg viewBox="0 0 38 34" aria-hidden="true"><path fill="'+warna+'" d="M9 1h14l8 8v21a3 3 0 01-3 3H9a3 3 0 01-3-3V4a3 3 0 013-3z"/><path fill="#fff" opacity=".45" d="M23 1l8 8h-6a2 2 0 01-2-2z"/>'+isi+'</svg>';
}
const PATH={chip:'<path d="M7 7h10v10H7zM10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4"/>',unduh:'<path d="M12 4v11M7 11l5 5 5-5M6 20h12"/>',simpan:'<path d="M5 4h11l3 3v13H5zM8 4v5h7V4M8 20v-6h8v6"/>',desktop:'<path d="M3 5h18v11H3zM9 20h6M12 16v4"/>',hp:'<path d="M7 3h10v18H7zM11 18h2"/>',salin:'<path d="M9 9h11v11H9zM5 15H4V4h11v1"/>',mata:'<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7-10-7-10-7z"/><circle cx="12" cy="12" r="3"/>',kode:'<path d="M8 7l-5 5 5 5M16 7l5 5-5 5"/>',pensil:'<path d="M4 20h4L19 9l-4-4L4 16zM13.500 6.500l4 4"/>',reload:'<path d="M20 12a8 8 0 1 1-2.340-5.660L20 8.700"/><path d="M20 4v4.700h-4.700"/>',
sun:'<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M2 12h2M20 12h2M4.900 4.900l1.400 1.400M17.700 17.700l1.400 1.400M4.900 19.100l1.400-1.400M17.700 6.300l1.400-1.400"/>',
moon:'<path d="M20 14.500A8.500 8.500 0 019.500 4a8.500 8.500 0 1010.500 10.500z"/>',
grid:'<path d="M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z"/>',list:'<path d="M9 6h11M9 12h11M9 18h11M4 6h.010M4 12h.010M4 18h.010"/>',
add:'<path d="M12 5v14M5 12h14"/>',cek:'<path d="M5 12.5l4.5 4.5L19 7.5"/>',pindah:'<path d="M3 5h6l2 3h10v11H3zM8 13.500h8M13 10.500l3 3-3 3"/>',x:'<path d="M6 6l12 12M18 6L6 18"/>',menu:'<path d="M4 6h16M4 12h16M4 18h16"/>',more:'<path stroke-width="3.500" d="M5 12h.010M12 12h.010M19 12h.010"/>'};
const icon=(e,n)=>e.innerHTML='<svg viewBox="0 0 24 24" aria-hidden="true">'+PATH[n]+'</svg>';
for(const [id,n] of [['reload','reload'],['view','grid'],['add','add']])icon($(id),n);
const el=(tag,text,cls)=>{const e=document.createElement(tag);e.textContent=text||'';if(cls)e.className=cls;return e};
const toast=(t,hasil)=>{
  if(/^[✓✗]/.test(t))hasil=t[0]=='✓';
  const e=$('toast'), wait=t.endsWith('…')||t.startsWith('Mengupload ');
  e.textContent=t; e.classList.toggle('load',wait); e.classList.toggle('ok',hasil===true); e.classList.toggle('salah',hasil===false); clearTimeout(toast.t);
  if(t&&!wait)toast.t=setTimeout(()=>e.textContent='',4000);
};
async function api(p,method='GET',body,raw){
  const r=await fetch('/gh/'+p,{method,body:body?JSON.stringify(body):undefined,headers:{'X-Key':key,Accept:raw===true?'application/vnd.github.raw+json':'application/vnd.github+json'}});
  if(!r.ok){const e=new Error((await r.json().catch(()=>({}))).message||'Gagal ('+r.status+')');e.status=r.status;throw e}
  return raw?r.blob():r.status==204?null:r.json();
}
const enc=p=>p.split('/').map(encodeURIComponent).join('/'), base=()=>'repos/'+repo.full_name, cur=n=>path?path+'/'+n:n;
const ref=()=>'?ref='+encodeURIComponent(repo.default_branch);
function jalur(){  // Repo / nama-repo / folder; ketuk untuk naik
  const N=$('path'); $('lagi').hidden=!repo; N.hidden=!repo; $('count').hidden=!!repo; N.replaceChildren(); if(!repo)return;
  const r=repo, bagian=path?path.split('/'):[];
  const semua=[['Repo',null,''],[r.name,r,''],...bagian.map((n,k)=>[n,r,bagian.slice(0,k+1).join('/')])];
  semua.forEach(([nama,ke,p],k)=>{
    if(k)N.append(el('span','/'));
    if(k==semua.length-1)return N.append(el('b',nama));
    const t=el('button',nama); t.onclick=()=>go(ke,p); N.append(t);
  });
  ujung(N);
}
let pilih=null;  // Set path saat mode pilih banyak
const menuPilih=()=>$('seleksi').querySelector('.menu-pilih');
function seleksi(buka){  // buka: tampilkan dropdown menu
  const S=$('seleksi'); S.hidden=!pilih; document.querySelector('footer').hidden=!!pilih; if(!pilih)return S.replaceChildren();
  const semua=items.length&&items.every(i=>pilih.has(i.path)), ada=fn=>()=>{seleksi();pilih.size?fn([...pilih]):toast('Belum ada yang dipilih')};
  const garis=ikon('menu','Menu',()=>seleksi(!menuPilih())); garis.setAttribute('aria-expanded',!!buka);
  const menu=el('div',0,'menu-pilih');
  menu.append(tombol('Unduh ZIP',ada(t=>zipPilihan(t,path.split('/').pop()||repo.name))),tombol('Pindah',ada(pilihTujuan)),tombol('Hapus',ada(hapusPilihan),'bad'));
  const silang=ikon('x','Batal',batalPilih); silang.classList.add('batal');
  S.replaceChildren(...(buka?[tirai(()=>seleksi())]:[]),el('span',pilih.size+' dipilih','jumlah'),...(buka?[menu]:[]),
    bar('atas',silang,
      tombol(semua?'Lepas semua':'Pilih semua',()=>{pilih=new Set(semua?[]:items.map(i=>i.path));seleksi();draw()},'tengah'),garis));
}
// lapisan bening di belakang dropdown: ketuk di luar hanya menutup, tidak tembus ke bawahnya
function tirai(tutupnya){const d=el('div',0,'tirai');d.onclick=tutupnya;d.oncontextmenu=e=>{e.preventDefault();tutupnya()};return d}
$('dlg').onclick=e=>{  // lembar pilihan (bukan konfirmasi): ketuk di luar menutup
  const d=$('dlg'), r=d.getBoundingClientRect();
  if(e.target===d&&!d.classList.contains('alert')&&(e.clientX<r.left||e.clientX>r.right||e.clientY<r.top||e.clientY>r.bottom))d.close();
};
const batalPilih=()=>{pilih=null;seleksi();draw()};
function hapusPilihan(){
  const t=[...pilih]; if(!t.length)return toast('Belum ada yang dipilih');
  const b=base(), br=repo.default_branch;
  ask('Hapus '+t.length+' item?','Folder dihapus beserta isinya. Semua dalam satu commit.','Hapus',()=>run('Menghapus',()=>commit(b,br,'Hapus '+t.length+' item',
    all=>all.filter(x=>x.type!='tree'&&t.some(p=>x.path==p||x.path.startsWith(p+'/'))).map(x=>({path:x.path,mode:x.mode,type:x.type,sha:null}))),'Terhapus'),'bad');
}
// urutan disimpan di cookie supaya tidak hilang saat nomor port berganti
const URUT={az:'A–Z',za:'Z–A',baru:'Terbaru',lama:'Terlama'};
let urut=(document.cookie.match(/(?:^|; )urut=(\w+)/)||[])[1]; if(!URUT[urut])urut='az';
function banding(fa,fb,na,nb,ta,tb){  // folder selalu di atas
  if(!fa!=!fb)return fa?-1:1;
  const nama=na.localeCompare(nb,undefined,{numeric:true});
  if(urut=='az'||urut=='za')return urut=='az'?nama:-nama;
  const w=(Date.parse(ta||0)||+ta||0)-(Date.parse(tb||0)||+tb||0);
  return (urut=='baru'?-w:w)||nama;
}
const urutWaktu=()=>urut=='baru'||urut=='lama';
function susun(a,b){
  const t=i=>repo?i.when:i.pushed_at||i.updated_at;
  return banding(repo&&a.type=='dir',repo&&b.type=='dir',a.name,b.name,t(a),t(b));
}
const teksUrut=()=>$('urut').textContent=URUT[urut]+' ▾';
const tutupUrut=()=>document.querySelectorAll('.menu-urut,body>.tirai').forEach(e=>e.remove());
function menuUrut(asal,ulang){
  const r=asal.getBoundingClientRect(), m=el('div',0,'menu-urut'), t=tirai(tutupUrut);
  t.style.zIndex=3; m.setAttribute('role','menu');
  for(const [k,nama] of Object.entries(URUT)){
    const x=tombol((k==urut?'✓ ':'')+nama,()=>{
      tutupUrut(); urut=k; document.cookie='urut='+k+';max-age=31536000;path=/;SameSite=Strict'; teksUrut();
      if(!$('reload').classList.contains('busy')&&items.length){items.sort(susun);draw(0,true)}
      if(ulang){asal.textContent=URUT[k]+' ▾';ulang()}
    });
    x.setAttribute('role','menuitemradio'); x.setAttribute('aria-checked',k==urut); m.append(x);
  }
  m.style.right=(document.documentElement.clientWidth-r.right)+'px'; m.style.top=(r.bottom+4)+'px';
  document.body.append(t,m);
}
$('urut').onclick=()=>menuUrut($('urut')); teksUrut();
icon($('lagi'),'more'); $('lagi').onclick=()=>repoActions(repo,true);
const ujung=n=>requestAnimationFrame(()=>n.scrollLeft=n.scrollWidth);  // tampilkan folder terakhir
function barisJalur(jalurNav,ulang){  // jalur di kiri, urutan di kanan
  const b=tombol(URUT[urut]+' ▾',()=>menuUrut(b,ulang),'urut'); b.setAttribute('aria-haspopup','menu');
  const d=el('div',0,'baris'); d.append(jalurNav,b); return d;
}
async function load(){
  pilih=null; seleksi();
  const at=[repo,path]; jalur();
  $('q').value=''; items=[]; animate($('path')); draw('Memuat…');
  try{
    let data=[];
    if(repo){try{data=await api(base()+'/contents/'+enc(path)+ref())}catch(e){if(e.status!=404||path)throw e}}
    else for(let n=1;;n++){const d=await api('user/repos?affiliation=owner&sort=updated&per_page=100&page='+n);data.push(...d);if(d.length<100)break}
    if(at[0]!==repo||at[1]!==path)return;
    if(repo){const ino=!path&&data.some(x=>x.type=='dir'&&x.name=='engine'); data=data.filter(x=>x.name!='.gitkeep'&&!(ino&&x.name=='.github'))}
    items=data.sort(susun);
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
  if(urutWaktu()&&at[0]===repo&&at[1]===path){items.sort(susun);draw()}  // semua waktu sudah ada
}
function count(shown){
  const q=$('q').value, c=(f)=>items.filter(f).length;
  if(q)return shown.length+' dari '+items.length+' cocok';
  if(!repo)return items.length+' repo, '+c(i=>i.private)+' privat, '+c(i=>!i.private)+' publik';
}
function animate(node){node.classList.remove('enter');void node.offsetWidth;node.classList.add('enter')}
// gambar: thumbnail dimuat saat terlihat, disimpan per sha
const MIME={png:'image/png',jpg:'image/jpeg',jpeg:'image/jpeg',gif:'image/gif',webp:'image/webp',svg:'image/svg+xml',bmp:'image/bmp',ico:'image/x-icon'};
const mime=n=>n.includes('.')?MIME[n.split('.').pop().toLowerCase()]:undefined;
const fotos=new Map(), tunggu=new WeakMap();
function foto(i){
  const k=i.sha+'/'+mime(i.name);
  if(!fotos.has(k)){
    const p=api(base()+'/contents/'+enc(i.path)+ref(),'GET',0,true).then(b=>URL.createObjectURL(new Blob([b],{type:mime(i.name)})));
    fotos.set(k,p); p.catch(()=>fotos.delete(k));
  }
  return fotos.get(k);
}
const AUDIO={mp3:'audio/mpeg',wav:'audio/wav',ogg:'audio/ogg',m4a:'audio/mp4',flac:'audio/flac'};
const amime=n=>n.includes('.')?AUDIO[n.split('.').pop().toLowerCase()]:undefined;
// thumbnail video diambil dari satu bingkai; gambar dan video diperkecil di canvas
const VIDEO={mp4:'video/mp4',webm:'video/webm',mov:'video/quicktime',mkv:'video/x-matroska'};
const vmime=n=>n.includes('.')?VIDEO[n.split('.').pop().toLowerCase()]:undefined;
async function kecilkan(blob,video){
  const url=URL.createObjectURL(blob), m=document.createElement(video?'video':'img');
  try{
    await new Promise((ok,no)=>{
      const batas=setTimeout(no,8000), siap=()=>{clearTimeout(batas);ok()};
      m.onerror=()=>{clearTimeout(batas);no()};
      if(video){
        m.muted=true; m.playsInline=true; m.preload='auto';
        m.onloadeddata=()=>{m.onloadeddata=null;m.onseeked=siap;m.currentTime=Math.min(1,(m.duration||2)/2)};
      }else m.onload=siap;
      m.src=url;
    });
    const w=m.videoWidth||m.naturalWidth||144, h=m.videoHeight||m.naturalHeight||128, c=document.createElement('canvas');
    c.width=144; c.height=128;
    const k=Math.max(144/w,128/h);
    c.getContext('2d').drawImage(m,(144-w*k)/2,(128-h*k)/2,w*k,h*k);
    return c.toDataURL('image/webp',.8);
  }finally{if(video){m.removeAttribute('src');m.load()}URL.revokeObjectURL(url)}
}
const mini=new Map(), antrean=[]; let jalan=0;  // paling banyak 2 thumbnail diproses sekaligus
function lanjut(){while(jalan<2&&antrean.length){jalan++;antrean.shift()().finally(()=>{jalan--;lanjut()})}}
const giliran=fn=>new Promise((ok,no)=>{antrean.push(()=>fn().then(ok,no));lanjut()});
const lihatan=new IntersectionObserver(list=>{for(const x of list)if(x.isIntersecting){
  const row=x.target, d=tunggu.get(row); lihatan.unobserve(row);
  if(!mini.has(d.kunci))mini.set(d.kunci,giliran(()=>d.ambil().then(
    b=>kecilkan(new Blob([b],{type:d.tipe}),d.video).catch(()=>null),  // format tidak didukung: tetap ikon
    e=>{mini.delete(d.kunci);throw e})));
  mini.get(d.kunci).then(url=>{
    const lama=row.querySelector('svg'); if(!url||!lama)return;
    const kotak=el('span','',d.video?'thumb video':'thumb'), img=el('img'); img.alt=''; img.draggable=false; img.src=url;
    kotak.append(img); lama.replaceWith(kotak);
  }).catch(()=>{});
}},{rootMargin:'100px'});
function pasangThumb(row,nama,ukuran,kunci,ambil,maksGambar,maksVideo){
  const v=vmime(nama), tipe=v||mime(nama);
  if(!tipe||ukuran>(v?maksVideo:maksGambar))return;
  tunggu.set(row,{kunci,tipe,video:!!v,ambil}); lihatan.observe(row);
}
const lepasThumb=kotak=>{for(const r of kotak.children)lihatan.unobserve(r)};
const blobRepo=(b,sha)=>api(b+'/git/blobs/'+sha,'GET',0,true);
function draw(msg,fresh){
  const L=$('list'), q=$('q').value.toLowerCase(), shown=items.filter(i=>i.name.toLowerCase().includes(q));
  lepasThumb(L); L.className=grid?'grid':''; L.replaceChildren(); if(fresh)animate(L);
  $('count').textContent=msg||repo?'':count(shown); $('reload').classList.toggle('busy',msg=='Memuat…');
  if(msg=='Memuat…'){for(let k=0;k<4;k++)L.append(el('div',0,'sk'));return}
  if(msg||!shown.length)return L.append(el('div',msg||(q?'Tidak ditemukan':'Kosong. Ketuk + untuk menambah.'),'empty'));
  let n=0;
  for(const i of shown){
    const row=el('div',0,'row'), dir=!repo||i.type=='dir', tx=el('div',i.name,'tx');
    row.tabIndex=0; row.innerHTML=!repo?(i.private?ICON.repo.replace('</svg>','<circle cx="29" cy="26" r="8" fill="#f59e0b"/><path fill="none" stroke="#fff" stroke-width="1.6" d="M26.500 25v-2a2.500 2.500 0 015 0v2"/><rect x="25" y="25" width="8" height="5.500" rx="1.2" fill="#fff"/></svg>'):ICON.repo):dir?ICON.dir:fileIcon(i.name); row.style.setProperty('--n',Math.min(n++,12));
    const sm=el('small',info(i)); labels.set(i,sm); tx.append(sm); row.append(tx);
    if(!dir){const b=base();pasangThumb(row,i.name,i.size,i.sha,
      ()=>mime(i.name)?foto(i).then(u=>fetch(u)).then(r=>r.blob()):blobRepo(b,i.sha),5e6,15e6)}
    const open=()=>{if(!repo)go(i,'');else if(dir)go(repo,i.path);else if(mime(i.name))lihat(i);else edit(i)};
    row.onclick=open;
    if(pilih){
      const ya=pilih.has(i.path); row.classList.toggle('dipilih',ya); row.append(el('span',ya?'✓':'','centang'));
      row.onclick=()=>{ya?pilih.delete(i.path):pilih.add(i.path);seleksi();draw()};
      row.onkeydown=e=>{if(e.key=='Enter')row.onclick()}; row.oncontextmenu=e=>e.preventDefault(); L.append(row); continue;
    }
    {
      const m=el('button','','more'); icon(m,'more'); m.setAttribute('aria-label','Opsi '+i.name);
      m.onclick=e=>{e.stopPropagation();(repo?actions:repoActions)(i)}; row.append(m);
      row.oncontextmenu=e=>{e.preventDefault();if(!repo)return repoActions(i);pilih=new Set([i.path]);navigator.vibrate?.(30);seleksi();draw()};
    }
    row.onkeydown=e=>{if(e.target!==row)return;if(e.key=='Enter')open();if(e.key=='Delete'||e.key=='Backspace'){e.preventDefault();repo?remove(i):deleteRepo(i)}};
    L.append(row);
  }
}
function popup(cls,nodes){
  const d=$('dlg'); d.className='glass '+cls; d.replaceChildren(...nodes); if(!d.open)d.showModal();
}
function button(text,fn,cls){const b=el('button',text,cls);b.onclick=()=>{$('dlg').close();fn()};return b}
const sheet=(title,list,...extra)=>popup('',[el('p',title),...extra,...list.map(a=>button(...a)),button('Batal',()=>{},'batal')]);
function ask(title,msg,label,fn,cls='go',...extra){
  const pair=el('div',0,'pair'); pair.append(button('Batal',()=>{},'batal'),button(label,fn,cls));
  popup('alert',[el('h2',title),el('p',msg),...extra,pair]);
}
function field(value,hint){const n=el('input');n.value=value;n.placeholder=hint;n.autocapitalize='off';n.spellcheck=false;return n}
async function run(label,fn,done){
  if(busy)return toast('Tunggu proses sebelumnya');
  busy=true; toast(label+'…');
  try{await fn();toast(done,true)}catch(e){toast(e.message,false)}
  busy=false; load();
}
function actions(i){
  const file=i.type!='dir';
  const isi=!file?[['Unduh ZIP',()=>zipPilihan([i.path],i.name)]]:[...(mime(i.name)?[['Buka',()=>lihat(i)]]:i.size<=1048576?[['Edit',()=>edit(i,true)]]:[]),['Unduh',()=>download(i)],['Riwayat',()=>riwayat(i)]];
  sheet(i.name,[...isi,['Ganti nama',()=>gantiNama(i)],['Pindah',()=>pilihTujuan([i.path])],['Hapus',()=>remove(i),'bad']]);
}
function geser(pasangan,pesan,label,selesai){  // pindahkan [dari, ke] dalam satu commit
  run(label,()=>commit(base(),repo.default_branch,pesan,all=>{
    const tree=[], dipakai=new Set();
    for(const [dari,ke] of pasangan){
      const bagian=ke.split('/');
      if(dipakai.has(ke)||all.some(x=>x.path==ke)||bagian.some((_,k)=>k&&all.some(x=>x.type!='tree'&&x.path==bagian.slice(0,k).join('/'))))throw new Error('Nama sudah dipakai di tujuan: '+ke);
      dipakai.add(ke);
      for(const x of all)if(x.type!='tree'&&(x.path==dari||x.path.startsWith(dari+'/')))
        tree.push({path:ke+x.path.slice(dari.length),mode:x.mode,type:x.type,sha:x.sha},{path:x.path,mode:x.mode,type:x.type,sha:null});
    }
    return tree;
  }),selesai);
}
function gantiNama(i){
  const n=field(i.name,'Nama baru'), induk=i.path.slice(0,i.path.length-i.name.length);
  ask('Ganti nama','','Ganti',()=>{
    const v=n.value.trim();
    if(v==i.name)return;
    if(!v||v.includes('/')||['.','..','.git'].includes(v))return toast('Nama tidak valid',false);
    geser([[i.path,induk+v]],'Ganti nama '+i.path,'Mengganti nama','Nama diganti');
  },'go',n);
}
const semuaIsi=async()=>{
  const d=await api(base()+'/git/trees/'+enc(repo.default_branch)+'?recursive=1');
  if(d.truncated)throw new Error('Repo terlalu besar, pakai menu Termux');
  return d.tree;
};
async function pilihTujuan(paths){  // penjelajah folder seperti file manager
  const punya=repo, asal=path;
  let semua;
  try{semua=await semuaIsi()}catch(e){return toast(e.message,false)}
  if(repo!==punya||path!==asal||full)return;
  const jalurNav=el('div',0,'jalur'), daftar=el('div',0,'jelajah'), bawah=el('div',0,'bar dock');
  const judul=paths.length>1?'Pindahkan '+paths.length+' item':'Pindahkan '+paths[0].split('/').pop();
  let di=asal;
  const gabung=n=>di?di+'/'+n:n, naik=()=>di.split('/').slice(0,-1).join('/');
  const buka=f=>{di=f;tampil();daftar.scrollTop=0};
  const br=punya.default_branch, b=base(), dicoba=new Set(), kunci=x=>b+'/'+br+'/'+x.path+'@'+x.sha;
  async function waktuPindah(list){  // waktu commit tiap item
    const antre=list.filter(x=>!times.has(kunci(x))&&!dicoba.has(kunci(x)));
    if(!antre.length)return;
    antre.forEach(x=>dicoba.add(kunci(x)));
    await Promise.all([1,2,3,4,5].map(async()=>{for(let x;(x=antre.shift())&&daftar.isConnected;){
      try{times.set(kunci(x),(await api(b+'/commits?per_page=1&sha='+encodeURIComponent(br)+'&path='+encodeURIComponent(x.path)))[0]?.commit.committer.date)}catch(e){}
    }}));
    if(daftar.isConnected)tampil();
  }
  const sini=()=>{
    if(di==asal)return toast('Item sudah ada di folder ini. Buka folder lain.',false);
    const ke=di;
    tutup(()=>geser(paths.map(p=>[p,(ke?ke+'/':'')+p.split('/').pop()]),'Pindah '+paths.length+' item ke '+(ke||'/'),'Memindahkan','Dipindahkan'));
  };
  const folderBaru=()=>{
    const n=field('','Nama folder');
    ask('Folder baru','Folder dibuat saat item dipindahkan ke dalamnya.','Buka',()=>{
      const v=n.value.trim();
      if(!v||v.includes('/')||['.','..','.git'].includes(v))return toast('Nama folder tidak valid',false);
      if(semua.some(x=>x.type!='tree'&&x.path==gabung(v)))return toast('Nama sudah dipakai file',false);
      buka(gabung(v));
    },'go',n);
  };
  function tampil(){
    const bagian=di?di.split('/'):[];
    jalurNav.replaceChildren();
    [[punya.name,''],...bagian.map((n,k)=>[n,bagian.slice(0,k+1).join('/')])].forEach(([n,f],k)=>{
      if(k)jalurNav.append(el('span','/'));
      jalurNav.append(f==di?el('b',n):tombol(n,()=>buka(f)));
    });
    ujung(jalurNav);
    const isi=semua.filter(x=>x.path.slice(0,x.path.lastIndexOf('/')+1)==(di?di+'/':''))
      .sort((a,c)=>banding(a.type=='tree',c.type=='tree',a.path.split('/').pop(),c.path.split('/').pop(),times.get(kunci(a)),times.get(kunci(c))));
    waktuPindah(isi);
    lepasThumb(daftar);
    daftar.replaceChildren(...isi.map(x=>{
      const n=x.path.split('/').pop(), folder=x.type=='tree', dipindah=paths.includes(x.path), row=el('div',0,'row'), tx=el('div',n,'tx');
      const w=times.get(kunci(x));
      tx.append(el('small',(folder?'Folder':size(x.size))+(w?', diubah '+lalu(w):'')));
      row.innerHTML=folder?ICON.dir:fileIcon(n); row.append(tx);
      if(!folder)pasangThumb(row,n,x.size,x.sha,()=>blobRepo(b,x.sha),5e6,15e6);
      if(dipindah)tx.append(el('small','Sedang dipindahkan'));
      if(folder&&!dipindah){row.tabIndex=0;row.append(el('span','›','panah'));row.onclick=()=>buka(x.path);row.onkeydown=e=>{if(e.key=='Enter')buka(x.path)}}
      else row.classList.add('redup');
      return row;
    }));
    if(!isi.length)daftar.append(el('div','Folder kosong','empty'));
    const silang=ikon('x','Batal',()=>tutup()), ok=ikon('pindah','Pindah ke sini',sini);
    silang.classList.add('batal'); ok.classList.add('go'); ok.style.opacity=di==asal?.45:1;
    bawah.replaceChildren(silang,tombol('Folder baru',folderBaru,'tengah'),ok);
  }
  layar(()=>false,bar('',el('b',judul)),barisJalur(jalurNav,tampil),daftar,bawah);
  full.naik=()=>{if(!di)return false;buka(naik());return true};  // tombol kembali HP naik satu folder
  tampil();
}
// pemilih file memori Internal, dibaca lewat server Termux
async function lokal(q,blob){
  const r=await fetch('/local/'+q,{headers:{'X-Key':key}});
  if(!r.ok)throw new Error((await r.json().catch(()=>({}))).message||'Gagal membaca memori ('+r.status+')');
  return blob?r.blob():r.json();
}
const alamat=p=>'p='+encodeURIComponent(p);
function pemilih(pakai){  // pakai(folder): mode pilih folder, tanpa upload
  const punya=repo, tujuan=path, b=repo&&base(), br=repo&&repo.default_branch;
  const jalurNav=el('div',0,'jalur'), daftar=el('div',0,'jelajah'), bawah=el('div',0,'bar dock');
  let di='', isi=[], centang=null, urut=0, pesan='';
  const penuh=n=>di?di+'/'+n:n;
  const ikut=p=>!!centang&&[...centang].some(x=>p.startsWith(x+'/'));  // sudah ikut folder tercentang
  const ubah=p=>{
    if(ikut(p))return toast('Sudah ikut folder yang dicentang');
    if(centang.has(p))centang.delete(p);
    else{for(const x of centang)if(x.startsWith(p+'/'))centang.delete(x);centang.add(p)}
    tampil();
  };
  let lapis=null, url=null;  // preview di atas pemilih, centang tidak hilang
  const tutupIntip=()=>{if(!lapis)return false;lapis.remove();lapis=null;if(url)URL.revokeObjectURL(url);url=null;return true};
  async function intip(x,p){
    const v=vmime(x.name), a=amime(x.name), tipe=v||a||mime(x.name);
    if(/\.pdf$/i.test(x.name))return toast('File ini tidak bisa dipreview',false);
    if(x.size>(v||a?5e7:tipe?25e6:1048576))return toast('File terlalu besar untuk preview',false);
    tutupIntip();
    const d=el('div',0,'intip'), kotak=el('div','Memuat…','foto');
    lapis=d; d.append(bar('',el('b',x.name),ikon('x','Tutup',tutupIntip)),kotak); $('full').append(d);
    try{
      const blob=await lokal('file?'+alamat(p),true);
      if(lapis!==d)return;
      if(tipe){
        url=URL.createObjectURL(new Blob([blob],{type:tipe}));
        const m=el(v?'video':a?'audio':'img'); m.controls=true; m.src=url;
        m.onerror=()=>kotak.textContent='File tidak bisa ditampilkan'; kotak.replaceChildren(m);
      }else{
        const t=el('textarea'); t.readOnly=true; t.wrap='off';
        t.value=await teks(blob).catch(()=>{throw new Error('File ini tidak bisa dipreview')});
        kotak.className='kode'; kotak.replaceChildren(t);
      }
    }catch(e){if(lapis===d)kotak.textContent=e.message}
  }
  async function muat(folder){
    const no=++urut; di=folder; isi=[]; pesan='Memuat…'; tampil(); daftar.scrollTop=0;
    let hasil=[], galat='';
    try{hasil=await lokal('list?'+alamat(folder))}catch(e){galat=e.message}
    if(no!==urut)return;
    isi=hasil; pesan=galat; tampil();
  }
  function tampil(){
    const bagian=di?di.split('/'):[], atas=daftar.scrollTop;
    jalurNav.replaceChildren();
    [['Internal',''],...bagian.map((n,k)=>[n,bagian.slice(0,k+1).join('/')])].forEach(([n,f],k)=>{
      if(k)jalurNav.append(el('span','/'));
      jalurNav.append(f==di?el('b',n):tombol(n,()=>muat(f)));
    });
    ujung(jalurNav);
    lepasThumb(daftar);
    daftar.replaceChildren(...[...isi].sort((a,c)=>banding(a.dir,c.dir,a.name,c.name,a.t,c.t)).map(x=>{
      const p=penuh(x.name), row=el('div',0,'row'), tx=el('div',x.name,'tx');
      row.innerHTML=x.dir?ICON.dir:fileIcon(x.name); tx.append(el('small',(x.dir?'Folder':size(x.size))+', diubah '+lalu(x.t))); row.append(tx); row.tabIndex=0;
      if(!x.dir)pasangThumb(row,x.name,x.size,'L/'+p+'/'+x.t+'/'+x.size,()=>lokal('file?'+alamat(p),true),25e6,50e6);
      const buka=()=>x.dir?muat(p):pakai?null:centang?ubah(p):kirim([p]);
      if(pakai&&!x.dir)row.classList.add('redup');
      row.onclick=e=>!x.dir&&e.target.closest('svg,.thumb')?intip(x,p):buka(); row.onkeydown=e=>{if(e.key=='Enter')buka()};
      row.oncontextmenu=e=>{e.preventDefault();if(centang||pakai)return;centang=new Set([p]);navigator.vibrate?.(30);tampil()};
      if(centang){
        const ya=centang.has(p)||ikut(p), c=el('span',ya?'✓':'','centang');
        row.classList.toggle('dipilih',ya); c.setAttribute('role','checkbox'); c.setAttribute('aria-checked',ya); c.setAttribute('aria-label','Pilih '+x.name);
        c.onclick=e=>{e.stopPropagation();ubah(p)}; row.append(c);
      }else if(x.dir)row.append(el('span','›','panah'));
      return row;
    }));
    if(!isi.length)daftar.append(el('div',pesan||'Folder kosong','empty'));
    daftar.scrollTop=atas;
    const silang=ikon('x','Batal',()=>{if(!centang)return tutup();centang=null;tampil()}); silang.classList.add('batal');
    if(pakai){const ya=ikon('cek','Pakai folder ini',()=>tutup(()=>pakai(di))); ya.classList.add('pakai'); return bawah.replaceChildren(silang,ya)}
    if(!centang)return bawah.replaceChildren(silang,el('span','Tekan lama untuk memilih','petunjuk'));
    const disini=isi.map(x=>penuh(x.name)), semua=disini.length&&disini.every(p=>centang.has(p)||ikut(p));
    const kirimPilihan=tombol('Upload ('+centang.size+')',()=>centang.size?kirim([...centang]):toast('Belum ada yang dipilih'),'go');
    bawah.replaceChildren(silang,tombol(semua?'Lepas semua':'Pilih semua',()=>{
      for(const p of disini){
        if(ikut(p))continue;
        if(semua)centang.delete(p);
        else{for(const x of centang)if(x.startsWith(p+'/'))centang.delete(x);centang.add(p)}
      }
      tampil();
    },'tengah'),kirimPilihan);
  }
  async function kirim(dipilih){
    const nama=dipilih.map(p=>p.split('/').pop());
    if(new Set(nama).size<nama.length)return toast('Ada nama kembar di pilihan, lepas salah satu',false);
    if(busy)return toast('Tunggu proses sebelumnya');
    let files, pohon;
    toast('Memeriksa file…');
    try{files=await lokal('walk?'+dipilih.map(alamat).join('&'));pohon=await semuaIsi()}catch(e){return toast(e.message,false)}
    if(!daftar.isConnected||repo!==punya)return;
    if(!files.length)return toast('Tidak ada file untuk diupload');
    toast('');
    const lama=new Map(pohon.map(t=>[t.path,t])), ke=f=>(tujuan?tujuan+'/':'')+f.ke;
    for(const f of files){
      const p=ke(f), s=p.split('/');
      if(lama.get(p)?.type=='tree'||s.some((_,k)=>k&&lama.get(s.slice(0,k).join('/'))?.type=='blob'))return toast('Bentrok file dan folder: '+p,false);
    }
    const timpa=files.filter(f=>lama.has(ke(f))).length, sembunyi=files.filter(f=>('/'+f.ke).includes('/.')).length;
    const rahasia=files.filter(f=>/(^|\/)\.env(\.(?!(example|sample)$)[^\/]*)?$/.test(f.ke)).map(f=>f.ke);
    const info=['Ke '+punya.name+(tujuan?'/'+tujuan:'')+'.'];
    if(sembunyi)info.push(sembunyi+' file tersembunyi ikut.');
    if(timpa)info.push(timpa+' file akan tertimpa.');
    if(rahasia.length)info.push('Awas, berisi file rahasia: '+rahasia.join(', ')+(punya.private?'.':'. Repo ini PUBLIK.'));
    ask('Upload '+files.length+' file?',info.join(' '),timpa?'Timpa':'Upload',()=>tutup(()=>run('Mengupload',
      ()=>commit(b,br,'Upload '+(nama.length==1?nama[0]:nama.length+' item'),async all=>{
        const ada=new Map(all.map(t=>[t.path,t])), tree=[];
        for(const f of files){
          const p=ke(f); toast('Mengupload '+(tree.length+1)+'/'+files.length);
          const blob=await api(b+'/git/blobs','POST',{content:await b64(await lokal('file?'+alamat(f.src),true)),encoding:'base64'});
          tree.push({path:p,mode:ada.get(p)?.mode||'100644',type:'blob',sha:blob.sha});
        }
        return tree;
      }),'Terupload')),timpa||rahasia.length?'bad':'go');
  }
  layar(()=>false,bar('',el('b',pakai?'Pilih lokasi clone':'Upload ke '+(tujuan||repo.name))),barisJalur(jalurNav,tampil),daftar,bawah);
  full.naik=()=>{  // tombol kembali HP: tutup preview, naik folder, lalu keluar mode centang
    if(tutupIntip())return true;
    if(di){muat(di.split('/').slice(0,-1).join('/'));return true}
    if(centang){centang=null;tampil();return true}
    return false;
  };
  muat('');
}
// ZIP dibuat di browser, tanpa kompresi
const CRC=Array.from({length:256},(_,n)=>{for(let k=0;k<8;k++)n=n&1?0xedb88320^(n>>>1):n>>>1;return n>>>0});
function buatZip(files){
  const bagian=[], daftar=[]; let posisi=0, panjang=0;
  const rekam=(ukuran,isi)=>{const v=new DataView(new ArrayBuffer(ukuran));isi.forEach(([o,n,b])=>b==2?v.setUint16(o,n,true):v.setUint32(o,n,true));return v.buffer};
  for(const [nama,data] of files){
    const n=new TextEncoder().encode(nama);
    let c=0xffffffff; for(const x of data)c=CRC[(c^x)&255]^(c>>>8); c=(c^0xffffffff)>>>0;
    bagian.push(rekam(30,[[0,0x04034b50],[4,20,2],[6,0x800,2],[12,33,2],[14,c],[18,data.length],[22,data.length],[26,n.length,2]]),n,data);
    daftar.push(rekam(46,[[0,0x02014b50],[4,20,2],[6,20,2],[8,0x800,2],[14,33,2],[16,c],[20,data.length],[24,data.length],[28,n.length,2],[42,posisi]]),n);
    posisi+=30+n.length+data.length; panjang+=46+n.length;
  }
  return new Blob([...bagian,...daftar,rekam(22,[[0,0x06054b50],[8,files.length,2],[10,files.length,2],[12,panjang],[16,posisi]])],{type:'application/zip'});
}
async function zipPilihan(paths,nama){
  if(busy)return toast('Tunggu proses sebelumnya');
  const b=base(), induk=path?path+'/':'';
  busy=true; toast('Menyiapkan ZIP…');
  try{
    const files=(await semuaIsi()).filter(x=>x.type=='blob'&&paths.some(p=>x.path==p||x.path.startsWith(p+'/')));
    if(!files.length)throw new Error('Tidak ada file untuk diunduh');
    if(files.length>500||files.reduce((n,x)=>n+(x.size||0),0)>1e8)throw new Error('Maksimal 500 file dan 100 MB. Pakai Unduh ZIP di daftar repo.');
    const hasil=[], antre=files.map((x,k)=>[x,k]); let n=0;
    await Promise.all([1,2,3,4,5].map(async()=>{for(let a;a=antre.shift();){
      const d=await api(b+'/git/blobs/'+a[0].sha);
      hasil[a[1]]=[a[0].path.slice(induk.length),Uint8Array.from(atob(d.content.replace(/\n/g,'')),c=>c.charCodeAt(0))];
      toast('Mengunduh '+(++n)+'/'+files.length+'…');
    }}));
    const a=el('a');a.href=URL.createObjectURL(buatZip(hasil));a.download=nama+'.zip';a.click();toast('ZIP diunduh',true);
    if(pilih)batalPilih();
  }catch(e){toast(e.message,false)}
  busy=false;
}
async function unduhZip(r){
  toast('Menyiapkan ZIP…');
  try{const a=el('a');a.href=URL.createObjectURL(await api('repos/'+r.full_name+'/zipball/'+enc(r.default_branch),'GET',0,'blob'));a.download=r.name+'.zip';a.click();toast('ZIP diunduh',true)}catch(e){toast(e.message,false)}
}
async function download(i){
  try{const a=el('a');a.href=URL.createObjectURL(await api(base()+'/contents/'+enc(i.path)+ref(),'GET',0,true));a.download=i.name;a.click()}catch(e){toast(e.message,false)}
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
async function aksi(data){
  const r=await fetch('/aksi',{method:'POST',headers:{'X-Key':key},body:JSON.stringify(data)});
  const j=await r.json().catch(()=>({})); if(!r.ok)throw new Error(j.message||'Gagal ('+r.status+')');
  return j.teks;
}
async function jalankan(label,data){
  if(busy)return toast('Tunggu proses sebelumnya');
  busy=true; toast(label+'…');
  try{toast((await aksi(data)).split('\n').pop())}catch(e){toast(e.message,false)}
  busy=false; load();
}
async function periksa(data){  // daftar perubahan tanpa mengubah apa pun
  if(busy)return toast('Tunggu proses sebelumnya');
  busy=true; toast('Memeriksa…'); let t;
  try{t=await aksi(data)}catch(e){toast(e.message,false)}
  busy=false; if(t===undefined)return; toast('');
  const teks=t.split('\n').filter(x=>x[0]!='?').join('\n');
  if(/^\?(yakin|versi)$/m.test(t))return {teks,versi:/^\?versi$/m.test(t)};
  toast(teks.split('\n').pop());
}
async function commitHp(r){
  const data={aksi:'commit',repo:r.full_name}, h=await periksa(data); if(!h)return;
  const n=field('','Catatan (boleh kosong)');
  ask('Commit ke GitHub?',h.teks,'Commit',()=>jalankan('Mengirim',{...data,yakin:true,catatan:n.value.trim()}),'go',n);
  $('dlg').querySelector('p').className='log';
}
async function pullHp(r){
  const data={aksi:'pull',repo:r.full_name}, h=await periksa(data); if(!h)return;
  const tanya=versi=>{
    ask('Pull dari GitHub?',versi?'Bentrok memakai '+versi+'.':h.teks,'Pull',()=>jalankan('Mengambil',{...data,yakin:true,versi}));
    $('dlg').querySelector('p').className='log';
  };
  if(!h.versi)return tanya('');
  sheet('Pakai versi mana?',[['Versi HP',()=>tanya('Versi HP')],['Versi GitHub',()=>tanya('Versi GitHub')]],el('p',h.teks,'log'));
}
function cloneKeHp(r,hub){
  const lanjut=induk=>sheet('Hubungkan folder ini?',[['Ya, hubungkan',()=>yakin(induk,true)],['Tidak, salin file saja',()=>yakin(induk,false)]]);
  const yakin=(induk,hubung)=>ask('Clone '+r.name+'?','Ke Internal/'+(induk?induk+'/':'')+r.name+(hubung&&hub?'. Hubungan lama diganti: '+hub:''),'Clone',
    ()=>jalankan('Mengunduh repo',{aksi:'clone',repo:r.full_name,induk,hubung}));
  sheet('Lokasi clone',[['Internal/RepoKu (bawaan)',()=>lanjut('RepoKu')],['Pilih folder lain',()=>pemilih(lanjut)]]);
}
async function repoActions(r,dalam){  // dalam: dibuka dari dalam repo, hanya aksi folder HP
  let hub=''; try{hub=await aksi({aksi:'status',repo:r.full_name})}catch(e){}
  sheet(r.full_name,[['Clone ke HP',()=>cloneKeHp(r,hub)],['Generate BIN',()=>generate(r)],['Jadikan proyek Arduino',()=>pilihPapan(papan=>jalankan('Menyiapkan proyek',{aksi:'arduino',repo:r.full_name,papan}))],...(hub?[['Commit',()=>commitHp(r)],['Pull',()=>pullHp(r)]]:[]),...(dalam?[]:[['Unduh ZIP',()=>unduhZip(r)],['Ganti nama',()=>renameRepo(r)],[r.private?'Ubah ke publik':'Ubah ke privat',()=>visibility(r)],['Hapus repo',()=>deleteRepo(r),'bad']])],...(hub?[el('p','Terhubung: '+hub)]:[]));
}
const PAPAN={nodemcuv2:'NodeMCU',d1_mini:'Wemos D1 mini',generic:'ESP8266 generik'};
const pilihPapan=fn=>sheet('Pilih board',Object.entries(PAPAN).map(([k,n])=>[n,()=>fn(k)]));
const TAHAP=['Kirim permintaan','Antre di GitHub','Pasang board','Pasang library','Kompilasi','Simpan bin'];
const tidur=ms=>new Promise(r=>setTimeout(r,ms));
async function generate(r){
  if(busy)return toast('Tunggu proses sebelumnya');
  const R='repos/'+r.full_name; let ada=[];
  try{
    await api(R+'/actions/workflows/build.yml').catch(e=>{throw e.status==404?new Error('Jalankan Jadikan proyek Arduino dulu'):e});
    ada=(await api(R+'/contents/bin').catch(e=>{if(e.status==404)return[];throw e})).map(x=>x.name.startsWith(r.name+'-v')&&x.name.slice(r.name.length+1).match(/^(v\d+(\.\d+)*)\.bin$/)?.[1]).filter(Boolean);
  }catch(e){return toast(e.message,false)}
  ada.sort((a,b)=>a.localeCompare(b,undefined,{numeric:true}));
  const papan=await api(R+'/contents/engine/proyek.txt','GET',0,true).then(b=>b.text()).then(t=>t.match(/^board=.*:(\w+)/m)?.[1]).catch(()=>'');
  const akhir=ada.at(-1), baru=akhir?akhir.replace(/\d+$/,n=>+n+1):'v1.0';
  const n=field('','Kosong = '+baru);
  ask('Generate BIN',akhir?'Versi terakhir: '+akhir:'Belum ada bin.','Generate',()=>{
    let v=n.value.trim()||baru; if(v[0]!='v')v='v'+v;
    if(!/^v\d+(\.\d+)*$/.test(v))return toast('Versi seperti v1.2',false);
    if(ada.includes(v))return toast('Versi '+v+' sudah ada',false);
    setTimeout(()=>bangun(r,v,({nodemcuv2:'NodeMCU',d1_mini:'Wemos D1 mini'})[papan]||'ESP8266'),350);
  },'go',n);
}
async function bangun(r,v,papan){
  const R='repos/'+r.full_name, W=R+'/actions/workflows/build.yml', nama=r.name+'-'+v+'.bin';
  const BATAS=[0,5,10,45,55,90,99], KET=['Mengirim permintaan…','Menunggu giliran di GitHub…','Memasang paket board…','Memasang library…','Sedang mengompilasi program…','Menyimpan file bin…'];
  let batal=false, kini=0, id=0, persen=0, akhir='', buka=true;
  const mulai=Date.now(), isi=el('div',0,'gen'), waktu=el('small'), angka=el('div','0%','gpersen'), garis=el('div',0,'gjalur'), batang=el('i'), daftar=el('div',0,'gtahap'), pesan=el('div',0,'gpesan'), bawah=el('div',0,'gbawah');
  const kartu=el('div',0,'gkartu'), chip=el('span',0,'gchip'), judul=el('div'); icon(chip,'chip'); judul.append(el('b',nama),waktu); kartu.append(chip,judul);
  garis.append(batang); isi.append(angka,garis,daftar,pesan);
  const jam=()=>{const d=Math.floor((Date.now()-mulai)/1000);waktu.textContent=papan+' · '+String(d/60|0).padStart(2,'0')+':'+String(d%60).padStart(2,'0')};
  const maju=()=>{angka.textContent=Math.floor(persen)+'%';batang.style.width=persen+'%'};
  const gambar=()=>{
    daftar.replaceChildren(...TAHAP.map((t,k)=>{const s=k<kini?'selesai':k>kini||akhir=='ok'?'tunggu':akhir?'gagal':'aktif', p=el('div',0,'glangkah '+s), d=el('span',0,'gdot');
      if(s=='selesai'||s=='gagal')icon(d,s=='gagal'?'x':'cek'); p.append(d,el('span',t)); return p}));
    if(!akhir){persen=Math.max(persen,BATAS[kini]||0);pesan.textContent=batal?'Membatalkan…':KET[kini]||KET[5]} maju();
  };
  const detak=setInterval(()=>{jam();persen+=((BATAS[kini+1]||99)-persen)*.03;maju()},1000);
  const konfirmasi=()=>{const pair=el('div',0,'pair');pair.append(button('Lanjutkan',()=>{}),button('Batalkan',()=>{if(!akhir){batal=true;pesan.textContent='Membatalkan…'}},'bad'));popup('alert',[el('h2','Batalkan proses?'),el('p','Kompilasi di GitHub akan dihentikan.'),pair])};
  const unduh=async()=>{
    if(akhir!='ok')return toast(akhir?'Tidak ada file untuk diunduh':'Tunggu sampai selesai');
    try{toast('Mengunduh…');const a=el('a');a.href=URL.createObjectURL(await api(R+'/contents/bin/'+enc(nama)+'?ref='+encodeURIComponent(r.default_branch),'GET',0,true));a.download=nama;a.click();toast(nama+' diunduh',true)}catch(e){toast(e.message,false)}
  };
  const tbX=ikon('x','Batalkan atau tutup',()=>akhir?tutup(load):konfirmasi()), tbU=ikon('unduh','Unduh bin',unduh);
  tbX.className='gbtn tutup'; tbU.className='gbtn unduh mati'; bawah.append(tbX,tbU);
  layar(()=>false,kartu,isi,bawah); full.naik=()=>{konfirmasi();return true}; jam(); gambar();
  const selesai=(hasil,teks)=>{
    akhir=hasil; clearInterval(detak); jam(); if(hasil=='ok'){persen=100;kini=TAHAP.length;tbU.classList.remove('mati')}
    isi.classList.add(hasil); gambar(); pesan.textContent=teks;
    if(buka&&full){full.naik=null;full.lalu=load} if($('dlg').open)$('dlg').close();
  };
  try{
    const runs=async()=>(await api(W+'/runs?event=workflow_dispatch&per_page=5')).workflow_runs;
    const lama=Math.max(0,...(await runs()).map(x=>x.id));
    if(batal)return selesai('salah','Dibatalkan');
    await api(W+'/dispatches','POST',{ref:r.default_branch,inputs:{versi:v}});
    kini=1; gambar();
    let job, gagal=0;
    for(let i=0;;i++){
      await tidur(3000);
      try{
        if(!id){id=(await runs()).filter(x=>x.id>lama).at(-1)?.id||0; if(!id){if(i>20)throw new Error('Proses tidak muncul di GitHub');continue}}
        if(batal){
          try{await api(R+'/actions/runs/'+id+'/cancel','POST',{});return selesai('salah','Dibatalkan')}
          catch(e){if((await api(R+'/actions/runs/'+id)).status!='completed')throw e;batal=false}
        }
        const run=await api(R+'/actions/runs/'+id);
        job=(await api(R+'/actions/runs/'+id+'/jobs')).jobs[0]; gagal=0;
        for(const s of job?.steps||[]){const k=TAHAP.indexOf(s.name);if(k>0&&s.status!='queued'&&s.status!='pending'&&s.conclusion!='skipped')kini=Math.max(kini,s.conclusion=='success'?k+1:k)}
        gambar();
        if(run.status!='completed')continue;
        if(run.conclusion=='success')break;
        let an=job?(await api(R+'/check-runs/'+job.id+'/annotations').catch(()=>[])).filter(x=>x.annotation_level=='failure'):[];
        const jelas=an.filter(x=>!/^Process completed/.test(x.message)); if(jelas.length)an=jelas;
        kini=Math.min(kini,TAHAP.length-1);
        return selesai('salah',an.map(x=>(x.path&&x.path!='.github'?x.path+' baris '+x.start_line+':\n':'')+x.message).join('\n\n')||'Gagal ('+run.conclusion+')');
      }catch(e){if(++gagal>5||/tidak muncul/.test(e.message))throw e}
    }
    const info=await api(R+'/contents/bin/'+enc(nama)+'?ref='+encodeURIComponent(r.default_branch)).catch(()=>null);
    selesai('ok',(info?.size?'Ukuran '+Math.round(info.size/1024)+' KB · ':'')+'flash di alamat 0x0');
  }catch(e){kini=Math.min(kini,TAHAP.length-1);selesai('salah',e.message+(id?'\nProses di GitHub mungkin masih berjalan.':''))}
}
function renameRepo(r){
  const n=field(r.name,'Nama baru');
  ask('Ganti nama repo','Alamat clone dan GitHub Pages bisa berubah.','Ganti',()=>{
    const v=n.value.trim();
    if(!/^[A-Za-z0-9._-]+$/.test(v)||v=='.'||v=='..')return toast('Pakai huruf, angka, titik, - atau _',false);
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
    if(n.value!==r.name)return toast('Nama tidak cocok, batal',false);
    run('Menghapus repo',async()=>{try{await api('repos/'+r.full_name,'DELETE')}catch(e){
      if(e.status==403)throw new Error('Belum ada izin. Hapus sekali lewat menu Termux, lalu buka Web UI lagi.');throw e}},'Repo dihapus');
  },'bad',n);
}
const b64=blob=>new Promise((ok,no)=>{const r=new FileReader();r.onload=()=>ok(r.result.split(',')[1]||'');r.onerror=no;r.readAsDataURL(blob)});
const target=()=>({b:base(),br:repo.default_branch});
const put=async(t,p,blob,sha,msg)=>api(t.b+'/contents/'+enc(p),'PUT',{message:msg,content:await b64(blob),sha,branch:t.br});
let full=null;  // layar penuh yang terbuka; tombol kembali HP menutupnya
const posisi=()=>({repo,path,full:1});
function layar(kotor,...isi){
  const F=$('full'); F.replaceChildren(...isi); F.hidden=false;
  full={kotor}; history.pushState(posisi(),'');
}
function tombol(text,fn,cls){const b=el('button',text,cls);b.onclick=fn;return b}
function bar(cls,...isi){const d=el('div',0,'bar '+cls);d.append(...isi);return d}
const tutup=lalu=>{if(!full)return;full.lalu=lalu;full.naik=null;history.back()};
function lihat(i){
  const kotak=el('div','Memuat…','foto'), punya=repo;
  kotak.oncontextmenu=e=>e.preventDefault();
  layar(()=>false,bar('',el('b',i.name)),kotak,
    bar('bawah',tombol('Unduh',()=>download(i)),tombol('Hapus',()=>tutup(()=>remove(i)),'bad')));
  foto(i).then(url=>{if(repo!==punya)return;const img=el('img');img.alt=i.name;img.src=url;img.onerror=()=>kotak.textContent='Gambar tidak bisa ditampilkan';kotak.replaceChildren(img)})
    .catch(e=>kotak.textContent=e.message);
}
const ikon=(n,label,fn)=>{const b=tombol('',fn,'ikon');icon(b,n);b.setAttribute('aria-label',label);return b};
const teks=async blob=>{const t=new TextDecoder('utf-8',{fatal:true,ignoreBOM:true}).decode(await blob.arrayBuffer());if(t.includes('\0'))throw 0;return t};
function newFile(){
  const n=field('','nama-file.txt'), dir=path;
  ask('File baru','','Buat',()=>{
    const v=n.value.trim();
    if(!v||v.includes('/')||['.','..','.git'].includes(v))return toast('Nama file tidak valid',false);
    if(items.some(i=>i.name==v))return toast('Nama sudah dipakai',false);
    edit({name:v,path:dir?dir+'/'+v:v,size:0,baru:true},true);
  },'go',n);
}
// pewarna sintaks sederhana, tanpa pustaka luar
const esc=t=>t.replace(/&/g,'&amp;').replace(/\x3c/g,'&lt;');
function token(src,aturan){
  const re=new RegExp(aturan.map(a=>'('+a[1].source+')').join('|'),'gm'); let out='',akhir=0,m;
  while((m=re.exec(src))){
    if(!m[0]){re.lastIndex++;continue}
    const k=m.slice(1).findIndex(x=>x!==undefined), c=aturan[k][0];
    out+=esc(src.slice(akhir,m.index))+(typeof c=='function'?c(m[0]):'<i class="'+c+'">'+esc(m[0])+'</i>'); akhir=re.lastIndex;
  }
  return out+esc(src.slice(akhir));
}
const STR=/"(?:\\.|[^"\\\n])*"?|'(?:\\.|[^'\\\n])*'?/, NUM=/\b(?:0x[\da-fA-F]+|\d+(?:\.\d+)?)\b/;
const KATA=/\b(?:abstract|and|as|async|await|break|case|catch|class|const|continue|crate|def|default|defer|del|do|done|echo|elif|else|enum|esac|except|export|extends|false|False|fi|final|finally|fn|for|from|fun|func|function|if|impl|implements|import|in|instanceof|interface|is|lambda|let|local|match|mod|mut|new|nil|None|not|null|or|override|package|pass|private|protected|pub|public|raise|return|static|struct|super|switch|then|this|throw|true|True|try|type|typeof|use|val|var|void|when|while|with|yield|int|float|double|char|bool|boolean|string)\b/;
const C=[['com',/\/\*[\s\S]*?(?:\*\/|$)|\/\/.*/],['str',/`(?:\\[\s\S]|[^`\\])*`?/],['str',STR],['kw',KATA],['num',NUM],['fn',/\b[A-Za-z_$][\w$]*(?=\()/]];
const PAGAR=[['com',/(?:^|\s)#.*/],['str',/"""[\s\S]*?(?:"""|$)/],['str',STR],['attr',/^[ \t-]*[\w.-]+(?=\s*[:=](?:\s|$))/],['kw',KATA],['num',NUM],['fn',/\b[A-Za-z_]\w*(?=\()/]];
const CSS=[['com',/\/\*[\s\S]*?(?:\*\/|$)/],['str',STR],['attr',/[\w-]+(?=\s*:[^{}\n]*(?:;|\}|$))/],['num',/#[\da-fA-F]{3,8}\b|-?\b\d+(?:\.\d+)?(?:px|em|rem|%|vh|vw|s|ms|deg)?/],['tag',/[^{}\s;:,()][^{};]*(?=\{)/],['kw',/@[\w-]+|!important/]];
const tagHtml=t=>token(t,[['tag',/^\x3c\/?[\w:-]+|\/?>$/],['str',/"[^"]*"?|'[^']*'?/],['attr',/[\w:@.-]+(?=\s*=)/]]);
const MARKUP=[['com',/\x3c!--[\s\S]*?(?:-->|$)/],['kw',/\x3c![^>]*>/],[tagHtml,/\x3c\/?[A-Za-z](?:[^>"']|"[^"]*"|'[^']*')*>?/],['num',/&#?\w+;/]];
const MD=[['str',/^```[\s\S]*?(?:^```|(?![\s\S]))|`[^`\n]*`/],['kw',/^#{1,6} .*/],['com',/^>.*/],['num',/^[ \t]*(?:[-*+]|\d+\.) /],['fn',/\*\*[^*\n]+\*\*/],['attr',/\[[^\]\n]*\]\([^)\n]*\)/]];
function warnai(src,ext){
  if(/^(html?|xml|svg|vue)$/.test(ext))return src.split(/(\x3c(?:script|style)\b[^>]*>[\s\S]*?(?=\x3c\/(?:script|style)>))/i).map((b,k)=>{
    if(!(k%2))return token(b,MARKUP);
    const n=b.indexOf('>')+1; return tagHtml(b.slice(0,n))+token(b.slice(n),/^.style/i.test(b)?CSS:C);
  }).join('');
  if(/^(css|scss|less)$/.test(ext))return token(src,CSS);
  if(/^(m?js|cjs|jsx|tsx?|json|java|kts?|gradle|c|h|cpp|cc|hpp|go|rs|php|swift|dart)$/.test(ext))return token(src,C);
  if(/^(py|sh|bash|zsh|ya?ml|toml|ini|conf|env|properties|gitignore|rb)$/.test(ext))return token(src,PAGAR);
  if(/^(md|markdown)$/.test(ext))return token(src,MD);
  return null;
}
async function edit(i,dariMenu){  // dari daftar: preview; dari menu: langsung edit
  const gagal=()=>dariMenu?toast('File ini bukan teks, tidak bisa diedit',false):actions(i);
  if(i.size>1048576)return actions(i);
  const to=target(), view=path;
  let text='';
  if(!i.baru)try{text=await teks(await api(base()+'/contents/'+enc(i.path)+ref(),'GET',0,true))}catch(e){return gagal()}
  if(!repo||base()!==to.b||path!==view||full)return;
  const t=el('textarea'), no=el('pre'), kode=el('div',0,'kode'), isiKode=el('div',0,'isi'), warna=el('pre',0,'warna'), status=el('div',0,'status'), crlf=text.includes('\r\n');
  t.value=text; t.spellcheck=false; t.wrap='off'; t.autocapitalize='off'; t.setAttribute('autocorrect','off'); t.setAttribute('aria-label','Isi '+i.name);
  let awal=t.value, sha=i.sha, baru=i.baru;
  const nomor=()=>{no.textContent=t.value.split('\n').map((_,k)=>k+1).join('\n');no.scrollTop=t.scrollTop};
  isiKode.append(warna,t); kode.append(no,isiKode);
  const simpan=()=>{
    const isi=t.value;
    if(isi===awal&&!baru)return toast('Belum ada perubahan');
    run('Menyimpan',async()=>{
      const r=await put(to,i.path,new Blob([crlf?isi.replace(/\n/g,'\r\n'):isi]),sha,(baru?'Buat ':'Update ')+i.path);
      sha=r.content.sha; awal=isi; baru=false;
    },'Tersimpan');
  };
  const salin=async()=>{
    try{await navigator.clipboard.writeText(t.value)}catch(e){t.select();if(!document.execCommand('copy'))return toast('Gagal menyalin',false)}
    toast('Tersalin',true);
  };
  const ext=i.name.split('.').pop().toLowerCase(); let antre=0;
  const gulir=()=>{no.scrollTop=warna.scrollTop=t.scrollTop;warna.scrollLeft=t.scrollLeft};
  const posisiKursor=()=>{const b=t.value.slice(0,t.selectionStart).split('\n');status.replaceChildren(el('span','Baris '+b.length+', kolom '+(b[b.length-1].length+1)),el('span',ext.toUpperCase()+(crlf?'  CRLF':'  LF')))};
  const lukis=()=>{antre=0;const h=t.value.length<150000?warnai(t.value,ext):null;isiKode.classList.toggle('berwarna',h!==null);warna.innerHTML=h===null?'':h+' ';gulir()};
  const segar=()=>{nomor();posisiKursor();if(!antre)antre=requestAnimationFrame(lukis)};
  const sisip=(v,a,z)=>{  // lewat execCommand supaya bisa di-undo
    t.focus(); if(a!==undefined)t.setSelectionRange(a,z);
    if(!document.execCommand(v?'insertText':'delete',false,v)){t.setRangeText(v,t.selectionStart,t.selectionEnd,'end');segar()}
  };
  const ganti=(v,a,z)=>sisip(v,a,z);
  t.onkeyup=t.onclick=posisiKursor;
  t.onkeydown=e=>{
    if(t.readOnly)return;
    if(e.key=='Tab'){e.preventDefault();sisip('  ')}
    else if(e.key=='Enter'&&!e.isComposing){  // indentasi otomatis
      const baris=t.value.slice(0,t.selectionStart).split('\n').pop();
      e.preventDefault(); sisip('\n'+baris.match(/^[ \t]*/)[0]+(/[{[(]$/.test(baris)?'  ':''));
    }
  };
  const tombolKode=el('div',0,'tombol-kode');
  for(const [k,aksi,label] of [['↶',()=>{t.focus();document.execCommand('undo')},'Urungkan'],['↷',()=>{t.focus();document.execCommand('redo')},'Ulangi'],['⇥',()=>sisip('  '),'Tab'],
    ...[...'<>/{}()[];:="\'!#.-_'].map(c=>[c,()=>sisip(c),c])]){
    const x=tombol(k,aksi); x.setAttribute('aria-label',label); x.onpointerdown=v=>v.preventDefault(); tombolKode.append(x);  // keyboard tetap terbuka
  }
  const tema=ubah=>ikon(root.dataset.theme=='dark'?'sun':'moon','Mode gelap atau terang',()=>{setTheme(root.dataset.theme=='dark'?'light':'dark');ubah()});
  let pop=null, dibuka=0;
  const tutupPop=()=>{pop?.remove();pop=null;$('full').querySelector('.tirai')?.remove()};
  t.oncontextmenu=e=>{  // tekan lama saat mode edit: menu kecil di dekat jari
    if(t.readOnly)return;
    e.preventDefault(); tutupPop(); dibuka=Date.now();
    const item=(label,fn,cls)=>{const x=tombol(label,()=>{tutupPop();fn()},cls);x.onpointerdown=v=>v.preventDefault();return x};  // fokus dan seleksi tetap
    pop=el('div',0,'pop');
    pop.append(item('Pilih semua',()=>{t.focus();t.select()}),
      item('Salin',async()=>{const x=t.value.slice(t.selectionStart,t.selectionEnd)||t.value;try{await navigator.clipboard.writeText(x);toast('Tersalin',true)}catch(v){toast('Gagal menyalin',false)}}),
      item('Tempel',async()=>{const a=t.selectionStart,z=t.selectionEnd;try{ganti(await navigator.clipboard.readText(),a,z)}catch(v){toast('Izinkan akses papan klip di browser',false)}}),
      item('Kosongkan',()=>ask('Kosongkan isi?','File di GitHub baru berubah setelah Simpan.','Kosongkan',()=>ganti('',0,t.value.length),'bad'),'bad'));
    $('full').append(tirai(tutupPop),pop);
    const w=pop.offsetWidth, h=pop.offsetHeight;
    pop.style.left=Math.max(8,Math.min(e.clientX-w/2,innerWidth-w-8))+'px';
    pop.style.top=(e.clientY-h-16>8?e.clientY-h-16:e.clientY+24)+'px';
  };
  t.onpointerdown=tutupPop;
  t.oninput=()=>{tutupPop();segar()}; t.onscroll=()=>{if(Date.now()-dibuka>500)tutupPop();gulir()};
  // mode desktop: huruf diperkecil supaya baris panjang terlihat, bisa zoom
  let desktop=false, fs=8, jarak=0;
  const zoom=el('div',0,'zoom');
  const ukur=v=>{fs=Math.max(5,Math.min(24,v));kode.style.setProperty('--fs',desktop?fs+'px':'13px');gulir()};
  const kecil=tombol('−',()=>ukur(Math.round(fs)-1)), besar=tombol('+',()=>ukur(Math.round(fs)+1));
  kecil.setAttribute('aria-label','Perkecil'); besar.setAttribute('aria-label','Perbesar'); zoom.append(kecil,besar);
  const rentang=e=>Math.hypot(e.touches[0].clientX-e.touches[1].clientX,e.touches[0].clientY-e.touches[1].clientY);
  t.ontouchstart=e=>{if(e.touches.length==2){jarak=rentang(e);tutupPop()}};
  t.addEventListener('touchmove',e=>{
    if(!desktop||e.touches.length!=2||!jarak)return;
    e.preventDefault(); const d=rentang(e); ukur(fs*d/jarak); jarak=d;
  },{passive:false});
  const nama=()=>el('b',i.name), tSalin=()=>ikon('salin','Salin',salin);
  const modeEdit=()=>{
    t.readOnly=false; tutupPop(); kode.classList.toggle('desktop',desktop); ukur(fs);
    const mode=ikon(desktop?'hp':'desktop',desktop?'Mode biasa':'Mode desktop',()=>{desktop=!desktop;modeEdit();toast(desktop?'Mode desktop: cubit untuk zoom':'Mode biasa')});
    const s=ikon('simpan','Simpan',simpan); s.classList.add('go');
    $('full').replaceChildren(bar('',nama(),tema(modeEdit),mode,s),kode,status,tombolKode,...(desktop?[zoom]:[])); posisiKursor();
  };
  layar(()=>baru||t.value!==awal);
  segar();
  if(dariMenu)return modeEdit();
  t.readOnly=true;
  let isi=kode, rapi=false, md=null;
  const tampil=()=>$('full').replaceChildren(bar('',nama(),...(/\.(md|markdown)$/i.test(i.name)?[ikon(rapi?'kode':'mata',rapi?'Lihat kode':'Lihat rapi',balik)]:[]),tema(async()=>{if(md){md=null;if(rapi){md=await markdown(t.value,to.b.slice(6));isi=md}}tampil()}),tSalin(),ikon('pensil','Edit',modeEdit)),isi);
  const balik=async()=>{
    if(rapi){rapi=false;isi=kode;return tampil()}
    try{
      md=md||await markdown(t.value,to.b.slice(6));
      if(!t.readOnly||!kode.isConnected)return;
      rapi=true;isi=md;tampil();
    }catch(e){toast(e.message,false)}
  };
  tampil();
  if(/\.(md|markdown)$/i.test(i.name))balik();
}
async function markdown(sumber,repoNama){  // dirapikan GitHub, ditampilkan di bingkai tanpa skrip
  const html=await(await api('markdown','POST',{text:sumber,mode:'gfm',context:repoNama},'blob')).text();
  const c=getComputedStyle(root), v=n=>c.getPropertyValue(n), f=el('iframe',0,'md');
  f.setAttribute('sandbox','allow-popups allow-popups-to-escape-sandbox'); f.title='Preview';
  f.srcdoc='<meta charset="utf-8"><base target="_blank"><style>body{font:16px/1.55 system-ui,sans-serif;margin:16px;overflow-wrap:anywhere;color:'+v('--fg')+';background:'+v('--card')+'}a{color:'+v('--blue')+'}img{max-width:100%}pre{overflow:auto;padding:10px;border-radius:10px;background:#7878802e}code{font-size:13px}table{border-collapse:collapse;display:block;overflow:auto}td,th{border:1px solid '+v('--line')+';padding:4px 8px}</style>'+html;
  return f;
}
async function riwayat(i){
  const b=base(), br=repo.default_branch, punya=repo, kotak=el('div',0,'riwayat'), judul=el('b','Riwayat '+i.name);
  const masih=()=>repo===punya&&kotak.isConnected;
  kotak.append(el('div','Memuat…','empty')); layar(()=>false,bar('',judul),kotak);
  try{
    const list=await api(b+'/commits?per_page=30&sha='+encodeURIComponent(br)+'&path='+encodeURIComponent(i.path));
    if(!masih())return;
    kotak.replaceChildren(...list.map((c,k)=>{
      const x=tombol(c.commit.message.split('\n')[0],()=>versi(c,k));
      x.append(el('small',lalu(c.commit.committer.date)+(k?'':', versi sekarang'))); return x;
    }));
  }catch(e){kotak.textContent=e.message}
  async function versi(c,k){
    const alamat=b+'/contents/'+enc(i.path)+'?ref='+c.sha;
    try{
      const [meta,blob]=await Promise.all([api(alamat),api(alamat,'GET',0,true)]);
      if(!masih())return;
      let isi;
      if(mime(i.name)){isi=el('div',0,'foto');const img=el('img');img.src=URL.createObjectURL(new Blob([blob],{type:mime(i.name)}));isi.append(img)}
      else try{const t=el('textarea');t.value=await teks(blob);t.readOnly=true;t.wrap='off';isi=el('div',0,'kode');isi.append(t)}catch(e){isi=el('div','Isi tidak bisa ditampilkan','foto')}
      const pulih=()=>{
        if(meta.sha==i.sha)return toast('Sama dengan versi sekarang');
        ask('Pulihkan versi ini?','Isi '+i.name+' diganti dengan versi ini lewat commit baru.','Pulihkan',()=>tutup(()=>run('Memulihkan',()=>commit(b,br,'Pulihkan '+i.path,
          all=>[{path:i.path,mode:all.find(x=>x.path==i.path)?.mode||'100644',type:'blob',sha:meta.sha}]),'Dipulihkan')));
      };
      judul.textContent=i.name+', '+lalu(c.commit.committer.date);
      $('full').replaceChildren(bar('',judul,...(k?[tombol('Pulihkan',pulih,'go')]:[])),isi);
    }catch(e){toast(e.message,false)}
  }
}
addEventListener('beforeunload',e=>{if(full?.kotor())e.preventDefault()});
$('add').onclick=()=>!repo?newRepo():sheet('Tambah',[['File baru',newFile],['Upload',pemilih],['Folder baru',newFolder]]);
function dropdown(opsi,pilih){  // tombol dengan daftar pilihan sendiri
  const d=el('div',0,'pilihan'), daftar=el('div',0,'opsi'); let aktif=0;
  const b=tombol(opsi[0]+' ▾',()=>{
    const buka=daftar.hidden;
    d.parentNode.querySelectorAll('.opsi').forEach(x=>x.hidden=true);
    daftar.replaceChildren(...opsi.map((o,k)=>tombol((k==aktif?'✓ ':'')+o,()=>{aktif=k;b.textContent=o+' ▾';daftar.hidden=true;pilih(k)})));
    daftar.hidden=!buka;
  });
  daftar.hidden=true; d.append(b,daftar); return d;
}
for(const jenis of ['pointerdown','mousedown','click'])addEventListener(jenis,e=>{  // di luar dropdown: hanya menutup
  const buka=[...document.querySelectorAll('.opsi')].filter(x=>!x.hidden);
  if(!buka.length||buka.some(x=>x.contains(e.target)))return;
  e.preventDefault(); e.stopImmediatePropagation();
  if(jenis=='click')buka.forEach(x=>x.hidden=true);
},true);
function newRepo(){
  const n=field('','nama-repo'), duo=el('div',0,'duo');
  let priv=true, ino=false;
  duo.append(dropdown(['Privat','Publik'],k=>priv=!k), dropdown(['Biasa','Arduino'],k=>ino=!!k));
  ask('Repo baru','','Buat',()=>{
    const name=n.value.trim();
    if(!/^[A-Za-z0-9._-]+$/.test(name)||name=='.'||name=='..')return toast('Pakai huruf, angka, titik, - atau _',false);
    const buat=()=>api('user/repos','POST',{name,private:priv,auto_init:true});
    if(!ino)return run('Membuat repo',buat,'Repo dibuat');
    pilihPapan(async papan=>{
      if(busy)return toast('Tunggu proses sebelumnya');
      busy=true; toast('Membuat repo Arduino…');
      try{const r=await buat(); toast((await aksi({aksi:'arduino',repo:r.full_name,papan})).split('\n').pop())}catch(e){toast(e.message,false)}
      busy=false; load();
    });
  },'go',n,duo);
}
function newFolder(){
  const n=field('','Nama folder'), to=target(), dir=path;
  ask('Folder baru','','Buat',()=>{
    const v=n.value.trim(), p=(dir?dir+'/':'')+v;
    if(!v||v.includes('/')||['.','..','.git'].includes(v))return toast('Nama folder tidak valid',false);
    if(items.some(i=>i.name==v))return toast('Nama sudah dipakai',false);
    run('Membuat folder',()=>put(to,p+'/.gitkeep',new Blob([]),undefined,'Buat folder '+p),'Folder dibuat');
  },'go',n);
}
function go(r,p){repo=r;path=p;history.pushState({repo,path},'');load()}
addEventListener('pointerdown',()=>{if(history.state?.base)history.pushState({repo:null,path:''},'')},true);
addEventListener('popstate',e=>{
  if(document.querySelector('.menu-urut')){tutupUrut();history.pushState(full?posisi():{repo,path},'');return}
  if(full){
    if($('dlg').open){$('dlg').close();history.pushState(posisi(),'');return}
    if(full.naik?.()){history.pushState(posisi(),'');return}
    if(full.kotor()){
      history.pushState(posisi(),'');
      ask('Buang perubahan?','Perubahan belum disimpan.','Buang',()=>{full.kotor=()=>false;history.back()},'bad');
      return;
    }
    const f=full; full=null; $('full').hidden=true; $('full').replaceChildren(); f.lalu?.(); return;
  }
  if(pilih){history.pushState({repo,path},'');if($('dlg').open)$('dlg').close();else if(menuPilih())seleksi();else batalPilih();return}
  if($('dlg').open)$('dlg').close();
  if(e.state?.base)toast('Sudah di halaman utama');
  repo=e.state?.repo||null; path=e.state?.path||''; load();
});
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
function berjalan(kotak,isi){  // hanya kalau username tidak muat: dua salinan, berputar ke kiri
  kotak.classList.remove('jalan'); if(isi.children.length>1)isi.lastChild.remove();
  if(isi.scrollWidth<=kotak.clientWidth)return;
  isi.style.setProperty('--lama',Math.max(6,isi.scrollWidth/30)+'s');
  kotak.classList.add('jalan'); const dua=isi.firstChild.cloneNode(true); dua.setAttribute('aria-hidden','true'); isi.append(dua);
}
api('user').then(u=>{
  const img=el('img'), tx=el('div'); img.src=u.avatar_url; img.alt='';
  const sm=el('small'); const nama=el('span'), isi=el('b'); isi.append(el('i','@'+u.login)); nama.append(isi);
  sm.append(nama,el('i',' · __VERSI__'));
  tx.append(el('b',u.name||u.login),sm);
  $('akun').replaceChildren(img,tx);
  new ResizeObserver(()=>berjalan(nama,isi)).observe(nama);
}).catch(()=>{});
repo=history.state?.repo||null; path=history.state?.path||'';
load();
</script></body></html>'''

# memori Internal HP (perlu termux-setup-storage)
ROOT = os.path.realpath(os.path.expanduser("~/storage/shared"))

def lokal(rel):  # tolak path yang keluar dari Internal
    f = os.path.realpath(os.path.join(ROOT, rel))
    if f != ROOT and not f.startswith(ROOT + os.sep):
        raise ValueError("Lokasi tidak diizinkan")
    return f

def isi_folder(rel):
    with os.scandir(lokal(rel)) as it:
        ada = [e for e in it if e.name != ".git" and (e.is_dir(follow_symlinks=False) or e.is_file(follow_symlinks=False))]
    ada.sort(key=lambda e: (not e.is_dir(follow_symlinks=False), e.name.lower()))
    return [{"name": e.name, "dir": e.is_dir(follow_symlinks=False), "size": e.stat(follow_symlinks=False).st_size, "t": int(e.stat(follow_symlinks=False).st_mtime * 1000)} for e in ada]

def gagal_baca(e):
    raise e

def semua_file(pilihan):  # folder dibuka sampai ke dalam
    hasil = []
    def tambah(penuh, ke):
        if os.path.islink(penuh) or not os.path.isfile(penuh):
            return
        if os.path.getsize(penuh) > 25000000:
            raise ValueError("Lebih dari 25 MB: " + ke)
        hasil.append({"src": os.path.relpath(penuh, ROOT), "ke": ke})
        if len(hasil) > 500:
            raise ValueError("Maksimal 500 file sekali upload")
    for rel in pilihan:
        penuh, nama = lokal(rel), os.path.basename(rel)
        if penuh == ROOT or nama == ".git":
            raise ValueError("Pilihan tidak valid")
        if not os.path.isdir(penuh):
            tambah(penuh, nama)
            continue
        for d, sub, files in os.walk(penuh, onerror=gagal_baca):
            sub[:] = sorted(x for x in sub if x != ".git")
            for n in sorted(files):
                if n != ".git":
                    f = os.path.join(d, n)
                    tambah(f, nama + "/" + os.path.relpath(f, penuh))
    return hasil

SKRIP = os.environ["RK_SKRIP"]
kunci_aksi = threading.Lock()  # satu aksi git pada satu waktu

def jalankan_aksi(d):
    aksi, repo = d.get("aksi"), str(d.get("repo", ""))
    if aksi not in ("status", "commit", "pull", "clone", "arduino") or not re.fullmatch(r"[A-Za-z0-9-]+/[A-Za-z0-9._-]+", repo) or repo.split("/")[1] in (".", ".."):
        raise ValueError("Permintaan tidak valid")
    versi = d.get("versi")
    env = dict(os.environ, WEB_YAKIN="1" if d.get("yakin") else "", WEB_HUBUNG="1" if d.get("hubung") else "",
               WEB_CATATAN=str(d.get("catatan", "")), WEB_INDUK=str(d.get("induk", "")),
               WEB_PAPAN=d.get("papan") if d.get("papan") in ("nodemcuv2", "d1_mini", "generic") else "nodemcuv2",
               WEB_VERSI=versi if versi in ("Versi HP", "Versi GitHub") else "")
    with kunci_aksi:
        r = subprocess.run(["bash", SKRIP, "--aksi", aksi, repo], env=env, stdin=subprocess.DEVNULL,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
    return re.sub(r"\x1b\[[0-9;]*m", "", r.stdout).strip()

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def reply(self, code, body, kind="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def baca_lokal(self):
        u = urllib.parse.urlsplit(self.path)
        p = urllib.parse.parse_qs(u.query).get("p", [])
        try:
            if not os.path.isdir(ROOT):
                raise ValueError("Jalankan termux-setup-storage di Termux, lalu buka lagi Web UI")
            if u.path == "/local/list":
                return self.reply(200, json.dumps(isi_folder(p[0] if p else "")).encode())
            if u.path == "/local/walk":
                return self.reply(200, json.dumps(semua_file(p)).encode())
            if u.path == "/local/file" and p:
                with open(lokal(p[0]), "rb") as f:
                    return self.reply(200, f.read(), "application/octet-stream")
            return self.reply(404, b'{"message":"Tidak ditemukan"}')
        except PermissionError:
            pesan = "Android tidak mengizinkan folder ini dibaca"
        except ValueError as e:
            pesan = str(e)
        except OSError:
            pesan = "File atau folder tidak bisa dibaca"
        self.reply(400, json.dumps({"message": pesan}).encode())

    def handle_any(self):
        port = self.server.server_address[1]
        if self.headers.get("Host") not in (f"127.0.0.1:{port}", f"localhost:{port}"):
            return self.reply(403, b"{}")
        if self.path == "/" and self.command == "GET":
            return self.reply(200, HTML.replace("__VERSI__", os.environ["RK_VERSI"]).encode(), "text/html; charset=utf-8")
        key_ok = secrets.compare_digest(self.headers.get("X-Key", "").encode(), KEY.encode())
        if self.path == "/aksi":
            if self.command != "POST" or not key_ok:
                return self.reply(403, b'{"message":"Akses ditolak. Buka lagi dari menu Web UI."}')
            try:
                d = json.loads(self.rfile.read(int(self.headers.get("Content-Length") or 0)))
                return self.reply(200, json.dumps({"teks": jalankan_aksi(d)}).encode())
            except (ValueError, AttributeError, OSError):
                return self.reply(400, b'{"message":"Permintaan tidak valid"}')
        if self.path.startswith("/local/"):
            if self.command != "GET" or not key_ok:
                return self.reply(403, b'{"message":"Akses ditolak. Buka lagi dari menu Web UI."}')
            return self.baca_lokal()
        p = self.path[4:]
        route = p.split("?")[0]
        ok = self.path.startswith("/gh/") and ".." not in route and (
            (route == "user" and self.command == "GET") or (route == "markdown" and self.command == "POST") or (route == "user/repos" and self.command in ("GET", "POST")) or route.startswith("repos/"))
        if self.command == "DELETE" and "/contents/" not in route and not re.fullmatch(r"repos/[^/]+/[^/]+", route):
            ok = False
        if not ok or not key_ok:
            return self.reply(403, b'{"message":"Akses ditolak. Buka lagi dari menu Web UI."}')
        n = int(self.headers.get("Content-Length") or 0)
        req = urllib.request.Request("https://api.github.com/" + p, self.rfile.read(n) if n else None, method=self.command)
        (req.add_unredirected_header if "/zipball/" in route else req.add_header)("Authorization", "Bearer " + TOKEN)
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
    server = ThreadingHTTPServer(("127.0.0.1", 8765), H)
except OSError:
    server = ThreadingHTTPServer(("127.0.0.1", 0), H)
url = f"http://127.0.0.1:{server.server_address[1]}/#{KEY}"
print("Web UI aktif:")
print(f"\033[4;38;5;39m{url}\033[0m")
print("\033[1;38;5;46mEnter\033[0m buka lagi, \033[1;38;5;220mCtrl+B\033[0m background, \033[1;38;5;203mCtrl+C\033[0m berhenti")

def buka():
    os.system(f"termux-open-url '{url}' 2>/dev/null")

def proses(pid):  # (status, ppid, waktu mulai)
    with open(f"/proc/{pid}/stat") as f:
        d = f.read().rsplit(")", 1)[1].split()
    return d[0], int(d[1]), d[19]

def shell_sesi():  # shell sesi Termux: leluhur tepat di bawah aplikasi com.termux
    p = os.getpid()
    while True:
        induk = proses(p)[1]
        if induk <= 1:
            return p
        try:
            with open(f"/proc/{induk}/cmdline", "rb") as f:
                if f.read().startswith(b"com.termux"):
                    return p
            proses(induk)
        except OSError:
            return p
        p = induk

def awasi(pid, mulai):  # berhenti sendiri kalau sesi Termux sudah mati
    while True:
        try:
            status, _, m = proses(pid)
        except OSError:
            break
        if status == "Z" or m != mulai:
            break
        time.sleep(3)
    os._exit(0)

def tunggu_tombol():  # True jika Ctrl+B; stdin dipakai skrip ini, jadi baca dari terminal
    try:
        t = open("/dev/tty", "rb", buffering=0)
    except OSError:
        while True:
            time.sleep(3600)
    with t:
        lama = termios.tcgetattr(t)
        tty.setcbreak(t)
        try:
            while True:
                c = os.read(t.fileno(), 1)
                if c == b"\x02":
                    return True
                if c in (b"\r", b"\n"):
                    buka()
                if not c:
                    return False
        finally:
            termios.tcsetattr(t, termios.TCSADRAIN, lama)

def ke_background():
    sesi = shell_sesi()
    mulai = proses(sesi)[2]
    anak = os.fork()
    if anak:
        catatan = os.environ["WEB_CATATAN"]
        with open(os.open(catatan, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
            f.write(f"{anak}\n{url}\n")
        print("\nWeb UI pindah ke background")
        time.sleep(1)
        sys.stdout.flush()
        os._exit(10)
    os.setsid()
    kosong = os.open(os.devnull, os.O_RDWR)
    for n in (0, 1, 2):
        os.dup2(kosong, n)
    threading.Thread(target=awasi, args=(sesi, mulai), daemon=True).start()
    server.serve_forever()

buka()
layani = threading.Thread(target=server.serve_forever, daemon=True)
layani.start()
try:
    if tunggu_tombol():
        server.shutdown()
        layani.join()
        ke_background()
except KeyboardInterrupt:
    print("\nWeb UI berhenti")
server.server_close()
REPOKU_PY
  rc=$?
  trap - INT
  if [ "$rc" = 10 ]; then KE_MENU=1; return; fi
  jeda
}

utama() {
  local c pilih
  for c in git gh gum curl; do
    command -v "$c" >/dev/null || { echo "Jalankan: pkg install $c"; exit 1; }
  done
  ambil_nama
  [ "$1" != --web ] || { web_ui; [ -n "$KE_MENU" ] || exit; set --; }
  cek_update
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

if [ "$1" = --aksi ]; then web_aksi "$2" "$3"
elif [ "$(basename "$0")" = "repoku" ]; then utama "$@"; else pasang; fi
