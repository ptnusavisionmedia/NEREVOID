#!/bin/bash
# Seluruh audit dan uji V1 + V2, beberapa jalur sekaligus; tiap uji punya folder simpan sendiri.
# pakai: bash tools/item_hd/uji_semua.sh <folder_log> [jalur=5] [saringan nama, mis. "ui|v1_"]     Kode keluar 1 bila ada yang gagal.
cd "$(dirname "$0")/../.." || exit 1
export LOG=$1; mkdir -p "$LOG"; rm -f "$LOG"/*.hasil
export GD="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
satu() {  # nama|skrip|argumen
  IFS='|' read -r n s a <<< "$1"
  export NV2_SAVE_DIR="$LOG/sv_$n"; mkdir -p "$NV2_SAVE_DIR"
  [ "$n" = k3_audit ] && export NV2_WORK=v3
  timeout 3400 "$GD" --headless --path . --script "res://tools/$s.gd" -- $a > "$LOG/$n.log" 2>&1
  k=$?; e=$(grep -acE 'SCRIPT ERROR|Parse Error' "$LOG/$n.log")
  echo "$n kode=$k galat=$e $(grep -aE 'RINGKASAN|Ringkasan|LULUS=|HASIL|hasil' "$LOG/$n.log" | tail -1 | cut -c1-150)" | tee "$LOG/$n.hasil"
}
export -f satu
{
  echo "audit_int|nadir_v2/audit_int|"
  for t in core ui dunia threat; do echo "test_$t|nv2/test_$t|"; done
  for t in pecah A B C D lab simpan kendali mode opsi sentuh; do echo "play_$t|nv2/playtest_v2|$t"; done
  for t in audit_a audit_b audit_c audit_penanda uji_nav_pintu uji_nav_jarak route_a route_b route_c route_all; do echo "$t|nadir_v2/$t|"; done
  for i in 0 1 2 3; do echo "k3_inti$i|nv3/test_k3|bagi=$i/4"; done
  for b in benda pintu panel,lift musuh,pemburu bos,gugur jaring ambang bekal serbu; do echo "k3_${b/,/_}|nv3/test_dunia3|bagian=$b"; done
  for m in 0 1 2; do echo "k3_tamat$m|nv3/tamat_k3|mode=$m benih=$((m+1))"; done
  echo "k3_langsung|nv3/test_langsung|"; echo "suara|suara/uji_suara|"; echo "rupa|makhluk_hd/uji_rupa|"; echo "celah|nv3/uji_celah|"; echo "k3_efek|nv3/uji_efek|"
  echo "k3_audit|nadir_v2/audit_v3|"
  echo "k3_audit_layang|nadir_v2/audit_layang|"
  echo "smoke|nv2/smoke_v2|"; echo "tanda|nv2/test_tanda|"; echo "v1_tanda|nv2/test_tanda|v1"
  echo "papan_v1|papan_hd/atur_posisi|v1 periksa"; echo "papan_v2|papan_hd/atur_posisi|v2 periksa"
  echo "pipa_v1|pipa_hd/audit_pipa|v1"; echo "pipa_v2|pipa_hd/audit_pipa|v2"; echo "v1_smoke|gameplay/smoke|"; echo "v1_play|gameplay/playtest|"; echo "v1_touch|gameplay/touchtest|"; echo "v1_route|nadir/route_test|"
} | grep -E "^[^|]*(${3:-.})" | xargs -P "${2:-5}" -d '\n' -I{} bash -c 'satu "$@"' _ {}
echo "TOTAL $(ls "$LOG"/*.hasil | wc -l) uji, bermasalah: $(grep -LE 'kode=0 galat=0' "$LOG"/*.hasil | wc -l)"
[ -z "$(grep -LE 'kode=0 galat=0' "$LOG"/*.hasil)" ]
