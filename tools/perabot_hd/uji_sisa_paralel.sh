# sisa uji, 4 jalur mandiri (folder simpan dan log terpisah)
cd /d/MAGANG/jibril/NEREVOID/nerevoid
D="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
SP=C:/Users/USER/AppData/Local/Temp/claude/s/662705538383/scratchpad
G=$SP/gate3; mkdir -p $G
run(){ name=$1; script=$2; shift 2; sv=$G/sv_$name; mkdir -p $sv; t0=$SECONDS
  NV2_SAVE_DIR=$sv timeout 1500 "$D" --headless --path . --script $script -- "$@" > $G/$name.log 2>&1
  echo "$name exit=$? errors=$(grep -c 'SCRIPT ERROR' $G/$name.log) $((SECONDS-t0))dtk | $(grep -aE 'LULUS=|RINGKASAN|Ringkasan|hasil' $G/$name.log | tail -1 | cut -c1-160)"; }
P=res://tools/nv2/playtest_v2.gd
( run pt_AB $P A B; run pt_CD $P C D; run penanda res://tools/nadir_v2/audit_penanda.gd ) &
( run pt_pecah_lab $P pecah lab; run pt_simpan_kendali $P simpan kendali; run nav_pintu res://tools/nadir_v2/uji_nav_pintu.gd; run nav_jarak res://tools/nadir_v2/uji_nav_jarak.gd ) &
( run pt_mode $P mode opsi sentuh; run route_a res://tools/nadir_v2/route_a.gd; run route_b res://tools/nadir_v2/route_b.gd ) &
( run v1_route res://tools/nadir/route_test.gd; run v1_smoke res://tools/gameplay/smoke.gd; run v1_playtest res://tools/gameplay/playtest.gd semua; run v1_touch res://tools/gameplay/touchtest.gd; run route_all res://tools/nadir_v2/route_all.gd; run route_c res://tools/nadir_v2/route_c.gd ) &
wait; echo SELESAI
