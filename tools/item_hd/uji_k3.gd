# Uji muat semua benda k3 lewat ItemModel.pasang(): bagian, bahan, ukuran, jumlah segitiga, dan bagian wajib kontrak.
# godot --headless --path . --script res://tools/item_hd/uji_k3.gd
extends SceneTree

const IM := preload("res://scripts/game/item_model.gd")
const WAJIB := {
	"k3_p9": ["slide"], "k3_sg4": ["pompa"], "k3_tb1": ["tombak"], "k3_ar7": ["slide", "magasin"], "k3_peluru_ar7": [], "k3_papan_nama": ["lampu"], "k3_pisau": [], "k3_tangan": ["kanan", "kiri"], "k3_tangan2": ["kanan_pisau", "kiri_p9"],
	"k3_peluru_p9": [], "k3_peluru_sg4": [], "k3_tombak3": [], "k3_mesiu": [], "k3_selongsong": [], "k3_besi": [], "k3_kain": [], "k3_antiseptik": [], "k3_p3k": [],
	"k3_kantong": [], "k3_magasin": [], "k3_popor": [], "k3_pegas": [], "k3_sekering": [], "k3_sabuk": [], "k3_pelumas": [], "k3_pelarut": [], "k3_pita": [],
	"k3_kunci_dapur": [], "k3_kunci_senjata": [], "k3_kunci_ratih": [], "k3_kunci_lift": [], "k3_kunci_aki": [], "k3_kunci_kecil": [],
	"k3_segel_aman": [], "k3_segel_ratih": [], "k3_segel_teknik": [], "k3_peti": ["tutup"], "k3_log": ["rol"], "k3_brankas": ["daun", "putar"], "k3_loker": ["daun"],
	"k3_beban": ["sakelar", "jarum", "lampu"], "k3_ketukan": ["palu", "lampu"], "k3_tekanan": ["tuas", "jarum"], "k3_turbin_panel": ["sabuk", "jarum", "laci"],
	"k3_lift_panel": ["lampu"], "k3_segel_soket": ["lampu"], "k3_sekering_soket": ["lampu"], "k3_takaran": ["cairan8", "cairan5", "cairan3"],
	"k3_katup_merah": ["roda"], "k3_katup_biru": ["roda"], "k3_katup_kuning": ["roda"], "k3_akumulator": ["tuas"],
	"k3_pintu": ["daun"], "k3_pintu_berat": ["daun"], "k3_palang": [], "k3_karang": [],
}
const TANPA_UTUH := ["k3_tangan", "k3_tangan2", "k3_pintu", "k3_pintu_berat"]


func _init() -> void:
	var akar := Node3D.new()
	root.add_child(akar)
	var salah := 0
	for nama: String in WAJIB:
		var bagian: Array = WAJIB[nama].duplicate()
		if not nama in TANPA_UTUH:
			bagian.push_front("utuh")
		if not ResourceLoader.exists("res://assets/nadir/models/item/%s.glb" % nama):
			print("GAGAL %s: GLB tidak ada" % nama)
			salah += 1
			continue
		var ada: Array = IM._bagian(nama).keys()
		var total := 0
		var ket := ""
		for b: String in bagian:
			if not b in ada:
				print("GAGAL %s: bagian %s tidak ada" % [nama, b])
				salah += 1
				continue
			var kotak := AABB()
			var tri := 0
			for mi in IM.pasang(akar, nama, b):
				var bahan := mi.material_override as BaseMaterial3D
				if bahan == null:
					print("GAGAL %s/%s: tanpa bahan" % [nama, b])
					salah += 1
				elif bahan.resource_name == "i_" + nama and (bahan.albedo_texture == null or bahan.normal_texture == null or bahan.roughness_texture == null):
					print("GAGAL %s: tekstur kosong" % nama)
					salah += 1
				kotak = mi.mesh.get_aabb() if tri == 0 else kotak.merge(mi.mesh.get_aabb())
				for s in mi.mesh.get_surface_count():
					tri += mi.mesh.surface_get_array_index_len(s) / 3
			total += tri
			ket += " %s=%d[%.3f %.3f %.3f @ %.3f %.3f %.3f]" % [b, tri, kotak.size.x, kotak.size.y, kotak.size.z, kotak.position.x, kotak.position.y, kotak.position.z]
		for b: String in ada:
			if not b in bagian and not b.rstrip("0123456789") in bagian:
				print("GAGAL %s: bagian tak tercatat %s" % [nama, b])
				salah += 1
		print("%s %d%s" % [nama, total, ket])
	print("HASIL uji_k3: %d benda, %d galat" % [WAJIB.size(), salah])
	akar.free()
	quit(1 if salah else 0)
