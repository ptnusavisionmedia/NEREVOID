"""Membangun satu workspace: koleksi PUSTAKA (tiap modul) + koleksi per wilayah (instans di posisi asli).
pakai: blender -b -P bangun_hd.py -- posisi.json keluaran.blend folder_render [render=modul|wilayah|semua|tidak] [hanya=a,b]"""
import bpy, sys, json, math, os, importlib
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import hp

argv = sys.argv[sys.argv.index("--") + 1:]
posisi, keluar, fr = argv[0], argv[1], argv[2]
opsi = dict(a.split("=") for a in argv[3:])
M = {}
for nm in ("m_a", "m_b", "m_c"):
    if os.path.exists(os.path.join(HERE, nm + ".py")):
        M.update(importlib.import_module(nm).M)
os.makedirs(fr, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def koleksi(nama, induk):
    c = bpy.data.collections.new(nama)
    induk.children.link(c)
    return c


pustaka = koleksi("PUSTAKA (semua modul)", scene.collection)
peta = koleksi("WILAYAH", scene.collection)
data = json.load(open(posisi, encoding="utf-8"))["rooms"]
# modul besar yang tidak tercatat sebagai instans di peta: diletakkan di wilayahnya
TAMBAHAN = {"C01": [("pump_main", 0.0, 0.0)], "B03": [("tank_l_broken", 0.0, 0.0), ("tank_l", 0.0, 0.0)], "A02": [("desk_guard", 0.0, 0.0)],
            "B06": [("safe_door_closed", 0.0, 0.0)], "B05": [("motor_block", 0.0, 0.0)],
            "B04": [("safe_body", 0.0, 0.0), ("safe_door_open", 0.0, 0.0)], "AB": [("ladder_wall", 0.0, 0.0)],
            "B02": [("valve_stem", 0.0, 0.0)], "C04": [("sub_mini", 0.0, 0.0)]}

# ------------------------------------------------------------------ pustaka
modul_col, batas = {}, {}
KOLOM = 8
for i, nama in enumerate(sorted(M)):
    c = koleksi(nama, pustaka)
    m = hp.Modul(nama, c)
    M[nama](m)
    modul_col[nama] = c
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(b) for o in c.objects for b in o.bound_box]
    lo = Vector([min(p[k] for p in pts) for k in range(3)])
    hi = Vector([max(p[k] for p in pts) for k in range(3)])
    batas[nama] = (lo, hi)
    print("MODUL %s objek %d  lebar %.2f tinggi %.2f dalam %.2f" % (nama, len(c.objects), hi.x - lo.x, hi.z - lo.z, hi.y - lo.y))


def teks(nama, isi, lok, uk, col, warna=(0.8, 0.8, 0.8, 1)):
    cu = bpy.data.curves.new(nama, "FONT")
    cu.body, cu.size, cu.align_x = isi, uk, "CENTER"
    ob = bpy.data.objects.new(nama, cu)
    mt = bpy.data.materials.get("label") or bpy.data.materials.new("label")
    mt.diffuse_color = warna
    cu.materials.append(mt)
    ob.location = lok
    col.objects.link(ob)
    return ob


def instans(nama, mat4, col, label):
    e = bpy.data.objects.new(label, None)
    e.instance_type, e.instance_collection = "COLLECTION", modul_col[nama]
    e.empty_display_size = 0.1
    e.matrix_world = mat4
    col.objects.link(e)
    return e


# ------------------------------------------------------------------ wilayah
G, Gi = hp.G, hp.G.inverted()
dek = {"A": 0, "B": 1, "C": 2}
kursor = {0: 0.0, 1: 0.0, 2: 0.0}
kotak_wilayah = {}
for rid, r in data.items():
    isi = [p for p in r["posisi"] if p[0] in M]
    extra = [t for t in TAMBAHAN.get(rid, []) if t[0] in M]
    if not isi and not extra:
        continue
    d = dek.get(rid[0], 0)
    lebar, dalam = r["x1"] - r["x0"], r["z1"] - r["z0"]
    wc = koleksi("%s %s" % (rid, r["title"]), peta)
    ox, oy = kursor[d] + lebar / 2, -40.0 - d * 30.0
    kursor[d] += max(lebar, 8.0) + 4.0
    cx, cz = (r["x0"] + r["x1"]) / 2, (r["z0"] + r["z1"]) / 2
    alas = hp.Modul("lantai_" + rid, wc)
    geser = Matrix.Translation((ox, oy, 0))
    for o in [alas.kotak("baja:gelap", (0, -0.06, 0), (lebar, 0.1, dalam), 0.01),
              alas.kotak("cat:gelap", (0, 1.4, -dalam / 2 - 0.08), (lebar, 2.9, 0.1), 0.01),
              alas.kotak("cat:gelap", (-lebar / 2 - 0.08, 1.4, 0), (0.1, 2.9, dalam), 0.01)]:
        o.matrix_world = geser @ o.matrix_world
    teks("label_" + rid, "%s  %s" % (rid, r["title"]), (ox, oy - dalam / 2 - 1.0, 0.0), 0.7, wc)
    for p in isi:
        k, x, y, z = p[0], p[1], p[2], p[3]
        basis = Matrix(((p[4], p[7], p[10]), (p[5], p[8], p[11]), (p[6], p[9], p[12]))).to_4x4()
        xf = Matrix.Translation((x - cx, y - r["y"], z - cz)) @ basis
        instans(k, geser @ G @ xf @ Gi, wc, "%s_%s" % (rid, k))
    for i, (k, _, _) in enumerate(extra):
        lo, hi = batas[k]
        instans(k, geser @ Matrix.Translation((-lebar / 2 + 1.5 + i * 2.5 - (lo.x if i == 0 else 0), 0, 0)), wc, "%s_%s" % (rid, k))
    kotak_wilayah[rid] = (ox, oy, lebar, dalam, wc, r["title"])

# pustaka dipajang berjajar di baris depan
x = y = 0.0
for i, nama in enumerate(sorted(M)):
    lo, hi = batas[nama]
    geser = Vector(((i % KOLOM) * 7.0, (i // KOLOM) * 7.0 + 10.0, 0))
    for o in modul_col[nama].objects:
        o.matrix_world = Matrix.Translation(geser) @ o.matrix_world
    modul_col[nama].instance_offset = geser
    batas[nama] = (lo + geser, hi + geser)
    teks("nama_" + nama, nama, (geser.x, geser.y - 3.0, 0.01), 0.45, pustaka)

# ------------------------------------------------------------------ cahaya & render
w = bpy.data.worlds.new("w")
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.045, 0.055, 0.065, 1)
scene.world = w


def matahari(nama, arah, kuat, warna, sudut):
    l = bpy.data.lights.new(nama, "SUN")
    l.energy, l.color, l.angle = kuat, warna, math.radians(sudut)
    o = bpy.data.objects.new(nama, l)
    o.rotation_euler = Vector(arah).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(o)


matahari("utama", (-0.5, 0.65, -0.62), 3.4, (1.0, 0.9, 0.78), 6)
matahari("isi", (0.75, 0.35, -0.3), 1.1, (0.6, 0.75, 1.0), 30)
matahari("tepi", (0.2, -0.8, -0.35), 1.8, (0.7, 0.85, 1.0), 4)

cam = bpy.data.cameras.new("cam")
cam.lens = 70
co = bpy.data.objects.new("cam", cam)
scene.collection.objects.link(co)
scene.camera = co
scene.render.engine = "CYCLES"
scene.cycles.samples = 40
scene.cycles.use_denoising = True
prefs = bpy.context.preferences.addons["cycles"].preferences
for jenis in ("OPTIX", "CUDA"):
    try:
        prefs.compute_device_type = jenis
    except TypeError:
        continue
    prefs.get_devices()
    ada = False
    for dv in prefs.devices:
        dv.use = dv.type == jenis
        ada |= dv.use
    if ada:
        scene.cycles.device = "GPU"
        break
scene.view_settings.view_transform = "AgX"
print("render device", scene.cycles.device)


def bidik(lo, hi, arah, ruang=1.12):
    pusat = (lo + hi) / 2
    R = (hi - lo).length / 2 * ruang
    a = Vector(arah).normalized()
    sudut = 2 * math.atan(16.0 / cam.lens)
    if scene.render.resolution_x > scene.render.resolution_y:
        sudut = 2 * math.atan(16.0 / cam.lens * scene.render.resolution_y / scene.render.resolution_x)
    co.location = pusat + a * (R / math.sin(sudut / 2))
    co.rotation_euler = (-a).to_track_quat("-Z", "Y").to_euler()


def tampilkan(aktif):
    for c in list(pustaka.children) + list(peta.children):
        c.hide_render = c not in aktif
    pustaka.hide_render = not any(c in aktif for c in pustaka.children)
    peta.hide_render = not any(c in aktif for c in peta.children)


mode = opsi.get("render", "tidak")
hanya = opsi.get("hanya", "").split(",") if opsi.get("hanya") else None
lantai = bpy.data.meshes.new("studio")
lantai.from_pydata([(-6, -6, 0), (6, -6, 0), (6, 6, 0), (-6, 6, 0)], [], [(0, 1, 2, 3)])
lantai.materials.append(hp.m_lunak("studio_lantai", 0x33373B, 0.9))
studio = bpy.data.objects.new("studio", lantai)
scene.collection.objects.link(studio)
if mode in ("modul", "semua"):
    scene.render.resolution_x = scene.render.resolution_y = 640
    for nama in sorted(M):
        if hanya and nama not in hanya:
            continue
        lo, hi = batas[nama]
        tampilkan([modul_col[nama]])
        studio.hide_render = False
        studio.location = ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, min(0.0, lo.z) - 0.002)
        arah = (0.55, -1.0, 0.45)
        if nama.startswith("shards") or nama == "nv2_shards":
            arah = (0.2, -0.5, 1.0)
        bidik(lo, hi, arah)
        scene.render.filepath = os.path.join(fr, "modul_%s.png" % nama)
        bpy.ops.render.render(write_still=True)
        print("RENDER", nama, flush=True)
if mode in ("wilayah", "semua"):
    scene.render.resolution_x, scene.render.resolution_y = 1400, 900
    studio.hide_render = True
    for rid, (ox, oy, lebar, dalam, wc, judul) in kotak_wilayah.items():
        if hanya and rid not in hanya:
            continue
        pakai = [wc] + list({o.instance_collection for o in wc.objects if o.instance_collection})
        tampilkan(pakai)
        for c in pakai[1:]:
            c.hide_render = False
        pustaka.hide_render = False
        # sembunyikan objek pustaka asli, instansnya tetap tampil
        lc = bpy.context.view_layer.layer_collection.children[pustaka.name]
        pusat_lo = Vector((ox - lebar / 2, oy - dalam / 2, 0))
        pusat_hi = Vector((ox + lebar / 2, oy + dalam / 2, 2.2))
        bidik(pusat_lo, pusat_hi, (0.45, -0.8, 0.85), 1.0)
        scene.render.filepath = os.path.join(fr, "wilayah_%s.png" % rid)
        bpy.ops.render.render(write_still=True)
        print("RENDER", rid, flush=True)

for c in list(pustaka.children) + list(peta.children) + [pustaka, peta]:
    c.hide_render = False
studio.hide_render = True
studio.hide_viewport = True
# buka file langsung terlihat: tampilan material, seluruh workspace masuk bingkai
xs = [v for lo, hi in batas.values() for v in (lo, hi)]
for sc in bpy.data.screens:
    for ar in sc.areas:
        if ar.type == "VIEW_3D":
            sp = ar.spaces.active
            sp.shading.type = "MATERIAL"
            sp.clip_end = 2000
            r3 = sp.region_3d
            r3.view_perspective = "PERSP"
            r3.view_location = (27.0, 28.0, 0.0)
            r3.view_distance = 75.0
            r3.view_rotation = Vector((0.35, -0.75, 0.6)).to_track_quat("Z", "Y")
bpy.ops.wm.save_as_mainfile(filepath=keluar)
print("SELESAI", keluar)
