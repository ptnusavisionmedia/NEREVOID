#!/bin/sh
# atlas tulisan khusus peta V3. $1 = folder berisi catat_v2.json (build v3 dengan NV_PAPAN_CATAT=<folder>), $2 = folder bentuk.json, Inter.ttf, Mono.ttf
K=$1; P=$2; T=assets/nadir_v2/papan_v3
cd "$(dirname "$0")/../.." || exit 1
mkdir -p $T "$K/keluar"
python - "$K" <<'E2'
import json, sys
k = sys.argv[1]
c = json.load(open(k + '/catat_v2.json', encoding='utf8'))
ada = json.load(open('assets/nadir/models/papan/atlas.json', encoding='utf8'))['cetak']
b = {a: v for a, v in c.items() if a not in ada}
json.dump(b, open(k + '/catat_v3.json', 'w', encoding='utf8'), ensure_ascii=False)
json.dump({}, open(k + '/kosong.json', 'w'))
print(len(b), 'tulisan baru dari', len(c))
E2
python tools/papan_hd/cetak.py "$K/kosong.json" "$K/catat_v3.json" "$P/bentuk.json" "$K/keluar" "$P/Inter.ttf" "$P/Mono.ttf" || exit 1
cp "$K"/keluar/atlas.json "$K"/keluar/cetak_a.png "$K"/keluar/cetak_e.png "$K"/keluar/cetak_o.png $T/
sed 's#res://assets/nadir/textures/papan/#res://assets/nadir_v2/papan_v3/#; s# uid="[^"]*"##; s#resource_name = "papan"#resource_name = "papan_v3"#' assets/nadir/models/papan/bahan_papan.tres > $T/bahan_papan_v3.tres
