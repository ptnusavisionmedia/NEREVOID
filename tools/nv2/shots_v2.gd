extends SceneTree
## Tangkapan layar dunia V2 (jendela nyata, bukan headless):
##   NV2_SAVE_DIR=<jalur> [NV2_PETA=...] godot --path . --resolution 1280x720 --script res://tools/nv2/shots_v2.gd
## Menyimpan PNG ke docs/nv2/bukti/world/.

const KELUAR := "res://docs/nv2/bukti/world/"


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	_jalan()


func simpan(nama: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(KELUAR + nama + ".png"))
	print("tersimpan ", nama)


func _jalan() -> void:
	await process_frame
	await process_frame
	var ps: PackedScene = load("res://scenes/nv2/main_v2.tscn")
	var main: Node = ps.instantiate()
	main.tanpa_menu = true
	var pe: String = OS.get_environment("NV2_PETA")
	if pe != "":
		main.peta_path = pe
	root.add_child(main)
	main._buat_sesi()
	main.mulai_baru(1)
	main.pemain._semua_input = false
	main.ida.pakai_input_nyata = false
	await frames(30)
	await simpan("v2_cp0")
	var daftar: Array = ["B01_MODUL", "B02_PANEL", "C03_REL"]
	for t in daftar:
		if not main.ida.zona.has(t):
			continue
		var z: Dictionary = main.ida.zona[t]
		var st: Vector3 = z["stand"]
		main.pemain.taruh_di_kaki(st, atan2(-(z["look"].x - st.x), -(z["look"].z - st.z)))
		var dm: Vector3 = (z["look"] as Vector3) - (st + Vector3(0, 1.65, 0))
		main.pemain.head.rotation.x = clampf(atan2(dm.y, Vector2(dm.x, dm.z).length()), -1.3, 1.3)
		await frames(30)
		await simpan("v2_" + t.to_lower())
	quit()
