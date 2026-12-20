#!/bin/bash
# Jalankan SELURUH rangkaian audit/uji peta gabungan (INT-PETA) pada stasiun_nadir.tscn dan cetak tabel LULUS/GAGAL.
#   tools/nadir_v2/audit_semua.sh [folder_log]        (NV2_WORK=<nama> untuk build pribadi)
# Urutan: build/bake dilakukan terpisah (build_nadir.gd lalu bake_nav.gd). Kode keluar 1 bila ada yang gagal.
cd "$(dirname "$0")/../.."
LOG=${1:-docs/nv2/bukti/map_int/log}
mkdir -p "$LOG"
GODOT="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
gagal=0
declare -A HASIL
jalan() {  # nama skrip [args]
  local nama=$1; shift
  local skrip=$1; shift
  timeout 2400 "$GODOT" --headless --path . --script "res://tools/nadir_v2/$skrip" "$@" > "$LOG/$nama.log" 2>&1
  local kode=$?
  HASIL[$nama]=$kode
  [ $kode -ne 0 ] && gagal=1
  echo "$nama: kode keluar $kode"
}
jalan audit_a audit_a.gd
jalan audit_b audit_b.gd
jalan audit_c audit_c.gd
jalan audit_int audit_int.gd -- top=20 dump="$LOG/g02_dump.txt"
jalan audit_penanda audit_penanda.gd
jalan uji_nav_pintu uji_nav_pintu.gd
jalan uji_nav_jarak uji_nav_jarak.gd
jalan route_a route_a.gd
jalan route_b route_b.gd
jalan route_c route_c.gd
jalan route_all route_all.gd
echo "== RINGKASAN audit_semua =="
for k in audit_a audit_b audit_c audit_int audit_penanda uji_nav_pintu uji_nav_jarak route_a route_b route_c route_all; do
  printf "%-16s %s\n" "$k" "$([ "${HASIL[$k]}" = "0" ] && echo LULUS || echo "GAGAL (kode ${HASIL[$k]})")"
done
exit $gagal
