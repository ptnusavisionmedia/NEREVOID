@tool
extends Node3D
## Akar map Stasiun Nadir.
## 1) Kondisi map: setiap node dalam grup "nadir_kond" memiliki meta "kond" (daftar kondisi tempat ia
##    aktif). Node yang tidak aktif disembunyikan dan collider-nya dimatikan sekaligus.
## 2) Profil kualitas: menyesuaikan resolusi render, anti-aliasing, filter tekstur, glow, dan bayangan
##    untuk desktop atau mobile. AUTO memilih RINGAN di perangkat mobile/web, TINGGI di desktop.

enum Kondisi { KEDATANGAN, SETELAH_SERANGAN, DAYA_PULIH, ARSIP_DIAMANKAN, INSPEKSI_PENUH }
enum Kualitas { AUTO, TINGGI, SEIMBANG, RINGAN }

@export var kondisi: Kondisi = Kondisi.INSPEKSI_PENUH:
	set(value):
		kondisi = value
		if is_inside_tree():
			_terapkan()

## Profil kualitas saat runtime. TINGGI: MSAA 2x + glow + bayangan. SEIMBANG: FXAA + glow.
## RINGAN (mobile): render 75% + FSR 1.0, tanpa MSAA/glow/bayangan, filter anisotropik rendah.
@export var kualitas: Kualitas = Kualitas.AUTO


func _ready() -> void:
	_terapkan()
	if not Engine.is_editor_hint():
		_terapkan_kualitas()


func _terapkan() -> void:
	for n in get_tree().get_nodes_in_group("nadir_kond"):
		if not (n is Node3D) or not is_ancestor_of(n):
			continue
		var aktif: PackedInt32Array = n.get_meta("kond", PackedInt32Array())
		_atur(n as Node3D, aktif.has(int(kondisi)))


func _atur(n: Node3D, aktif: bool) -> void:
	n.visible = aktif
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 1 if aktif else 0
	for c in n.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = 1 if aktif else 0


func profil_efektif() -> Kualitas:
	if kualitas != Kualitas.AUTO:
		return kualitas
	if OS.has_feature("mobile") or OS.has_feature("web"):
		return Kualitas.RINGAN
	return Kualitas.TINGGI


func _terapkan_kualitas() -> void:
	var p := profil_efektif()
	var vp := get_viewport()
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	match p:
		Kualitas.TINGGI:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.anisotropic_filtering_level = Viewport.ANISOTROPY_8X
		Kualitas.SEIMBANG:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.anisotropic_filtering_level = Viewport.ANISOTROPY_4X
		Kualitas.RINGAN:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.scaling_3d_scale = 0.75
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.anisotropic_filtering_level = Viewport.ANISOTROPY_2X
	if we != null and we.environment != null:
		we.environment.glow_enabled = p != Kualitas.RINGAN
	var bayangan := p != Kualitas.RINGAN
	for l in find_children("*", "Light3D", true, false):
		(l as Light3D).shadow_enabled = (l as Light3D).shadow_enabled and bayangan
