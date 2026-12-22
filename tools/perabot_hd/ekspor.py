"""Versi game dari model HD: geometri hemat, digabung, didekimasi, warna/kasar/logam/normal dipanggang.
pakai: blender -b -P ekspor.py -- folder_glb folder_tekstur laporan.json [hanya=a,b]"""
import bpy, bmesh, sys, os, json, math, importlib
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import hp
from renggang import renggangkan
hp.LOD = True

argv = sys.argv[sys.argv.index("--") + 1:]
dglb, dtex, lap = argv[0], argv[1], argv[2]
opsi = dict(a.split("=") for a in argv[3:])
os.makedirs(dglb, exist_ok=True)
os.makedirs(dtex, exist_ok=True)
M = {}
for nm in ("m_a", "m_b", "m_c"):
    M.update(importlib.import_module(nm).M)

KHUSUS = {"led_g": "led_g", "led_r": "led_r", "led_a": "led_a", "lampu_putih": "lamp_w", "lampu_hangat": "lamp_warm",
          "lampu_sian": "lamp_cyan", "lampu_merah": "lamp_red", "layar_hijau": "screen_g", "layar_biru": "screen_b",
          "layar_amber": "screen_a", "layar_merah": "screen_r", "kaca": "glass", "kaca_": "glass", "kaca_kotor": "glass_dirty",
          "kaca_tangki": "glass", "cairan": "liquid"}
BESAR = ["tank_l", "tank_l_broken", "tank_m", "tank_s", "motor_block", "safe_body", "safe_door_closed", "safe_door_open", "console_seg",
         "rack_equip", "diving_suit", "shelf_unit", "workbench", "crate_l"]
KECIL = ["bunk_stool", "case_hard", "fire_ext", "med_box", "valve_wheel", "radio_charger", "ladder_wall", "shards", "nv2_shards", "barrel"]


def anggaran(n):
    if n.startswith("lamp"):
        return 1500
    if n == "pump_main":
        return 13700
    return 24000 if n in BESAR else 5000 if n in KECIL else 12000


def kosongkan():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hp._MAT.clear()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 12
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for jenis in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = jenis
        except TypeError:
            continue
        prefs.get_devices()
        ada = False
        for d in prefs.devices:
            d.use = d.type == jenis
            ada |= d.use
        if ada:
            sc.cycles.device = "GPU"
            break


def aktifkan(obs, aktif):
    bpy.context.view_layer.update()
    for o in list(bpy.context.scene.collection.all_objects):
        o.select_set(False)
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = aktif


def jadikan_mesh(col):
    dg = bpy.context.evaluated_depsgraph_get()
    hasil = []
    for o in list(col.objects):
        ev = o.evaluated_get(dg)
        try:
            me = bpy.data.meshes.new_from_object(ev, depsgraph=dg)
        except RuntimeError:
            continue
        if not me.polygons:
            continue
        me.transform(o.matrix_world)
        if o.matrix_world.determinant() < 0:
            me.flip_normals()
        n = bpy.data.objects.new("g", me)
        col.objects.link(n)
        hasil.append(n)
    for o in list(col.objects):
        if o not in hasil:
            bpy.data.objects.remove(o)
    return hasil


def gabung(obs, nama):
    aktifkan(obs, obs[0])
    if len(obs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = nama
    return o


def tri(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def segitigakan(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(o.data)
    bm.free()


def sambungan(mt):
    t = mt.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    out = next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL")
    return t, b, out


def sumber(t, soket, warna=False):
    if soket.is_linked:
        return soket.links[0].from_socket
    n = t.nodes.new("ShaderNodeRGB" if warna else "ShaderNodeValue")
    n.outputs[0].default_value = soket.default_value
    return n.outputs[0]


def panggang(o, ukuran, nama):
    """tiga gambar: albedo, orm (G=kasar, B=logam), normal"""
    mats = [m for m in o.data.materials]
    gbr = {k: bpy.data.images.new("%s_%s" % (nama, k), ukuran, ukuran, alpha=False) for k in "aon"}
    gbr["o"].colorspace_settings.name = "Non-Color"
    gbr["n"].colorspace_settings.name = "Non-Color"
    simpan = {}
    for mt in mats:
        t, b, out = sambungan(mt)
        it = t.nodes.new("ShaderNodeTexImage")
        t.nodes.active = it
        em = t.nodes.new("ShaderNodeEmission")
        komb = t.nodes.new("ShaderNodeCombineColor")
        komb.inputs[0].default_value = 1.0
        t.links.new(sumber(t, b.inputs["Roughness"]), komb.inputs[1])
        t.links.new(sumber(t, b.inputs["Metallic"]), komb.inputs[2])
        simpan[mt] = (it, em, komb.outputs[0], sumber(t, b.inputs["Base Color"], True))
    bk = bpy.context.scene.render.bake
    bk.margin = 6
    aktifkan([o], o)
    for k, tipe in (("a", "EMIT"), ("o", "EMIT"), ("n", "NORMAL")):
        for mt in mats:
            t, b, out = sambungan(mt)
            it, em, orm, alb = simpan[mt]
            it.image = gbr[k]
            t.nodes.active = it
            if tipe == "EMIT":
                t.links.new(alb if k == "a" else orm, em.inputs["Color"])
                t.links.new(em.outputs[0], out.inputs["Surface"])
            else:
                t.links.new(b.outputs[0], out.inputs["Surface"])
        bpy.ops.object.bake(type=tipe, margin=6)
        im = gbr[k]
        im.filepath_raw = os.path.join(dtex, "%s_%s.jpg" % (nama, k))
        im.file_format = "JPEG"
        im.save(quality=90)


daftar = sorted(n for n in M if n != "sub_mini")
if opsi.get("hanya"):
    daftar = opsi["hanya"].split(",")
laporan = json.load(open(lap)) if os.path.exists(lap) else {}
for nama in daftar:
    kosongkan()
    col = bpy.data.collections.new(nama)
    bpy.context.scene.collection.children.link(col)
    M[nama](hp.Modul(nama, col))
    bpy.context.view_layer.update()
    obs = jadikan_mesh(col)
    kelompok = {}
    for o in obs:
        mn = o.data.materials[0].name[3:]     # buang "nv_"
        kelompok.setdefault(KHUSUS.get(mn, "bake"), []).append(o)
    jadi = []
    for k, lst in kelompok.items():
        o = gabung(lst, "%s__%s" % (nama, k))
        segitigakan(o)
        jadi.append(o)
    total = sum(tri(o) for o in jadi)
    batas = anggaran(nama)
    asal = total
    badan = next((o for o in jadi if o.name.endswith("__bake")), None)
    if badan and total > batas:
        for _ in range(3):
            sisa = total - tri(badan)
            rasio = max(0.08, (batas - sisa) / max(1, tri(badan)))
            md = badan.modifiers.new("d", "DECIMATE")
            md.ratio = min(1.0, rasio * 0.98)
            aktifkan([badan], badan)
            bpy.ops.object.modifier_apply(modifier="d")
            segitigakan(badan)
            total = sum(tri(o) for o in jadi)
            if total <= batas * 1.03:
                break
    sisa = renggangkan([o.data for o in jadi])
    if sisa:
        print('SEBIDANG', nama, sisa, flush=True)
    # sentuhan dengan bidang ruangan (dinding, lantai, peti di bawahnya). Koordinat Blender: -y = depan game, z = atas
    for o in jadi:
        for v in o.data.vertices:
            if nama == "fire_ext":
                v.co.y -= 0.004
            elif nama in ("shelf_unit", "crate_l", "crate_s"):
                v.co.z += 0.004
            elif nama.startswith("lamp_strip"):
                v.co.x *= 0.994
            elif nama.startswith("lamp_cage") and o.name.split("__")[1].startswith("lamp"):
                v.co.y -= 0.004
            elif nama == "cabinet_power" and abs(v.co.z - 0.05) < 0.0015:
                v.co.z = 0.054
    if badan:
        me = badan.data
        while me.uv_layers:
            me.uv_layers.remove(me.uv_layers[0])
        me.uv_layers.new(name="UVMap")
        aktifkan([badan], badan)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.0, area_weight=0.0, scale_to_bounds=False)
        bpy.ops.uv.average_islands_scale()
        bpy.ops.uv.pack_islands(margin=0.003, rotate=True)
        bpy.ops.object.mode_set(mode="OBJECT")
        ukuran = 512 if nama.startswith("lamp") or nama in KECIL else 1024
        if nama in ("pump_main", "motor_block"):
            ukuran = 2048
        panggang(badan, ukuran, nama)
    for o in jadi:
        o.data.materials.clear()
        o.data.shade_smooth()
        o.data.set_sharp_from_angle(angle=math.radians(40))
        if not o.data.uv_layers:
            o.data.uv_layers.new(name="UVMap")
    aktifkan(jadi, jadi[0])
    bpy.ops.export_scene.gltf(filepath=os.path.join(dglb, nama + ".glb"), export_format="GLB", use_selection=True, export_apply=True,
                              export_materials="NONE", export_tangents=True, export_yup=True)
    pts = [Vector(v.co) for o in jadi for v in o.data.vertices]
    lo = [min(p[k] for p in pts) for k in range(3)]
    hi = [max(p[k] for p in pts) for k in range(3)]
    laporan[nama] = {"tri": total, "tri_sebelum_dekimasi": asal, "mesh": sorted(o.name.split("__")[1] for o in jadi),
                     "bawah": [round(lo[0], 2), round(lo[2], 2), round(-hi[1], 2)],
                     "ukuran": [round(hi[0] - lo[0], 2), round(hi[2] - lo[2], 2), round(hi[1] - lo[1], 2)]}
    json.dump(laporan, open(lap, "w"), indent=1)
    print("EKSPOR", nama, total, "dari", asal, laporan[nama]["mesh"], flush=True)
print("SELESAI EKSPOR", len(laporan))
