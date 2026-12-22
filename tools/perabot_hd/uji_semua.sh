cd /d/MAGANG/jibril/NEREVOID/nerevoid
D="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
SP=C:/Users/USER/AppData/Local/Temp/claude/s/662705538383/scratchpad
run(){ name=$1; script=$2; shift 2; sv=$SP/gate/sv_$name; rm -rf $sv; mkdir -p $sv
  NV2_SAVE_DIR=$sv timeout 1500 "$D" --headless --path . --script $script -- "$@" > $SP/gate/$name.log 2>&1
  echo "$name exit=$? errors=$(grep -c 'SCRIPT ERROR' $SP/gate/$name.log)"
  grep -aE "LULUS=|GAGAL=|^--- |failure|kegagalan|LULUS$" $SP/gate/$name.log | tail -3; }
for t in core ui dunia threat; do run $t res://tools/nv2/test_$t.gd; done
run smoke_v2 res://tools/nv2/smoke_v2.gd
run pt_rute res://tools/nv2/playtest_v2.gd A B C D
run pt_lain res://tools/nv2/playtest_v2.gd pecah lab simpan kendali
run pt_mode res://tools/nv2/playtest_v2.gd mode opsi sentuh
for r in route_a route_b route_c route_all audit_penanda uji_nav_pintu uji_nav_jarak audit_int; do run $r res://tools/nadir_v2/$r.gd; done
run v1_route res://tools/nadir/route_test.gd
run v1_smoke res://tools/gameplay/smoke.gd
run v1_playtest res://tools/gameplay/playtest.gd semua
run v1_touch res://tools/gameplay/touchtest.gd
echo SELESAI
