"""Menyusun satu workspace semua item: satu koleksi per item, berbaris per wilayah.
Baris depan = versi game (mesh ringan + tekstur panggang), baris belakang = sumber detail yang bisa diedit.
pakai: blender -b -P ruang_kerja.py -- folder_glb folder_tekstur laporan.json keluaran.blend [lembar.png]"""
import bpy, sys, os, json, math
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import alat, hp
import i_a, i_b, i_c, i_d
import k3_a, k3_b, k3_c
from ekspor_item import KHUSUS

argv = sys.argv[sys.argv.index("--") + 1:]
dglb, dtex, lap, keluar = argv[:4]
lembar = argv[4] if len(argv) > 4 else ""
data = json.load(open(lap))

bpy.ops.wm.read_factory_settings(use_empty=True)
hp._MAT.clear()
sc = bpy.context.scene

NYALA = {"led_g": (0.2, 1.0, 0.3), "led_r": (1.0, 0.1, 0.1), "led_a": (1.0, 0.6, 0.1), "lamp_w": (0.85, 0.93, 1.0),
         "lamp_warm": (1.0, 0.7, 0.35), "lamp_cyan": (0.4, 0.95, 0.8), "lamp_red": (1.0, 0.1, 0.05),
         "screen_g": (0.15, 0.8, 0.4), "screen_b": (0.2, 0.55, 0.9), "screen_a": (0.9, 0.6, 0.2), "screen_r": (0.9, 0.2, 0.15),
         "glass": (0.6, 0.8, 0.85), "glass_dirty": (0.45, 0.55, 0.5), "liquid": (0.3, 0.8, 0.6)}
_bahan = {}


def bahan(item, kunci):
    k = (item, kunci) if kunci == "bake" else kunci
    if k in _bahan:
        return _bahan[k]
    m = bpy.data.materials.new("i_%s" % item if kunci == "bake" else kunci)
    m.use_nodes = True
    t = m.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    if kunci == "bake":
        def gambar(s, warna):
            n = t.nodes.new("ShaderNodeTexImage")
            n.image = bpy.data.images.load(os.path.join(dtex, "%s_%s.png" % (item, s)))
            n.image.pack()
            if not warna:
                n.image.colorspace_settings.name = "Non-Color"
            return n.outputs[0]
        t.links.new(gambar("a", True), b.inputs["Base Color"])
        sep = t.nodes.new("ShaderNodeSeparateColor")
        t.links.new(gambar("o", False), sep.inputs[0])
        t.links.new(sep.outputs[1], b.inputs["Roughness"])
        t.links.new(sep.outputs[2], b.inputs["Metallic"])
        nm = t.nodes.new("ShaderNodeNormalMap")
        t.links.new(gambar("n", False), nm.inputs["Color"])
        t.links.new(nm.outputs[0], b.inputs["Normal"])
    else:
        c = NYALA[kunci] + (1.0,)
        b.inputs["Base Color"].default_value = c
        if not kunci.startswith("glass"):
            b.inputs["Emission Color"].default_value = c
            b.inputs["Emission Strength"].default_value = 1.6
    _bahan[k] = m
    return m


def teks(isi, pos, tinggi, col):
    cu = bpy.data.curves.new("t", "FONT")
    cu.body = isi
    cu.size = tinggi
    cu.align_x = "CENTER"
    o = bpy.data.objects.new("label " + isi, cu)
    o.location = pos
    o.rotation_euler = (math.radians(90), 0, 0)
    col.objects.link(o)
    m = bpy.data.materials.get("label") or bpy.data.materials.new("label")
    m.diffuse_color = (0.02, 0.02, 0.02, 1)
    cu.materials.append(m)
    return o


def batas(obs):
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in obs for c in o.bound_box]
    return Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])


def wilayah_utama(w):
    for k in ("A01", "A02", "A03", "A04", "B01", "B02", "B03", "B04", "B05", "C01", "C02", "C03", "C04"):
        if w.startswith(k):
            return k
    if w.startswith("V3 "):
        return w
    return "Lempar & lain"


baris = {}
for nama in sorted(data):
    baris.setdefault(wilayah_utama(data[nama]["wilayah"]), []).append(nama)

y = 0.0
semua_game = []
urut = sorted(baris)
for wil in urut:
    induk = bpy.data.collections.new(wil)
    sc.collection.children.link(induk)
    x = 0.0
    dalam = 0.0
    lbl = bpy.data.collections.new("label " + wil)
    induk.children.link(lbl)
    for nama in baris[wil]:
        col = bpy.data.collections.new(nama)
        induk.children.link(col)
        sebelum = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(dglb, nama + ".glb"))
        obs = [o for o in bpy.data.objects if o not in sebelum and o.type == "MESH"]
        for o in obs:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            col.objects.link(o)
            bg, kunci = o.name.split("__")
            o.data.materials.clear()
            o.data.materials.append(bahan(nama, kunci.split(".")[0]))
        # bagian terpisah disusun berderet di dalam koleksinya
        lebar = 0.0
        for bg in data[nama]["bagian"] if not nama.startswith("k3_") else ["*"]:      # k3: simpul sudah di porosnya
            grup = [o for o in obs if bg == "*" or o.name.split("__")[0] == bg]
            lo, hi = batas(grup)
            d = Vector((x + lebar - lo.x, y - (lo.y + hi.y) / 2, -lo.z))
            for o in grup:
                o.location += d
            lebar += hi.x - lo.x + 0.08
        semua_game += obs
        teks("%s\n%d tri" % (nama, data[nama]["tri"]), (x + lebar / 2 - 0.04, y - 0.1, -0.14), 0.085, lbl)
        # sumber detail (bisa diedit) di belakang
        det = bpy.data.collections.new(nama + " (detail)")
        col.children.link(det)
        m = alat.bangun(nama, det, False, jarak=0.0)
        bpy.context.view_layer.update()
        mob = [o for o in det.objects if o.get("bagian") == m.daftar[0]] or list(det.objects)
        lo, hi = batas(list(det.objects))
        d = Vector((x - batas(mob)[0].x, y + 2.6 - (lo.y + hi.y) / 2, -lo.z))
        for o in det.objects:
            o.location += d
        x += max(lebar, hi.x - lo.x, 0.62) + 0.45
        dalam = max(dalam, hi.z - lo.z)
    teks(wil, (-0.7, y, 0.2), 0.26, lbl)
    y += 6.0

bpy.ops.file.pack_all()
os.makedirs(os.path.dirname(keluar), exist_ok=True)

# lantai, cahaya, kamera
bpy.ops.mesh.primitive_plane_add(size=200, location=(10, y / 2, -0.002))
lantai = bpy.context.object
lantai.name = "lantai"
ml = bpy.data.materials.new("lantai")
ml.use_nodes = True
next(n for n in ml.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.35, 0.37, 0.4, 1)
lantai.data.materials.append(ml)
w = bpy.data.worlds.new("w")
sc.world = w
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.55, 0.6, 0.68, 1)
bg.inputs["Strength"].default_value = 0.8
for rot, e in (((45, 0, 30), 2.4), ((55, 0, -60), 1.0)):
    l = bpy.data.lights.new("m", "SUN")
    l.energy = e
    o = bpy.data.objects.new("matahari", l)
    o.rotation_euler = [math.radians(a) for a in rot]
    sc.collection.objects.link(o)
cam = bpy.data.cameras.new("kamera")
oc = bpy.data.objects.new("kamera", cam)
sc.collection.objects.link(oc)
sc.camera = oc
bpy.ops.wm.save_as_mainfile(filepath=keluar)

if lembar:
    # satu gambar per wilayah dari depan atas (hanya versi game)
    for o in bpy.data.objects:
        if any(c.name.endswith("(detail)") for c in o.users_collection):
            o.hide_render = True
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    try:
        p = bpy.context.preferences.addons["cycles"].preferences
        p.compute_device_type = "OPTIX"
        p.get_devices()
        for d in p.devices:
            d.use = d.type == "OPTIX"
        sc.cycles.device = "GPU"
    except TypeError:
        pass
    sc.render.resolution_x, sc.render.resolution_y = 1900, 800
    cam.type = "ORTHO"
    for i, wil in enumerate(urut):
        obs = [o for o in semua_game if any(wil == k.name for k in bpy.data.collections if o.users_collection[0].name in [c.name for c in k.children])]
        lo, hi = batas(obs)
        pusat = (lo + hi) / 2
        arah = Vector((0.18, -1, 0.55)).normalized()
        oc.location = pusat + arah * 20
        oc.rotation_euler = (-arah).to_track_quat("-Z", "Y").to_euler()
        cam.ortho_scale = max((hi.x - lo.x) * 1.12, (hi.z - lo.z + 0.8) * 2.4, 2.0)
        for o in bpy.data.objects:
            if o.type in ("MESH", "FONT") and o.name != "lantai":
                o.hide_render = not (abs(o.matrix_world.translation.y - i * 6.0) < 2.0)
        sc.render.filepath = lembar.replace(".png", "_%s.png" % wil.split()[0])
        bpy.ops.render.render(write_still=True)
print("RUANG KERJA", len(data), keluar)
