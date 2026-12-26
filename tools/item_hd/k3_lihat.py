"""Pratinjau dan lembar periksa benda k3.
pakai: blender -b --factory-startup -P k3_lihat.py -- folder_keluar sumber=tinggi|ringan|<folder kerja berisi glb/ tex/> [hanya=a,b] [tangan=1] [sudut=0,1,2] [px=480]
Tiap gambar <nama>_<sudut>.png; tangan=1 merender senjata di tangan dari kamera pemain (FOV tegak 75)."""
import bpy, sys, os, math
from mathutils import Matrix, Vector, Euler
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import alat, hp, k3_alat
import k3_a, k3_b, k3_c, k3_d
from k3_tangan_pose import POSE

argv = sys.argv[sys.argv.index("--") + 1:]
keluar = argv[0]
op = dict(a.split("=", 1) for a in argv[1:])
sumber, px = op.get("sumber", "tinggi"), int(op.get("px", 480))
os.makedirs(keluar, exist_ok=True)
G = hp.G
NYALA = {"led_g": (0.2, 1.0, 0.3), "led_r": (1.0, 0.1, 0.1), "led_a": (1.0, 0.6, 0.1), "lamp_w": (0.85, 0.93, 1.0), "lamp_warm": (1.0, 0.7, 0.35),
         "screen_g": (0.15, 0.8, 0.4), "screen_a": (0.9, 0.6, 0.2), "glass": (0.7, 0.85, 0.88), "glass_dirty": (0.45, 0.55, 0.5), "liquid": (0.3, 0.8, 0.6)}


O = (0, 0, 0)
BUKA = {("k3_beban", "sakelar"): ([(35, 0, 0), (35, 0, 0), (35, 0, 0), (-35, 0, 0), (35, 0, 0)], O), ("k3_beban", "jarum"): ((0, 0, 21.6), O),
        ("k3_tekanan", "tuas"): ([(-50, 0, 0), O, (-50, 0, 0), O], O), ("k3_tekanan", "jarum"): ([(0, 0, -75), (0, 0, -15), (0, 0, 15), (0, 0, 75)], O),
        ("k3_ketukan", "palu"): ((-25, 0, 0), O), ("k3_peti", "tutup"): ((75, 0, 0), O), ("k3_brankas", "daun"): ((0, -103, 0), O),
        ("k3_loker", "daun"): ((0, -109, 0), O), ("k3_akumulator", "tuas"): ((-63, 0, 0), O), ("k3_turbin_panel", "laci"): (O, (0, 0, -0.12)),
        ("k3_katup_merah", "roda"): ((0, 0, 40), O)}


def awal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hp._MAT.clear()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = int(op.get("sampel", 24))
    sc.cycles.use_denoising = True
    try:
        p = bpy.context.preferences.addons["cycles"].preferences
        for j in ("OPTIX", "CUDA"):
            p.compute_device_type = j
            p.get_devices()
            if any(d.type == j for d in p.devices):
                for d in p.devices:
                    d.use = d.type == j
                sc.cycles.device = "GPU"
                break
    except Exception as e:
        print("CPU", e)
    sc.view_settings.view_transform = "AgX"
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    b = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    b.inputs["Color"].default_value = (0.42, 0.46, 0.52, 1)
    b.inputs["Strength"].default_value = float(op.get("dunia", 0.55))
    return sc


def bahan_glb(item, k, dtex):
    m = bpy.data.materials.new(k)
    m.use_nodes = True
    t = m.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    if k != "bake":
        c = NYALA.get(k, (1, 0, 1)) + (1,)
        b.inputs["Base Color"].default_value = c
        if k.startswith("glass") or k == "liquid":
            b.inputs["Transmission Weight"].default_value = 0.0
            b.inputs["Alpha"].default_value = 0.3 if k != "liquid" else 0.7
            b.inputs["Roughness"].default_value = 0.1
        else:
            b.inputs["Emission Color"].default_value = c
            b.inputs["Emission Strength"].default_value = 1.5
        return m

    def g(s, warna):
        n = t.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(os.path.join(dtex, "%s_%s.png" % (item, s)))
        if not warna:
            n.image.colorspace_settings.name = "Non-Color"
        return n.outputs[0]
    t.links.new(g("a", True), b.inputs["Base Color"])
    sp = t.nodes.new("ShaderNodeSeparateColor")
    t.links.new(g("o", False), sp.inputs[0])
    t.links.new(sp.outputs[1], b.inputs["Roughness"])
    t.links.new(sp.outputs[2], b.inputs["Metallic"])
    nm = t.nodes.new("ShaderNodeNormalMap")
    t.links.new(g("n", False), nm.inputs["Color"])
    t.links.new(nm.outputs[0], b.inputs["Normal"])
    return m


def muat(nama, hanya=None, dasar=Matrix(), tukar={}):
    """semua bagian di porosnya; dasar = transformasi Godot benda"""
    col = bpy.data.collections.new(nama)
    bpy.context.scene.collection.children.link(col)
    m = alat.bangun(nama, col, sumber != "tinggi", jarak=0.0)
    poros = k3_alat.POROS[nama]
    if sumber not in ("tinggi", "ringan"):
        for o in list(col.objects):
            bpy.data.objects.remove(o)
        lama = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(sumber, "glb", nama + ".glb"))
        bh = {}
        for o in [o for o in bpy.data.objects if o not in lama]:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            if o.type != "MESH":
                continue
            col.objects.link(o)
            b, k = o.name.split("__")
            k = k.split(".")[0]
            if b != "utuh" and b not in poros:       # salinan dari k3_simpul
                bpy.data.objects.remove(o)
                continue
            o.location = (0, 0, 0)
            o["bagian"] = b
            o.data.materials.clear()
            o.data.materials.append(bh.setdefault(k, None) or bh.__setitem__(k, bahan_glb(nama, k, os.path.join(sumber, "tex"))) or bh[k])
    bpy.context.view_layer.update()
    hasil = []
    for o in list(col.objects):
        b = o["bagian"]
        if hanya is not None and b not in hanya:
            bpy.data.objects.remove(o)
            continue
        asli = o.matrix_world.copy()
        for i, p in enumerate(tukar.get(b, poros.get(b, [(0, 0, 0)]) if not op.get("lepas") else [(0, 0, 0)])):
            q = o if i == 0 else o.copy()
            if i:
                col.objects.link(q)
            putar = Matrix()
            if op.get("buka") and (nama, b) in BUKA:      # keadaan terbuka: putaran Godot (derajat) atau geser
                r, g = BUKA[nama, b]
                r = r[i % len(r)] if isinstance(r, list) else r
                putar = Matrix.Translation(Vector(g)) @ Euler([math.radians(v) for v in r], "ZXY").to_matrix().to_4x4()
            q.matrix_world = G @ dasar @ Matrix.Translation(Vector(p)) @ putar @ G.inverted() @ asli
            hasil.append(q)
    bpy.context.view_layer.update()
    return hasil


def kotak(obs):
    dg = bpy.context.evaluated_depsgraph_get()
    pts = [o.matrix_world @ Vector(c) for o in obs for c in o.evaluated_get(dg).bound_box]
    return Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])


def cahaya(pusat, R):
    for arah, e, uk, w in (((-0.7, -0.9, 1.1), 26, 1.2, (1, 0.95, 0.88)), ((1.1, -0.5, 0.5), 9, 1.5, (0.75, 0.85, 1)), ((0.2, 1.1, 0.9), 14, 1.0, (0.85, 0.92, 1))):
        l = bpy.data.lights.new("l", "AREA")
        l.energy, l.size, l.color = e * R * R, uk * R, w
        o = bpy.data.objects.new("l", l)
        o.location = pusat + Vector(arah).normalized() * R * 2.4
        o.rotation_euler = (pusat - o.location).to_track_quat("-Z", "Y").to_euler()
        bpy.context.scene.collection.objects.link(o)


def kamera(sc, loc, arah, lensa=None, fov=None, atas="Y"):
    c = bpy.data.cameras.new("k")
    o = bpy.data.objects.new("k", c)
    sc.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = Vector(arah).to_track_quat("-Z", atas).to_euler()
    c.clip_start = 0.01
    if fov:
        c.sensor_fit, c.angle = "VERTICAL", math.radians(fov)
    else:
        c.sensor_fit, c.lens = "HORIZONTAL", lensa or 60
    sc.camera = o
    return o


# sudut: arah kamera -> benda dalam ruang Blender (depan benda = +Y)
SUDUT = [Vector((-0.62, 0.95, 0.62)), Vector((0.05, 1, 0.12)), Vector((0.8, -0.75, 0.5)), Vector((0.05, 0.35, 1)), Vector((-1, 0.0, 0.12)), Vector((1, 0.0, 0.12))]
daftar = op["hanya"].split(",") if op.get("hanya") else [n for n in sorted(alat.ITEM) if n.startswith("k3_")]

if op.get("tangan"):
    for nama in (op["hanya"].split(",") if op.get("hanya") else POSE):
        ps = POSE[nama]
        for mode in op.get("mode", "siap,bidik").split(","):
            if mode not in ps and mode not in ("kiri", "kanan", "bawah"):
                continue
            sc = awal()
            pos, rot = ps.get(mode, ((0, 0, 0), (0, 0, 0)))
            T = Matrix.Translation(Vector(pos)) @ Euler([math.radians(a) for a in rot], "ZXY").to_matrix().to_4x4()
            muat(nama, None, T)
            for bagian, item, p in ps["tangan"]:
                muat(item, [bagian], T @ Matrix.Translation(Vector(p)), {bagian: [(0, 0, 0)]})
            cahaya(G @ Vector((-0.1, 0.1, -0.3)), 0.8)
            cahaya(G @ Vector((0, 0.2, 0.1)), 0.7)
            bpy.ops.mesh.primitive_plane_add(size=8, location=G @ Vector((0, 0, -3)), rotation=(math.radians(90), 0, 0))
            mt = bpy.data.materials.new("d")
            mt.use_nodes = True
            next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.10, 0.09, 0.07, 1)
            bpy.context.object.data.materials.append(mt)
            kamera(sc, (0, 0, 0), (0, 1, 0), fov=75 if mode == "siap" else 60, atas="Y")
            sc.camera.rotation_euler = (math.radians(90), 0, 0)
            if mode not in ps:
                a = {"kiri": (-1, 0.15, 0.55), "kanan": (1, 0.1, 0.25), "bawah": (-0.6, 0.5, -0.8)}[mode]
                a = (G @ Vector(a)).normalized()
                t = G @ Vector((0, 0, -0.08 if nama in ("k3_p9", "k3_pisau") else -0.2))
                j = 0.5 if nama in ("k3_p9", "k3_pisau") else 0.8
                sc.camera.location = t + a * j
                sc.camera.rotation_euler = (-a).to_track_quat("-Z", "Y").to_euler()
                sc.camera.data.angle = math.radians(42)
            sc.render.resolution_x, sc.render.resolution_y = int(px * 16 / 9), px
            sc.render.filepath = os.path.join(keluar, "tangan_%s_%s.png" % (nama, mode))
            bpy.ops.render.render(write_still=True)
    print("SELESAI TANGAN")
    sys.exit()

if op.get("rakit"):
    from k3_poros import isi_poros, rakitan
    isi_poros()
    daftar = sorted({a for a, _ in rakitan()})
for nama in daftar:
    sc = awal()
    obs = muat(nama)
    if op.get("rakit"):
        for (a, b), M in rakitan().items():
            if a == nama:
                obs += muat(b, None, M)
    if op.get("tutup"):
        for o in obs:
            if o["bagian"] in op["tutup"].split(","):
                o.hide_render = True
    lo, hi = kotak(obs)
    pusat, R = (lo + hi) / 2, (hi - lo).length / 2
    cahaya(pusat, R)
    bpy.ops.mesh.primitive_plane_add(size=R * 30, location=(pusat.x, pusat.y, lo.z - 0.0005))
    mt = bpy.data.materials.new("lantai")
    mt.use_nodes = True
    next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.16, 0.17, 0.18, 1)
    bpy.context.object.data.materials.append(mt)
    sc.render.resolution_x = sc.render.resolution_y = px
    for s in map(int, op.get("sudut", "0").split(",")):
        a = SUDUT[s].normalized()
        kamera(sc, pusat + a * R * 3.6, -a, 58)
        sc.render.filepath = os.path.join(keluar, "%s_%d.png" % (nama, s))
        bpy.ops.render.render(write_still=True)
print("SELESAI", len(daftar))
