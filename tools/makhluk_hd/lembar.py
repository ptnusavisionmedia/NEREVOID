"""Lembar periksa: render model jadi (GLB + tekstur panggang) dari beberapa arah dan pose.
pakai: blender -b --factory-startup -P lembar.py -- folder_keluaran nama [mode=lengkap|kepala] """
import bpy, sys, os, math
from mathutils import Vector, Euler

argv = sys.argv[sys.argv.index("--") + 1:]
D, nama = argv[:2]
mode = argv[2].split("=")[1] if len(argv) > 2 else "lengkap"
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, "blend", nama + ".blend"))
sc = bpy.context.scene
ob = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
R = 0.0174533


def pose(p):
    for o in ob.values():
        o.rotation_euler = (0, 0, 0)
    for k, r in p.items():
        if k in ob:
            # sudut dalam sumbu Godot (x, y, z) -> blender (x, z, -y)
            ob[k].rotation_euler = Euler((r[0] * R, -r[2] * R, r[1] * R))
    bpy.context.view_layer.update()


JALAN = {"pahaL": (32, 0, 0), "betisL": (-22, 0, 0), "pahaR": (-24, 0, 0), "betisR": (-34, 0, 0), "lenganL": (-28, 0, 0), "hastaL": (18, 0, 0),
         "lenganR": (52, 0, 0), "hastaR": (30, 0, 0), "badan": (-8, 6, 0), "kepala": (8, -10, 6)}
TEKUK = {"pahaL": (60, 0, 0), "betisL": (-60, 0, 0), "pahaR": (-20, 0, 12), "betisR": (-60, 0, 0), "lenganL": (60, 0, -20), "hastaL": (60, 0, 0),
         "lenganR": (20, 0, 60), "hastaR": (60, 0, 0), "badan": (-15, 20, 0), "kepala": (15, 30, 0)}
if nama == "anakan":
    JALAN = {"kaki%d" % i: (0, 18 * (-1) ** i, (14 if i % 2 else 0) * (-1 if i < 4 else 1)) for i in range(1, 7)}
    TEKUK = {"kaki%d" % i: (20, 0, 40 * (-1 if i < 4 else 1)) for i in range(1, 7)} | {"kepala": (20, 20, 0)}
if nama == "induk":
    JALAN = {"cangkangL": (0, 70, 0), "cangkangR": (0, -70, 0), "lenganL": (45, 0, -10), "lenganR": (25, 0, 20), "hastaL": (40, 0, 0), "hastaR": (30, 0, 0), "kepala": (10, 0, 5)}
    TEKUK = {"cangkangL": (0, 30, 0), "cangkangR": (0, -30, 0), "lenganL": (60, 0, -40), "lenganR": (-20, 0, 60), "hastaL": (60, 0, 0), "hastaR": (60, 0, 0),
             **{"tentakel%d" % i: (25, 20, 0) for i in range(1, 7)}}
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
pr = bpy.context.preferences.addons["cycles"].preferences
try:
    pr.compute_device_type = "CUDA"
    pr.get_devices()
    for d in pr.devices:
        d.use = d.type == "CUDA"
    if any(d.use for d in pr.devices):
        sc.cycles.device = "GPU"
except TypeError:
    pass
sc.render.use_persistent_data = True
sc.cycles.samples = 10
sc.cycles.use_denoising = True
sc.view_settings.view_transform = "AgX"
w = sc.world or bpy.data.worlds.new("w")
sc.world = w
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.12, 0.15, 0.17, 1)
bg.inputs[1].default_value = 0.8
pose({})
pts = [o.matrix_world @ Vector(c) for o in ob.values() for c in o.bound_box]
H = max(p.z for p in pts)
W = max(max(abs(p.x), abs(p.y)) for p in pts)


def lampu(pos, kuat, uk, warna):
    l = bpy.data.lights.new("l", "AREA")
    l.energy, l.size, l.color = kuat, uk, warna
    o = bpy.data.objects.new("l", l)
    sc.collection.objects.link(o)
    o.location = pos
    o.rotation_euler = (Vector((0, 0, H * 0.55)) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()


q = H * H
lampu((-1.3 * H, 1.5 * H, 1.6 * H), 55 * q, H * 0.7, (1, 0.93, 0.82))
lampu((1.6 * H, 0.3 * H, 1.0 * H), 22 * q, H * 0.5, (0.6, 0.85, 1))
lampu((0.3 * H, -1.8 * H, 1.5 * H), 40 * q, H * 0.5, (0.6, 0.9, 1))
bpy.ops.mesh.primitive_plane_add(size=H * 14)
lt = bpy.context.object
ml = bpy.data.materials.new("lantai")
ml.use_nodes = True
next(n for n in ml.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.06, 0.065, 0.07, 1)
lt.data.materials.append(ml)
km = bpy.data.cameras.new("k")
ko = bpy.data.objects.new("k", km)
sc.collection.objects.link(ko)
sc.camera = ko
km.type = "ORTHO"


def jepret(berkas, az, el=6, tgt=None, luas=None, uk=(520, 760)):
    t = Vector(tgt or (0, 0, H * 0.5))
    a, e = az * R, el * R        # az 0 = dari depan (+Y blender = -Z game)
    d = Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))
    ko.location = t + d * H * 5
    ko.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    km.ortho_scale = luas or max(H * 1.12, W * (2.7 if nama == "anakan" else 2.15) * uk[1] / uk[0])
    km.clip_end = H * 30
    sc.render.resolution_x, sc.render.resolution_y = uk
    sc.render.filepath = os.path.join(D, "lembar", berkas)
    sc.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)


os.makedirs(os.path.join(D, "lembar"), exist_ok=True)
if mode == "kepala":
    k = ob["kepala"].matrix_world
    b = [k @ Vector(c) for c in ob["kepala"].bound_box]
    c = sum(b, Vector()) / 8
    lu = max((max(p[i] for p in b) - min(p[i] for p in b)) for i in range(3)) * 1.35
    if "lampu" in ob:
        lu *= 1.1
    for i, az in enumerate((0, 40, -90, 150)):
        jepret("%s_k%d.png" % (nama, i), az, 5, c, lu, (640, 640))
else:
    L = (560, 760) if nama not in ("anakan", "induk") else (760, 640)
    for i, (p, az, el) in enumerate((({}, 0, 4), ({}, 90, 4), ({}, 35, 10), ({}, 180, 8), (JALAN, 30, 6), (TEKUK, -40, 6))):
        pose(p)
        jepret("%s_%d.png" % (nama, i), az, el, uk=L)
print("LEMBAR", nama)
