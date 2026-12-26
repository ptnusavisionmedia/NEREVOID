extends "res://tools/nv3/test_dunia3.gd"
## Titik tempat bot pernah terjepit: dari sana pemain harus bisa berjalan keluar tanpa bantuan.
const TITIK := [Vector3(-12.94, -13.82, -16.30), Vector3(-13.22, -14.05, -16.29), Vector3(-17.53, -14.05, -16.30), Vector3(-17.30, -13.65, -16.30), Vector3(-18.66, -14.05, -4.93),
	Vector3(-10.90, -14.05, -5.45), Vector3(-30.72, -0.05, -19.27), Vector3(-30.63, -0.05, -18.11), Vector3(-20.97, -14.05, -20.13), Vector3(-21.45, -14.05, 2.30)]


func _run() -> void:
	await mulai()
	tanpa_musuh()
	m.pemain._semua_input = true
	for t: Vector3 in TITIK:
		var jauh := 0.0
		for a in 16:
			m.pemain.taruh_di_kaki(t + Vector3(0, 0.02, 0), TAU * a / 16.0)
			await tik(4)
			Input.action_press("maju")
			await tik(60)
			Input.action_release("maju")
			jauh = maxf(jauh, Vector2(m.pemain.kaki().x - t.x, m.pemain.kaki().z - t.z).length())
		cek(jauh > 1.2, "bisa keluar dari %s: %.1f m" % [str(t), jauh])
	print("RINGKASAN uji_celah: LULUS=%d GAGAL=%d" % [lulus, gagal])
	quit(1 if gagal > 0 else 0)
