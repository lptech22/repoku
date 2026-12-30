#!/data/data/com.termux/files/usr/bin/bash
# RepoKu by LP Tech
VERSI="v3.5"
URL="https://github.com/login/device"
SUMBER_UPDATE="https://raw.githubusercontent.com/lptech22/repoku/main/repoku.sh"
SUMBER_LOG="https://raw.githubusercontent.com/lptech22/repoku/main/CHANGELOG.md"
# git di RepoKu memakai login gh, tanpa mengubah pengaturan git pengguna
export GIT_TERMINAL_PROMPT=0 GIT_CONFIG_COUNT=2
export GIT_CONFIG_KEY_0=credential.https://github.com.helper GIT_CONFIG_VALUE_0=
export GIT_CONFIG_KEY_1=credential.https://github.com.helper GIT_CONFIG_VALUE_1='!gh auth git-credential'

web_cocok() { grep -qsF "<meta name=\"repoku-web\" content=\"$VERSI\">" "$1"; }  # file, versinya sama?
siap_web() {  # pasang web.html: dari folder skrip ini, atau unduh dari GitHub
  local tujuan="$PREFIX/share/repoku/web.html" asal; asal="$(dirname "$0")/web.html"
  mkdir -p "${tujuan%/*}" || return 1
  if web_cocok "$asal"; then cp "$asal" "$tujuan"; return; fi
  web_cocok "$tujuan" && return
  curl -fsSL --max-time 30 "${SUMBER_UPDATE%/*}/web.html" -o "$tujuan.tmp" && web_cocok "$tujuan.tmp" && mv "$tujuan.tmp" "$tujuan" && return
  rm -f "$tujuan.tmp"; return 1
}
pasang() {
  [ -n "$PREFIX" ] || { echo "Jalankan di Termux."; exit 1; }
  local p c log hijau=$'\e[38;5;114m✓\e[0m'
  log=$(mktemp) || exit 1
  clear
  printf '\e[1;38;5;39mMemasang RepoKu %s\e[0m\n\n' "$VERSI"
  for p in git gh gum nano curl python; do
    c=$p; [ "$p" != python ] || c=python3
    if ! type -P "$c" >/dev/null; then  # type -P: fungsi gum() tidak dihitung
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
  if siap_web; then echo "$hijau tampilan Web UI"
  else printf '\e[38;5;220m! web.html belum terpasang, dicoba lagi saat Web UI dibuka\e[0m\n'; fi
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
export GUM_INPUT_CURSOR_FOREGROUND=39 GUM_CONFIRM_SELECTED_BACKGROUND=39
kotak() { gum style --border rounded --border-foreground 39 --padding "0 2" "$@"; }
DI_ALT=""
TTY_LAMA=""
tanpa_gema() {  # perintah...; usapan layar mengirim banyak tombol panah sekaligus
  local rc
  TTY_LAMA=$(stty -g </dev/tty 2>/dev/null)
  stty -echo -icanon min 1 time 0 </dev/tty 2>/dev/null
  "$@"; rc=$?
  pulihkan_tty
  return $rc
}
pulihkan_tty() { [ -z "$TTY_LAMA" ] || stty "$TTY_LAMA" </dev/tty 2>/dev/null; TTY_LAMA=""; }
masuk_alt()  { DI_ALT=1; printf '\e[?1049h'; }
keluar_alt() { [ -n "$DI_ALT" ] || return 0; DI_ALT=""; stty echo </dev/tty 2>/dev/null; printf '\e[?25h\e[?1049l'; clear; }
pulang() { pulihkan_tty; keluar_alt; clear; exec "$0"; }  # ke halaman awal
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

lebar_layar() { local l; l=$(stty size 2>/dev/null </dev/tty | cut -d' ' -f2); [[ $l =~ ^[1-9][0-9]*$ ]] || l=40; echo "$l"; }
kop() {  # hijau (1 atau kosong), teks, tanda kanan (emoji), baris kedua
  local l dalam teks=$2 maks kanan=0 garis isi titik="🔴"
  [ -z "$1" ] || titik="🟢"
  [ -z "$3" ] || kanan=2
  l=$(lebar_layar); dalam=$((l - 4)); maks=$((dalam - 4 - kanan))
  ((${#teks} > maks)) && teks="${teks:0:maks-1}…"
  printf -v garis '%*s' $((l - 2)) ""; garis=${garis// /─}
  printf '\e[38;5;39m╭%s╮\e[0m\n' "$garis"
  printf -v isi '%*s' $((dalam - 3 - ${#teks} - kanan)) ""
  printf '\e[38;5;39m│\e[0m %s \e[1m%s\e[0m%s%s \e[38;5;39m│\e[0m\n' "$titik" "$teks" "$isi" "$3"
  if [ -n "$4" ]; then
    teks=$4; ((${#teks} > dalam)) && teks="…${teks: -(dalam - 1)}"
    printf -v isi '%*s' $((dalam - ${#teks})) ""
    printf '\e[38;5;39m│\e[0m \e[38;5;245m%s\e[0m%s \e[38;5;39m│\e[0m\n' "$teks" "$isi"
  fi
  printf '\e[38;5;39m╰%s╯\e[0m\n' "$garis"
}
kepala() { clear; kop_akun; }
kop_akun() {
  if sudah_login; then kop 1 "${NAMA:-Login (offline)} · RepoKu $VERSI"
  else kop "" "Belum login · RepoKu $VERSI"; fi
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
    panah=1 pilih_isi "$di" || return 1
    p=${ITEM[POS]}; terakhir=$p
    [ -z "$KIRI" ] || { di=$(dirname "$di"); tandai=(); continue; }
    if [ -n "$BUKA" ] && { [ -n "$mode" ] || [[ $p == */ ]]; }; then  # mode tandai: kanan hanya membuka folder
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
  ((lebar -= 6))  # tepi dan ikon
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
    local ikon="📄"; [[ $n != */ ]] || ikon="📁"
    NAMA_ISI+=("$n"); LABEL+=("$ikon $teks$baris$w")
    if [[ $n == */ ]]; then teks=$'\e[1;38;5;39m'$teks$'\e[0m'; fi
    TAMPIL+=("$ikon $teks$baris"$'\e[38;5;245m'"$w"$'\e[0m')
  done < <(grep '/$' <<<"$isi"; grep -v '/$' <<<"$isi")
}

# menu sendiri: baris di bawah kursor memakai warna kursor
gambar_kisi() {  # pakai kisi ("nomor|label|merah"), kolom, lebar_kisi; nomor urut ke bawah
  local n=${#kisi[@]} baris r c i w sisa garis nomor label merah teks isi warna
  baris=$(((n + kolom - 1) / kolom))
  w=$(((lebar_kisi - kolom - 1) / kolom))
  sisa=$((lebar_kisi - kolom - 1 - w * kolom))
  _garis() {  # kiri, tengah, kanan
    local c g s="$1"
    for ((c = 0; c < kolom; c++)); do
      printf -v g '%*s' $((w + (c < sisa ? 1 : 0))) ""; s+=${g// /─}
      ((c < kolom - 1)) && s+=$2
    done
    printf '\e[2K\e[38;5;39m%s%s\e[0m\n' "$s" "$3"
  }
  _garis ╭ ┬ ╮
  for ((r = 0; r < baris; r++)); do
    printf '\e[2K\e[38;5;39m│\e[0m'
    for ((c = 0; c < kolom; c++)); do
      i=$((c * baris + r)); nomor="" label="" merah=""
      ((i < n)) && IFS='|' read -r nomor label merah <<<"${kisi[i]}"
      teks=""; [ -z "$nomor" ] || teks=" $nomor $label"
      isi=$((w + (c < sisa ? 1 : 0))); teks=${teks:0:isi}
      printf -v garis '%*s' $((isi - ${#teks})) ""
      warna=39; [ -z "$merah" ] || warna=203
      if [ -n "$teks" ]; then
        printf '\e[1;38;5;%sm%s\e[0m' "$warna" "${teks:0:2}"
        [ -z "$merah" ] && warna=255
        printf '\e[38;5;%sm%s\e[0m' "$warna" "${teks:2}"
      fi
      printf '%s\e[38;5;39m│\e[0m' "$garis"
    done
    printf '\n'
  done
  _garis ╰ ┴ ╯
}

pilih_isi() { tanpa_gema _pilih_isi "$@"; }
_pilih_isi() {  # layar menu: tombol yang masuk (usapan) tidak boleh tercetak
  ((${#KISI[@]})) || { _pilih_isi "$@"; return; }
  local lama hasil
  lama=$(stty -g </dev/tty 2>/dev/null)
  stty -echo </dev/tty 2>/dev/null; printf '\e[?25l'
  _pilih_isi "$@"; hasil=$?
  printf '\e[?25h'; [ -z "$lama" ] || stty "$lama" </dev/tty 2>/dev/null
  return $hasil
}

gambar_panel() {  # pakai panel=(judul pilihan...), tanda, tinggi_panel, lebar_kisi; tanpa baris baru di akhir
  local judul=${panel[0]} o=("${panel[@]:1}") dalam=$((lebar_kisi - 4)) garis i r isi atas pakai=0 kiri
  ((${#judul} > dalam)) && judul="${judul:0:dalam-1}…"
  printf -v garis '%*s' $((lebar_kisi - 2)) ""; garis=${garis// /─}
  for i in "${o[@]}"; do ((pakai += ${#i} + 2)); done
  isi=$((tinggi_panel - 3)); atas=$(((isi - 2) / 2))
  printf '\e[2K\e[38;5;39m╭%s╮\e[0m\n' "$garis"
  for ((r = 0; r < isi; r++)); do
    printf '\e[2K\e[38;5;39m│\e[0m '
    if ((r == atas)); then
      kiri=$(((dalam - ${#judul}) / 2))
      printf '%*s\e[1;38;5;220m%s\e[0m%*s' "$kiri" "" "$judul" $((dalam - ${#judul} - kiri)) ""
    elif ((r == atas + 1)); then
      kiri=$(((dalam - pakai) / 2)); ((kiri < 0)) && kiri=0
      printf '%*s' "$kiri" ""
      for i in "${!o[@]}"; do
        if ((i == tanda)); then printf '\e[38;5;16;48;5;39m %s \e[0m' "${o[i]}"; else printf ' %s ' "${o[i]}"; fi
      done
      printf '%*s' $((dalam - pakai - kiri > 0 ? dalam - pakai - kiri : 0)) ""
    else printf '%*s' "$dalam" ""; fi
    printf ' \e[38;5;39m│\e[0m\n'
  done
  printf '\e[2K\e[38;5;39m╰%s╯\e[0m\n' "$garis"
  printf '\e[2K\e[38;5;245m%s\e[0m' "←→ pilih  Enter jalankan  Esc batal"
}

_pilih_isi() {  # judul; pakai LABEL dan TAMPIL; hasil: nomor di POS
  local n=${#LABEL[@]} tinggi=14 atas=0 i tombol SISA baris cadang=8 kaki=0 tinggi_kisi=0 lebar_kisi kolom=2 item
  local panel=("${PANEL[@]}") tanda=${PANEL_AWAL:-0} tinggi_panel; PANEL=()
  local kisi=("${KISI[@]}"); KISI=(); ANGKA=""   # KISI hanya berlaku untuk satu panggilan
  if ((${#kisi[@]})); then
    lebar_kisi=$(stty size 2>/dev/null </dev/tty | cut -d' ' -f2)
    [[ $lebar_kisi =~ ^[1-9][0-9]*$ ]] || lebar_kisi=40
    [ -n "$TIGA" ] && ((lebar_kisi >= 46)) && kolom=3
    tinggi_kisi=$(((${#kisi[@]} + kolom - 1) / kolom + 2))
    cadang=$((${CADANG:-6} + tinggi_kisi + 1))
  fi
  baris=$(stty size 2>/dev/null </dev/tty | cut -d' ' -f1)
  [[ $baris =~ ^[0-9]+$ ]] && ((baris - cadang < tinggi)) && tinggi=$((baris > cadang + 3 ? baris - cadang : 3))
  local tampil ukuran sisa_baca judul_baris=0
  ((n < tinggi)) && tinggi=$n
  ULANG=""
  if ((tinggi_kisi)); then  # daftar mengisi sisa layar, menu tetap di dasar
    ukuran=$(stty size 2>/dev/null </dev/tty)
    [ -z "$1" ] || judul_baris=1
    [[ $baris =~ ^[0-9]+$ ]] || baris=30
    tinggi=$((baris - ${CADANG:-3} - judul_baris - tinggi_kisi - kaki - 1))  # 1 baris cadangan
    ((tinggi < 3)) && tinggi=3
  fi
  tampil=$((n < tinggi ? n : tinggi))
  [ -z "$PETUNJUK" ] || kaki=1
  KIRI=""
  POS=${AWAL:-0}
  ((POS >= n)) && POS=$((n - 1))
  ((tinggi_kisi)) || [ -z "$1" ] || printf '\e[1;38;5;220m%s\e[0m\n' "$1"
  while true; do
    if ((tinggi_kisi)); then
      printf '\e[H\e[2K%s\n' "${KEPALA//$'\n'/$'\n\e[2K'}"
      [ -z "$1" ] || printf '\e[2K\e[1;38;5;220m%s\e[0m\n' "${1:0:lebar_kisi}"
    fi
    ((POS < atas)) && atas=$POS
    ((POS >= atas + tinggi)) && atas=$((POS - tinggi + 1))
    printf '\e[?7l'  # baris panjang dipotong, tidak turun baris
    for ((i = atas; i < atas + tampil; i++)); do
      if ((i == POS)); then printf '\e[38;5;16;48;5;39m  %s\e[K\e[0m\n' "${LABEL[i]}"
      else printf '  %s\e[K\n' "${TAMPIL[i]}"; fi
    done
    for ((i = tampil; i < tinggi; i++)); do printf '\e[2K\n'; done
    printf '\e[?7h'
    if ((${#panel[@]})); then tinggi_panel=$((tinggi_kisi + kaki)); gambar_panel
    else
    ((tinggi_kisi)) && gambar_kisi
    ((kaki)) && printf '\e[2K\e[38;5;245m%s\e[0m' "${PETUNJUK:0:$((lebar_kisi - 1))}"  # tanpa baris baru
    fi
    ((tinggi_kisi)) && printf '\e[J'
    if ((tinggi_kisi)); then  # gambar ulang jika ukuran layar berubah (keyboard, font)
      while true; do
        IFS= read -rsn1 -t 1 tombol </dev/tty; sisa_baca=$?
        ((sisa_baca > 128)) || break
        [ "$(stty size 2>/dev/null </dev/tty)" = "$ukuran" ] || { ULANG=1; return 0; }
      done
      ((sisa_baca == 0)) || return 1
    else
      IFS= read -rsn1 tombol </dev/tty || return 1
    fi
    if [[ $tombol == $'\e' ]]; then
      cek_home
      case "$SISA" in
        "") return 1 ;;                                   # Esc
        "[A"|OA) tombol=k ;;
        "[B"|OB) tombol=j ;;
        "[C"|OC) tombol=l ;;
        "[D"|OD) tombol=$'\x02' ;;                        # panah kiri
        "[3~") tombol=$'\x7f' ;;                        # Delete
      esac
    fi
    if ((${#panel[@]})); then  # kotak aksi aktif: daftar diam
      case "$tombol" in
        "") PANEL_POS=$tanda; return 0 ;;
        h|$'\x02') tanda=$(((tanda + ${#panel[@]} - 2) % (${#panel[@]} - 1))) ;;
        l) tanda=$(((tanda + 1) % (${#panel[@]} - 1))) ;;
      esac
      continue
    fi
    for item in "${kisi[@]}"; do  # angka langsung menjalankan menu
      [[ $tombol == "${item%%|*}" ]] && { ANGKA=$tombol; echo; return 0; }
    done
    case "$tombol" in
      "") ((kaki)) && echo; return 0 ;;                   # Enter
      k) POS=$(((POS - 1 + n) % n)) ;;
      j) POS=$(((POS + 1) % n)) ;;
      h|$'\x02') if [ -z "$tanpa_kiri" ]; then  # kiri = kembali
           KIRI=1; ((kaki)) && echo; [ -n "$panah" ]; return
         fi ;;
      l) ((kaki)) && echo; [ -z "$mode$panah" ] || BUKA=1; return 0 ;;   # kanan = Enter       # panah kanan
      $'\x7f'|$'\b') [ -n "$bisa_hapus" ] && { HAPUS=1; return 0; } ;;  # tombol hapus
    esac
    ((tinggi_kisi)) || printf '\e[%dA' "$tinggi"
  done
}

mendatar() { tanpa_gema _mendatar "$@"; }
_mendatar() {  # judul, kursor awal, pilihan...; hasil di POS
  local judul=$1; POS=$2; shift 2
  local o=("$@") n=$# l dalam i r baris=0 pakai=0 w tombol SISA garis kiri
  local -a di lebar_baris
  l=$(lebar_layar); dalam=$((l - 4))
  ((${#judul} > dalam)) && judul="${judul:0:dalam-1}…"
  for ((i = 0; i < n; i++)); do
    w=$((${#o[i]} + 2))
    ((pakai > 0 && pakai + w > dalam)) && { ((baris++)); pakai=0; }
    di[i]=$baris; ((pakai += w)); lebar_baris[baris]=$pakai
  done
  ((baris++))
  printf -v garis '%*s' $((l - 2)) ""; garis=${garis// /─}
  while true; do
    printf '\e[2K\e[38;5;39m╭%s╮\e[0m\n' "$garis"
    kiri=$(((dalam - ${#judul}) / 2))
    printf '\e[2K\e[38;5;39m│\e[0m %*s\e[1;38;5;220m%s\e[0m%*s \e[38;5;39m│\e[0m\n' "$kiri" "" "$judul" $((dalam - ${#judul} - kiri)) ""
    for ((r = 0; r < baris; r++)); do
      kiri=$(((dalam - lebar_baris[r]) / 2)); ((kiri < 0)) && kiri=0
      printf '\e[2K\e[38;5;39m│\e[0m %*s' "$kiri" ""
      for ((i = 0; i < n; i++)); do
        ((di[i] == r)) || continue
        if ((i == POS)); then printf '\e[38;5;16;48;5;39m %s \e[0m' "${o[i]}"; else printf ' %s ' "${o[i]}"; fi
      done
      w=$((dalam - lebar_baris[r] - kiri)); ((w < 0)) && w=0
      printf '%*s \e[38;5;39m│\e[0m\n' "$w" ""
    done
    printf '\e[2K\e[38;5;39m╰%s╯\e[0m\n' "$garis"
    printf '\e[2K\e[38;5;245m←→ pilih  Enter jalankan  Esc batal\e[0m\n'
    IFS= read -rsn1 tombol </dev/tty || return 1
    if [[ $tombol == $'\e' ]]; then
      cek_home
      case "$SISA" in
        "") return 1 ;;
        "[D"|OD|"[A"|OA) tombol=h ;;
        "[C"|OC|"[B"|OB) tombol=l ;;
      esac
    fi
    case "$tombol" in
      "") return 0 ;;
      h|k) POS=$(((POS - 1 + n) % n)) ;;
      l|j) POS=$(((POS + 1) % n)) ;;
    esac
    printf '\e[%dA' $((baris + 4))
  done
}

gum() {  # confirm memakai kotak sendiri, lainnya tetap gum
  [ "$1" = confirm ] || { command gum "$@"; return; }
  shift
  local teks="" ya="Ya" tidak="Tidak" awal=0 POS
  while (($#)); do
    case $1 in
      --default=false) awal=1 ;;
      --affirmative) ya=$2; shift ;;
      --negative) tidak=$2; shift ;;
      *) teks=$1 ;;
    esac
    shift
  done
  mendatar "$teks" "$awal" "$ya" "$tidak" >/dev/tty && [ "$POS" = 0 ]
}

menu() {  # judul, pilihan...; hasil di PILIH
  local judul=$1; shift
  local LABEL=("$@") TAMPIL=("$@") POS AWAL=0
  PILIH="" KIRI=""
  local o panjang=""
  for o; do ((${#o} <= 20)) || panjang=1; done
  if (($# <= 4)) && [ -z "$panjang" ]; then  # pilihan sedikit dan pendek: mendatar
    mendatar "${judul:-Pilih}" 0 "$@" || return 1
  else
    pilih_isi "$judul" || return 1
  fi
  PILIH=${LABEL[POS]}
}


edit_file() {  # repo, path di repo
  local f=$2 pesan
  kepala
  if [ -s "$DIR/$f" ] && ! grep -Iq . "$DIR/$f"; then gagal "Bukan file teks"; jeda; return; fi
  nano "$DIR/$f"
  git -C "$DIR" diff --quiet && return
  pesan=$(gum input --header "Pesan commit" --value "Update $f") || pesan=""
  if [ -n "$pesan" ]; then kirim "$pesan"; fi
  segar=1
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

menu_repo() {  # nama repo: isi repo di atas, menu bernomor di bawah
  local vis hub papan di="" segar=1 f posisi=0 POS AWAL HAPUS ANGKA judul
  local mode="" NAMA_ISI LABEL TAMPIL BUKA KIRI KEPALA
  local kelola="" hapus="" PANEL_POS PANEL_AWAL
  vis=$(muat "Memeriksa repo..." gh repo view "$NAMA/$1" --json visibility -q .visibility 2>/dev/null)
  while true; do
    if [ -n "$segar" ]; then siap_repo "$1" || return; segar=""; fi
    # folder bisa hilang setelah file terakhirnya dihapus
    while [ ! -d "$DIR/$di" ]; do naik; done
    hub=$(folder_terhubung "$1")
    papan=$(sed -n 's/^board=esp8266:esp8266://p' "$DIR/engine/proyek.txt" 2>/dev/null | head -n1)
    case $papan in nodemcuv2) papan=NodeMCU ;; d1_mini) papan="D1 mini" ;; generic) papan=ESP8266 ;; esac
    susun_isi "$di"
    # baris "Kembali" diganti tombol 0
    NAMA_ISI=("${NAMA_ISI[@]:1}"); LABEL=("${LABEL[@]:1}"); TAMPIL=("${TAMPIL[@]:1}")
    ((${#NAMA_ISI[@]})) || { NAMA_ISI=(""); LABEL=("(kosong)"); TAMPIL=("(kosong)"); }
    masuk_alt; clear
    KEPALA=$(kop "${hub:+1}" "$1${papan:+ · $papan}" "$([ "$vis" != PRIVATE ] || echo 🔒)" "${hub:+Terhubung: $(tampil_jalur "$hub")}")
    KISI=("1|Upload" "2|Folder baru" "3|Clone" "4|Generate" "5|Arduino")
    case $vis in PUBLIC) KISI+=("6|Privat") ;; PRIVATE) KISI+=("6|Publik") ;; esac
    KISI+=("7|Hapus repo|merah")
    [ -z "$hub" ] || KISI+=("8|Commit" "9|Pull")
    KISI+=("h|Hosting" "0|Kembali")
    judul=""; [ -z "$di" ] || judul="/$di"
    HAPUS="" BUKA="" AWAL=$posisi
    PANEL=() PANEL_AWAL=0
    if [ -n "$hapus" ]; then
      if [[ $hapus == */ ]]; then PANEL=("Hapus folder ${hapus##"$di"} ($(($(find "$DIR/${hapus%/}" -type f | wc -l))) file)?" "Ya" "Tidak")
      else PANEL=("Hapus ${hapus##*/}?" "Ya" "Tidak"); fi
      PANEL_AWAL=1
    elif [ -n "$kelola" ]; then PANEL=("Kelola file: ${kelola##*/}" "Edit" "Hapus" "Kembali"); fi
    local rc=0
    TIGA=1 CADANG=$((3 + (${#hub} > 0))) bisa_hapus=1 panah=1 PETUNJUK="← kembali  → buka  ⌫ hapus" pilih_isi "$judul" || rc=1
    if [ -n "$kelola$hapus" ]; then  # kotak aksi menggantikan menu
      posisi=$POS
      [ -z "$ULANG" ] || continue
      if [ -n "$hapus" ]; then
        if ((!rc && PANEL_POS == 0)); then
          keluar_alt; kepala
          rm -rf -- "$DIR/${hapus%/}" && kirim "Hapus $hapus" && segar=1
        fi
        hapus="" kelola=""
      elif ((rc || PANEL_POS == 2)); then kelola=""
      elif ((PANEL_POS == 1)); then hapus=$kelola
      else keluar_alt; edit_file "$1" "$kelola"; kelola=""
      fi
      continue
    fi
    f=${NAMA_ISI[POS]}
    if ((!rc)) && [ -z "$ULANG" ] && [ -n "$f" ]; then  # hapus/kelola: tetap di layar ini
      if [ -n "$HAPUS" ]; then posisi=$POS; hapus=$di$f; continue; fi
      if [ -z "$ANGKA$KIRI" ] && [[ $f != */ ]]; then posisi=$POS; kelola=$di$f; continue; fi
    fi
    [ -n "$ULANG" ] || keluar_alt
    if ((rc)); then
      [ -n "$di" ] || return
      naik; posisi=0; continue
    fi
    [ -z "$ULANG" ] || { posisi=$POS; continue; }
    posisi=$POS; f=${NAMA_ISI[POS]}
    if [ -n "$KIRI" ]; then
      [ -n "$di" ] || return
      naik; posisi=0; continue
    fi
    [ -z "$HAPUS" ] || continue
    case $ANGKA in
      "") case $f in
            "") ;;
            */) di="$di$f"; posisi=0 ;;
          esac ;;
      1) upload "$1"; segar=1 ;;
      2) buat_folder "$1"; segar=1 ;;
      3) clone_repo "$1" ;;
      4) generate_bin "$1"; segar=1 ;;
      5) pilih_papan && { jadikan_arduino "$1" "$PAPAN"; segar=1; } ;;
      6) if [ "$vis" = PUBLIC ]; then ubah_visibilitas "$1" private && vis=PRIVATE
         else ubah_visibilitas "$1" public && vis=PUBLIC; fi ;;
      7) hapus_repo "$1" && return ;;
      8) commit_lokal "$hub"; segar=1 ;;
      9) pull_lokal "$hub" ;;
      h) hosting_menu "$1"; vis=$(gh repo view "$NAMA/$1" --json visibility -q .visibility 2>/dev/null) ;;
      0) [ -n "$di" ] || return; naik; posisi=0 ;;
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
      - name: Cache board
        uses: actions/cache@v5
        with:
          path: ~/.arduino15
          key: esp8266-${{ runner.os }}-v1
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
    menu "$(tampil_jalur "$di")" "✓ Pakai folder ini" "${atas[@]}" "${daftar[@]}" "✕ Batal" || {
      [ -n "$KIRI" ] && [ "$di" != "$INTERNAL" ] && { di=${di%/*}; continue; }
      return 1; }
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

generate_bin() {  # repo; alurnya sama dengan Web UI
  local repo="$NAMA/$1" R="repos/$NAMA/$1" out ada akhir baru v cabang papan nama
  kepala; echo "Memeriksa proyek..."
  if ! out=$(gh api "$R/contents/.github/workflows/build.yml" 2>&1); then
    case $out in *"Not Found"*) gagal "Jalankan Jadikan proyek Arduino dulu" ;; *) gagal "Gagal memeriksa (cek internet)" ;; esac
    jeda; return 1
  fi
  if ! out=$(gh api "$R/contents/bin" -q '.[].name' 2>&1); then
    case $out in *"Not Found"*) out="" ;; *) gagal "Gagal memuat folder bin"; jeda; return 1 ;; esac
  fi
  ada=$(while read -r v; do [[ $v == "$1"-v*.bin ]] || continue; v=${v#"$1"-}; v=${v%.bin}; [[ $v =~ ^v[0-9]+(\.[0-9]+)*$ ]] && echo "$v"; done <<<"$out" | sort -V)
  akhir=${ada##*$'\n'}; baru=v1.0
  [[ $akhir =~ ^(.*[^0-9])([0-9]+)$ ]] && baru=${BASH_REMATCH[1]}$((10#${BASH_REMATCH[2]} + 1))
  cabang=$(gh api "$R" -q .default_branch 2>/dev/null) || { gagal "Gagal memuat repo"; jeda; return 1; }
  papan=$(gh api -H 'Accept: application/vnd.github.raw' "$R/contents/engine/proyek.txt" 2>/dev/null | tr -d '\r' | sed -n 's/^board=.*://p')
  case $papan in nodemcuv2) papan=NodeMCU ;; d1_mini) papan="Wemos D1 mini" ;; *) papan=ESP8266 ;; esac
  kepala; kotak "Generate BIN: $1" "Versi terakhir: ${akhir:-belum ada}"
  v=$(gum input --header "Versi (kosong = $baru), Esc batal" --placeholder "$baru") || return 1
  v=${v:-$baru}; [[ $v == v* ]] || v="v$v"
  [[ $v =~ ^v[0-9]+(\.[0-9]+)*$ ]] || { gagal "Versi seperti v1.2"; jeda; return 1; }
  grep -qxF "$v" <<<"$ada" && { gagal "Versi $v sudah ada"; jeda; return 1; }
  nama="$1-$v.bin"

  local TAHAP=('Kirim permintaan' 'Antre di GitHub' 'Pasang board' 'Pasang library' 'Kompilasi' 'Simpan bin')
  local BATAS=(0 5 10 45 55 90 99) lama id="" job="" langkah status kesimpulan k kini=1 persen=5 detik=0 salah=0 batal="" minta="" hasil="" pesan="" tombol status_l hasil_l
  lama=$(gh api "$R/actions/workflows/build.yml/runs?event=workflow_dispatch&per_page=5" -q '[.workflow_runs[].id] | max // 0' 2>/dev/null) || { gagal "Gagal menghubungi GitHub"; jeda; return 1; }
  out=$(gh api -X POST "$R/actions/workflows/build.yml/dispatches" -f ref="$cabang" -f "inputs[versi]=$v" 2>&1) || { gagal "Gagal mengirim: $out"; jeda; return 1; }

  _gambar() {
    local i isi="" s
    for ((i = 0; i < 20; i++)); do ((i < persen / 5)) && isi+="█" || isi+="░"; done
    printf '\e[K%s\n\e[K%s · %02d:%02d\n\e[K%s %d%%\n' "$nama" "$papan" $((detik / 60)) $((detik % 60)) "$isi" "$persen"
    for i in "${!TAHAP[@]}"; do
      if ((i < kini)); then s=$'\e[32m✓\e[0m'
      elif ((i > kini)) || [ "$hasil" = ok ]; then s="○"
      elif [ -n "$hasil" ]; then s=$'\e[31m✗\e[0m'
      else s=${PUTARAN[detik % 10]}; fi
      printf '\e[K %s %s\n' "$s" "${TAHAP[i]}"
    done
  }
  kepala; _gambar; printf '\e[K x = batalkan\n'
  trap 'minta=1' INT
  while [ -z "$hasil" ]; do
    tombol=""; read -rsn1 -t 1 tombol </dev/tty; detik=$((detik + 1))
    if [[ $tombol == [xX] || -n $minta ]]; then
      printf '\e[KBatalkan proses? (y/n) '; read -rsn1 tombol </dev/tty; printf '\r\e[K'
      [[ $tombol == [yY] ]] && batal=1; minta=""
    fi
    ((persen < BATAS[kini + 1] && detik % 3 == 0)) && persen=$((persen + 1))
    if ((detik % 3 == 0)) || [ -n "$batal" ]; then
      if [ -z "$id" ]; then
        id=$(gh api "$R/actions/workflows/build.yml/runs?event=workflow_dispatch&per_page=5" -q "[.workflow_runs[].id | select(. > $lama)] | min // empty" 2>/dev/null) || id=""
        [ -z "$id" ] && ((detik > 60)) && { hasil=salah; pesan="Proses tidak muncul di GitHub"; }
      elif [ -n "$batal" ] && gh api -X POST "$R/actions/runs/$id/cancel" >/dev/null 2>&1; then
        hasil=salah; pesan="Dibatalkan"
      elif out=$(gh api "$R/actions/runs/$id" -q '[.status, .conclusion // "-"] | @tsv' 2>/dev/null); then
        salah=0; read -r status kesimpulan <<<"$out"
        [ "$status" = completed ] && batal=""  # sudah selesai, tidak bisa dibatalkan
        job=$(gh api "$R/actions/runs/$id/jobs" -q '.jobs[0].id // empty' 2>/dev/null)
        langkah=$(gh api "$R/actions/runs/$id/jobs" -q '.jobs[0].steps[]? | [.name, .status, .conclusion // "-"] | @tsv' 2>/dev/null)
        while IFS=$'\t' read -r out status_l hasil_l; do
          for k in "${!TAHAP[@]}"; do
            [ "${TAHAP[k]}" = "$out" ] || continue
            [[ $status_l == queued || $status_l == pending || $hasil_l == skipped ]] && continue
            [ "$hasil_l" = success ] && k=$((k + 1))
            ((k > kini)) && kini=$k
          done
        done <<<"$langkah"
        ((persen < BATAS[kini])) && persen=${BATAS[kini]}
        if [ "$status" = completed ]; then
          if [ "$kesimpulan" = success ]; then hasil=ok kini=6 persen=100
          else
            hasil=salah
            pesan=$(gh api "$R/check-runs/$job/annotations" -q '.[] | select(.annotation_level=="failure") | select(.message | startswith("Process completed") | not) | (if .path != ".github" then "\(.path) baris \(.start_line): " else "" end) + .message' 2>/dev/null)
            pesan=${pesan:-Gagal ($kesimpulan)}
          fi
        fi
      else
        salah=$((salah + 1)); ((salah > 5)) && { hasil=salah; pesan="Koneksi terputus. Proses di GitHub mungkin masih berjalan."; }
      fi
    fi
    [ -n "$hasil" ] && ((kini > 5)) && [ "$hasil" != ok ] && kini=5
    printf '\e[10A'; _gambar; printf '\e[K%s\n' "$([ -z "$hasil" ] && echo ' x = batalkan')"
  done
  trap - INT
  if [ "$hasil" != ok ]; then gagal "$pesan"; jeda; return 1; fi
  ok "Selesai. Flash di alamat 0x0"
  while true; do
    menu "" "Unduh ke Download" "← Kembali" || return 0
    [ "$PILIH" = "Unduh ke Download" ] || return 0
    local tujuan="$INTERNAL/Download/$nama"
    if gh api -H 'Accept: application/vnd.github.raw' "$R/contents/bin/$nama?ref=$cabang" >"$tujuan.tmp" 2>/dev/null && mv "$tujuan.tmp" "$tujuan"; then
      ok "Tersimpan: Download/$nama ($(($(wc -c <"$tujuan") / 1024)) KB)"; jeda; return 0
    fi
    rm -f "$tujuan.tmp"; gagal "Gagal mengunduh (cek internet dan izin penyimpanan)"
  done
}

_syarat() {  # ok (1 atau kosong), judul, keterangan
  if [ -n "$1" ]; then ok "$2"; else gagal "$2"; fi
  printf '  %s\n' "$3"
}

hosting_menu() {  # repo; alurnya sama dengan Web UI
  local R="repos/$NAMA/$1" out url status info privat cabang paket index="" siap=1 pilihan
  kepala; echo "Memeriksa hosting..."
  if out=$(gh api "$R/pages" -q '[.html_url, .status // "-"] | @tsv' 2>&1); then
    IFS=$'\t' read -r url status <<<"$out"
    if [ "$status" = built ] || gh api "$R/pages/builds?per_page=30" -q '.[].status' 2>/dev/null | grep -qx built; then
      hosting_online "$1" "$url"
    else hosting_proses "$1" "$url"; fi
    return
  fi
  [[ $out == *"Not Found"* ]] || { gagal "Gagal memeriksa (cek internet)"; jeda; return 1; }
  info=$(gh api "$R" -q '[.private, .default_branch] | @tsv' 2>/dev/null) || { gagal "Gagal memuat repo"; jeda; return 1; }
  IFS=$'\t' read -r privat cabang <<<"$info"
  if out=$(gh api "$R/contents/index.html" 2>&1); then index=1
  elif [[ $out != *"Not Found"* ]]; then gagal "Gagal memeriksa index.html"; jeda; return 1; fi
  paket=$(gh api user -q '.plan.name // ""' 2>/dev/null)
  kepala; kotak "Hosting: $1" "GitHub Pages"
  if [ "$privat" != true ]; then _syarat 1 "Repo publik" "Siap di-hosting"
  elif [ "$paket" != free ]; then _syarat 1 "Repo privat" "Situsnya tetap terbuka untuk umum"
  else siap=""; _syarat "" "Repo masih privat" "Ubah ke publik atau pakai GitHub Pro"; fi
  if [ -n "$index" ]; then _syarat 1 "index.html ditemukan" "Branch $cabang, folder /"
  else _syarat "" "index.html belum ada" "Tambahkan di folder utama repo"; fi
  if [ -z "$siap" ]; then
    info "Jika publik, isi dan riwayat repo terlihat siapa saja."
    menu "" "Ubah ke publik" "Tutup" || return 0
    [ "$PILIH" != "Ubah ke publik" ] || { ubah_visibilitas "$1" public && hosting_menu "$1"; }
    return 0
  fi
  [ -n "$index" ] || { jeda; return 0; }
  menu "" "Aktifkan" "Batal" || return 0
  [ "$PILIH" = Aktifkan ] || return 0
  if ! out=$(gh api -X POST "$R/pages" -f "source[branch]=$cabang" -f 'source[path]=/' -q .html_url 2>&1); then
    case $out in *"plan does not support"*) gagal "Repo masih privat"; echo "  Ubah ke publik atau pakai GitHub Pro" ;; *) gagal "Gagal mengaktifkan: $out" ;; esac
    jeda; return 1
  fi
  hosting_proses "$1" "$out"
}

hosting_proses() {  # repo, url
  local R="repos/$NAMA/$1" detik=0 persen=35 tombol out status pesan i isi s salah=0
  local TAHAP=('Cek syarat' 'Aktifkan Pages' 'Membangun situs' 'Online')
  _gambar_host() {
    isi=""
    for ((i = 0; i < 20; i++)); do ((i < persen / 5)) && isi+="█" || isi+="░"; done
    printf '\e[K%s %d%%\n' "$isi" "$persen"
    for i in "${!TAHAP[@]}"; do
      if ((i < 2)); then s=$'\e[32m✓\e[0m'
      elif ((i == 2)); then s=${PUTARAN[detik % 10]}
      else s="○"; fi
      printf '\e[K %s %s\n' "$s" "${TAHAP[i]}"
    done
    printf '\e[K t = tutup   x = batal\n'
  }
  kepala; echo "Mengaktifkan hosting: $1"; _gambar_host
  while ((detik < 300)); do
    tombol=""; read -rsn1 -t 1 tombol </dev/tty; detik=$((detik + 1))
    case $tombol in
      [tT]) return 0 ;;
      [xX]) if gh api -X DELETE "$R/pages" >/dev/null 2>&1; then info "Hosting dibatalkan"; else gagal "Gagal membatalkan"; fi
            jeda; return 0 ;;
    esac
    if ((detik % 3 == 0)); then
      ((persen < 92)) && persen=$((persen + (92 - persen) / 12 + 1))
      if out=$(gh api "$R/pages/builds/latest" -q '[.status, .error.message // ""] | @tsv' 2>&1); then
        salah=0; IFS=$'\t' read -r status pesan <<<"$out"
        case $status in
          built) hosting_online "$1" "$2"; return ;;
          errored) gagal "${pesan:-Gagal membangun situs}"; jeda; return 1 ;;
        esac
      elif [[ $out != *"Not Found"* ]]; then
        salah=$((salah + 1)); ((salah > 5)) && { gagal "Koneksi terputus"; jeda; return 1; }
      fi
    fi
    printf '\e[6A'; _gambar_host
  done
  info "Masih diproses GitHub. Buka menu Hosting lagi nanti."; jeda
}

hosting_online() {  # repo, url
  local pilihan
  while true; do
    kepala; kotak "Situs online: $1"
    printf '%s\n' "$2"; echo "Ter-update otomatis setelah Commit atau upload."
    pilihan=("Buka")
    ! command -v termux-clipboard-set >/dev/null || pilihan+=("Salin link")
    menu "" "${pilihan[@]}" "Matikan" "Tutup" || return 0
    case $PILIH in
      Buka) termux-open-url "$2" ;;
      "Salin link") if timeout 5 termux-clipboard-set "$2"; then ok "Tersalin"; else gagal "Gagal menyalin"; fi; jeda ;;
      Matikan)
        gum confirm "Matikan hosting $1?" --affirmative "Ya" --negative "Tidak" || continue
        if gh api -X DELETE "repos/$NAMA/$1/pages" >/dev/null 2>&1; then ok "Hosting dimatikan"; else gagal "Gagal mematikan"; fi
        jeda; return 0 ;;
      *) return 0 ;;
    esac
  done
}

butuh_nama() {
  [ -n "$NAMA" ] || ambil_nama
  [ -n "$NAMA" ] || { gagal "Cek internet"; jeda; return 1; }
}

bantuan() {
  kepala
  cat <<TEKS
Menu      : ketik nomornya
Daftar    : tombol panah, lalu Enter
Kembali   : tombol Esc atau 0
Hapus     : di isi repo, sorot lalu tekan hapus
Awal      : tombol HOME

Login   : salin kode, tempel di browser
Repo    : pilih di daftar, lalu Enter
Cepat   : ketik repoku nama-repo
Upload  : pilih file/folder dari HP
Web UI  : ketik rkweb
          Ctrl+B background, Ctrl+C berhenti
Edit    : Ctrl+O, Enter, Ctrl+X
Clone   : pilih lokasi, bisa dihubungkan
Generate: buka repo, ketik 4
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
  if rm -f "$PREFIX/bin/repoku" "$PREFIX/bin/rkweb" && rm -rf "$HOME/.cache/repoku" "${CATATAN%/*}" "$PREFIX/share/repoku"; then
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
  siap_web || { gagal "web.html $VERSI tidak bisa diambil (cek internet)"; jeda; return; }
  trap : INT  # Ctrl+C menghentikan server saja
  mkdir -p "${WEB_CATATAN%/*}"
  WEB_CATATAN=$WEB_CATATAN GH_TOKEN=$token WEB_KEY=$kunci RK_VERSI=$VERSI RK_SKRIP=$0 RK_WEB=$PREFIX/share/repoku/web.html python3 - <<'REPOKU_PY'
import os, re, sys, time, tty, termios, json, secrets, subprocess, threading, urllib.request, urllib.error, urllib.parse
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

TOKEN = os.environ["GH_TOKEN"]
KEY = os.environ["WEB_KEY"]

with open(os.environ["RK_WEB"], encoding="utf-8") as f:
    HTML = f.read()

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
  local c
  trap 'pulihkan_tty; keluar_alt' EXIT
  for c in git gh gum curl; do
    type -P "$c" >/dev/null || { echo "Jalankan: pkg install $c"; exit 1; }
  done
  ambil_nama
  [ "$1" != --web ] || { web_ui; [ -n "$KE_MENU" ] || exit; set --; }
  cek_update
  [ -z "$1" ] || buka_langsung "$1"
  halaman_awal
}

halaman_awal() {  # daftar repo di atas, menu bernomor di bawah (2 kolom)
  local KEPALA data="" segar=1 judul privat daftar posisi=0 POS AWAL ANGKA pilih
  local LABEL TAMPIL baris lebar isi
  while true; do
    if [ -n "$segar" ]; then
      segar="" data="" daftar=() judul=""
      if sudah_login; then
        kepala
        [ -n "$NAMA" ] || ambil_nama
        if data=$(muat "Memuat daftar repo..." gh repo list --limit 200 --json name,visibility -q 'sort_by(.visibility != "PRIVATE") | .[] | "\(.name)  [\(.visibility | ascii_downcase)]"'); then
          [ -z "$data" ] || mapfile -t daftar <<<"$data"
          privat=$(grep -c '\[private\]$' <<<"$data")
          judul="Repo: ${#daftar[@]} ($privat privat, $((${#daftar[@]} - privat)) publik)"
          ((${#daftar[@]})) || daftar=("(belum ada repo)")
        else daftar=("(gagal memuat, Enter untuk coba lagi)"); fi
      else daftar=("(belum login)"); fi
    fi
    masuk_alt; clear
    KEPALA=$(kop_akun)
    LABEL=(); lebar=$(lebar_layar)
    for baris in "${daftar[@]}"; do
      case $baris in
        *"[private]") baris=${baris%% *}
          printf -v isi '%*s' $((lebar - ${#baris} - 5 > 1 ? lebar - ${#baris} - 5 : 1)) ""
          baris+="$isi🔒" ;;
        *"[public]") baris=${baris%% *} ;;
      esac
      LABEL+=("$baris")
    done
    TAMPIL=("${LABEL[@]}")
    if sudah_login; then
      KISI=("1|Buat repo" "2|Web UI" "3|Logout" "4|Update" "5|Bantuan" "6|Uninstall|merah" "0|Tutup")
    else
      KISI=("1|Login GitHub" "2|Update" "3|Bantuan" "4|Uninstall|merah" "0|Tutup")
    fi
    AWAL=$posisi
    TIGA="" CADANG=3 PETUNJUK="↑↓ pilih  → buka  angka: menu" tanpa_kiri=1 pilih_isi "$judul" || { keluar_alt; clear; exit 0; }
    [ -n "$ULANG" ] || keluar_alt
    posisi=$POS pilih=${LABEL[POS]}
    [ -z "$ULANG" ] || continue
    if [ -z "$ANGKA" ]; then  # Enter pada daftar
      case $pilih in
        "(gagal"*) segar=1 ;;
        "("*) ;;
        *) butuh_nama && { menu_repo "${pilih%% *}"; segar=1; } ;;
      esac
    elif sudah_login; then
      case $ANGKA in
        1) buat_repo; segar=1 ;;
        2) web_ui; segar=1 ;;
        3) keluar_akun; segar=1 ;;
        4) perbarui ;;
        5) bantuan ;;
        6) copot ;;
        0) clear; exit 0 ;;
      esac
    else
      case $ANGKA in
        1) masuk; segar=1 ;;
        2) perbarui ;;
        3) bantuan ;;
        4) copot ;;
        0) clear; exit 0 ;;
      esac
    fi
  done
}

if [ "$1" = --aksi ]; then web_aksi "$2" "$3"
elif [ "$(basename "$0")" = "repoku" ]; then utama "$@"; else pasang; fi
