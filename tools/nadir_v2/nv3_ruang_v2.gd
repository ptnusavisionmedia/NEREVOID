extends RefCounted
## Titik NV3 di ruang V2 (dek A, B, C), hanya pada build V3: rak kecil di dinding yang kosong dan pelat dudukan panel.
## Letaknya dipilih dari dinding bebas benda dan >= 1,3 m dari tempat berdiri titik I_*.

const Kit = preload("res://tools/nadir_v2/kit.gd")
const Rm = preload("res://tools/nadir_v2/rooms.gd")
const B = preload("res://tools/nadir_v2/nv3_bantu.gd")

## ruang: [[sisi, u], ...] berurutan sebagai P_<ruang>_1..n
const RAK := {
	"A01": [["W", 9.1], ["E", 14.4]], "A03r": [["S", -20.6]], "A04": [["E", 2.4]], "A05a": [["N", 12.2]],
	"B01": [["N", 17.4], ["E", 12.85], ["S", 13.8]], "B02": [["N", 5.2]], "B03": [["N", -14.1], ["S", -8.7], ["E", 9.9]],
	"B05": [["E", -1.2], ["S", -29.35, 0.35]],
	"C01": [["N", -10.0], ["S", -14.0], ["W", 9.2]], "C03": [["N", 21.6], ["S", 28.9], ["W", 14.0], ["E", 18.5]],
}
## nama: [ruang, sisi, u, y, lebar, tinggi]
const PANEL := {
	"K_SEGEL_B04": ["B04", "N", -14.75, 1.35, 0.62, 0.62], "K_SEKERING_A04": ["A04", "W", 5.55, 1.35, 0.66, 0.66],
	"K_KUNCIAKI_C03": ["C03", "E", 7.0, 1.35, 0.5, 0.5], "L_B01": ["B01", "N", 22.6, 1.35, 0.5, 0.6],
}


static func pasang() -> void:
	for id: String in RAK:
		for r: Array in RAK[id]:
			_rak_kecil(id, r[0], r[1], r[2] if r.size() > 2 else 0.0)
	B.P_xy("B05", -30.95, 1.2, 1.75, -30.05, 1.6)          # di atas peti barat
	for k: String in PANEL:
		var p: Array = PANEL[k]
		B.K_dinding(k, p[0], p[1], p[2], p[3], p[4], p[5], 0.85)


static func _rak_kecil(id: String, sisi: String, u: float, geser := 0.0) -> void:
	B._bebas(id, sisi, u, 0.62, 0.8, 1.5, "rak kecil")
	var g := Kit.node3d(Rm.enter(id), "RakKecil", B.muka(id, sisi, u, 1.1), Vector3(0, B.YAW[sisi], 0))
	Kit.box(g, "Punggung", Vector3(0, 0.02, 0.017), Vector3(0.6, 0.34, 0.09), Kit.mat("metal_dark"), true)
	Kit.box(g, "Papan", Vector3(0, -0.012, 0.2), Vector3(0.58, 0.024, 0.28), Kit.mat("metal_light"), true)
	Kit.box(g, "Bibir", Vector3(0, 0.006, 0.343), Vector3(0.58, 0.036, 0.012), Kit.mat("metal_dark"))
	for s in [-0.24, 0.24]:
		Kit.box(g, "Siku", Vector3(s, -0.09, 0.15), Vector3(0.025, 0.025, 0.24), Kit.mat("metal_dark"), false, Vector3(-38, 0, 0))
	var p := g.transform * Vector3(0, 0, 0.21)
	var a := g.transform * Vector3(-geser, 0, 0.92)      # geser: berdiri menyamping bila ada peti
	B.P(id, p, Vector3(a.x, Rm.ROOMS[id].y, a.z), "meja")
