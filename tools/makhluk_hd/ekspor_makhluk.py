"""Makhluk V3: pahat versi tinggi (SDF), sederhanakan ke versi ringan, panggang tekstur, ekspor GLB bertingkat.
pakai: blender -b --factory-startup -P ekspor_makhluk.py -- folder_keluaran [hanya=a,b] [draf=1]
keluaran: glb/<nama>.glb  tex/<nama>_{a,n,o,e}.png  blend/<nama>.blend  laporan_<nama>.json"""
import bpy, bmesh, sys, os, json, math, time
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import medan, bahan
from tubuh import MAKHLUK
import importlib
for f in sorted(os.listdir(HERE)):
    if f.startswith("m_") and f.endswith(".py"):
        importlib.import_module(f[:-3])

PADAT = {"kepala": 1.7, "hasta": 1.15, "inti": 1.3, "lampu": 1.5}     # kerapatan tekstur
ULUR = {"hasta": 0.4, "kepala": 0.75}                                 # sinar pendek di sela jari


def ke_blender(v):
    return np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)


def dasar(nama):
    return nama[:-1] if nama[-1] in "LR" else nama.rstrip("0123456789")


def kosongkan():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bahan.hp._MAT.clear()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    sc.cycles.device = "CPU"


def buat_mesh(nama, v, q, mat=None, m=None):
    me = bpy.data.meshes.new(nama)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.astype(np.float32).ravel())
    n = q.shape[1]
    me.loops.add(len(q) * n)
    me.loops.foreach_set("vertex_index", q.astype(np.int32).ravel())
    me.polygons.add(len(q))
    me.polygons.foreach_set("loop_start", np.arange(0, len(q) * n, n, dtype=np.int32))
    me.update(calc_edges=True)
    me.validate()
    if mat:
        me.materials.append(mat)
        a = me.attributes.new("m", "FLOAT", "POINT")
        a.data.foreach_set("value", (m if m is not None else np.zeros(len(v))).astype(np.float32))
    me.shade_smooth()
    ob = bpy.data.objects.new(nama, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def aktifkan(obs, aktif=None):
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = aktif or obs[0]


def tri(me):
    return sum(len(p.vertices) - 2 for p in me.polygons)


def bersihkan(ob, kecil):
    """buang rongga di dalam dan serpihan lepas"""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    sudah, pulau = set(), []
    for v in bm.verts:
        if v.index in sudah:
            continue
        tum, isi = [v], []
        sudah.add(v.index)
        while tum:
            a = tum.pop()
            isi.append(a)
            for e in a.link_edges:
                o = e.other_vert(a)
                if o.index not in sudah:
                    sudah.add(o.index)
                    tum.append(o)
        pulau.append(isi)
    terbesar = max(map(len, pulau))
    buang = []
    for isi in pulau:
        vol = 0.0
        for f in {f for v in isi for f in v.link_faces}:
            c = [x.co for x in f.verts]
            for i in range(1, len(c) - 1):
                vol += c[0].dot(c[i].cross(c[i + 1]))
        if vol <= 0 or len(isi) < terbesar * kecil:
            buang += isi
    bmesh.ops.delete(bm, geom=buang, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    return len(pulau)


def sederhanakan(ob, target):
    for _ in range(3):
        n = tri(ob.data)
        if n <= target:
            break
        md = ob.modifiers.new("d", "DECIMATE")
        md.ratio = target / n * 0.995
        aktifkan([ob])
        bpy.ops.object.modifier_apply(modifier="d")
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(ob.data)
    bm.free()


def soket(t, s, warna=False):
    if s.is_linked:
        return s.links[0].from_socket
    n = t.nodes.new("ShaderNodeRGB" if warna else "ShaderNodeValue")
    n.outputs[0].default_value = s.default_value
    return n.outputs[0]


def panggang(rendah, tinggi, sangkar, ukuran, nama, dtex, jauh):
    gbr = {k: bpy.data.images.new(nama + "_" + k, ukuran if k != "e" else ukuran // 2, ukuran if k != "e" else ukuran // 2, alpha=False) for k in "anoe"}
    for k in "on":
        gbr[k].colorspace_settings.name = "Non-Color"
    wadah = bpy.data.materials.new("wadah")
    wadah.use_nodes = True
    it = wadah.node_tree.nodes.new("ShaderNodeTexImage")
    wadah.node_tree.nodes.active = it
    rendah.data.materials.clear()
    rendah.data.materials.append(wadah)
    simpan = []
    for mt in {s.material for s in tinggi.material_slots}:
        t = mt.node_tree
        b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
        out = next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL")
        em = t.nodes.new("ShaderNodeEmission")
        kb = t.nodes.new("ShaderNodeCombineColor")
        kb.inputs[0].default_value = 1.0
        t.links.new(soket(t, b.inputs["Roughness"]), kb.inputs[1])
        t.links.new(soket(t, b.inputs["Metallic"]), kb.inputs[2])
        sk = t.nodes.new("ShaderNodeVectorMath")
        sk.operation = "SCALE"
        t.links.new(soket(t, b.inputs["Emission Color"], True), sk.inputs[0])
        t.links.new(soket(t, b.inputs["Emission Strength"]), sk.inputs["Scale"])
        simpan.append((t, b, out, em, {"a": soket(t, b.inputs["Base Color"], True), "o": kb.outputs[0], "e": sk.outputs[0]}))
    aktifkan([tinggi, rendah], rendah)
    sc = bpy.context.scene
    for k, tipe, contoh in (("a", "EMIT", 6), ("o", "EMIT", 3), ("e", "EMIT", 3), ("n", "NORMAL", 5)):
        sc.cycles.samples = contoh
        for t, b, out, em, s in simpan:
            if tipe == "EMIT":
                t.links.new(s[k], em.inputs["Color"])
                t.links.new(em.outputs[0], out.inputs["Surface"])
            else:
                t.links.new(b.outputs[0], out.inputs["Surface"])
        it.image = gbr[k]
        bpy.ops.object.bake(type=tipe, margin=10, use_selected_to_active=True, use_cage=True, cage_object=sangkar.name,
                            cage_extrusion=0.0, max_ray_distance=jauh)
        im = gbr[k]
        im.filepath_raw = os.path.join(dtex, "%s_%s.png" % (nama, k))
        im.file_format = "PNG"
        im.save()
    tambal(gbr)
    for k, im in gbr.items():
        im.save()
    return gbr


def tambal(gbr):
    """texel yang sinarnya meleset (kanal merah ORM = 0) diisi dari tetangga terdekat;
    begitu pula normal yang menghadap ke dalam karena sinar mengenai sisi balik (bercak hitam)"""
    data = {}
    for k, im in gbr.items():
        a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
        im.pixels.foreach_get(a)
        data[k] = a.reshape(im.size[1], im.size[0], 4)
    ada = data["o"][:, :, 0] > 0.5
    isi_tetangga([data["a"], data["o"]], ada.copy())
    isi_tetangga([data["n"]], ada & (data["n"][:, :, 2] > 0.55))
    v = data["n"][:, :, :3] * 2 - 1
    v[:, :, 2] = np.maximum(v[:, :, 2], 0.1)
    data["n"][:, :, :3] = v / np.maximum(np.linalg.norm(v, axis=2, keepdims=True), 1e-6) * 0.5 + 0.5
    for k in "aon":
        gbr[k].pixels.foreach_set(data[k].ravel())
        gbr[k].update()


def isi_tetangga(peta, ada):
    for _ in range(48):
        if ada.all():
            break
        jml = np.zeros(ada.shape, np.float32)
        tot = [np.zeros(d.shape, np.float32) for d in peta]
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            g = np.roll(ada, (dy, dx), (0, 1))
            jml += g
            for t, d in zip(tot, peta):
                t += np.roll(d, (dy, dx), (0, 1)) * g[:, :, None]
        baru = ~ada & (jml > 0)
        for t, d in zip(tot, peta):
            d[baru] = t[baru] / jml[baru][:, None]
        ada |= baru


def uv(ob, bagian):
    me = ob.data
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="UVMap")
    aktifkan([ob])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.0, area_weight=0.3, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    bg = np.empty(len(me.polygons), np.int32)
    me.attributes["bg"].data.foreach_get("value", bg)
    skala = np.array([PADAT.get(dasar(b.nama), 1.0) for b in bagian])
    L = me.uv_layers[0]
    c = np.empty(len(me.loops) * 2, np.float32)
    L.data.foreach_get("uv", c)
    pol = np.repeat(np.arange(len(me.polygons)), [p.loop_total for p in me.polygons])
    c = c.reshape(-1, 2) * skala[bg[pol]][:, None]
    L.data.foreach_set("uv", c.astype(np.float32).ravel())
    aktifkan([ob])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=0.0025, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def gabung(obs, nama):
    aktifkan(obs)
    if len(obs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = nama
    return o


def buat(nama, keluar, draf):
    t0 = time.time()
    sp = MAKHLUK[nama]
    kosongkan()
    bagian = sp["fn"]()
    J, jr, pt = sp["jarak"], sp["ulur"], sp["pita"]
    ringan, tinggi, lingkup = [], [], {}
    tot = sum(b.bobot for b in bagian)
    for i, b in enumerate(bagian):
        h = (b.h or sp["h"]) * (1.7 if draf else 1.0)
        geser = np.array([J * i, 0, 0]) - b.sendi
        # ringan
        p = medan.pahat(b.fn, h * 1.55, False, pt)
        D = p.lapisan[0].D
        for l in p.lapisan[1:]:
            D = np.minimum(D, l.D)
        v, q = medan.jadi_mesh(D, p)
        ob = buat_mesh("r%d" % i, ke_blender(v + geser), q)
        pul = bersihkan(ob, 0.012)
        asal = tri(ob.data)
        sederhanakan(ob, int(sp["batas"] * 0.985 * b.bobot / tot))
        at = ob.data.attributes.new("bg", "INT", "FACE")
        at.data.foreach_set("value", [i] * len(ob.data.polygons))
        c = np.empty(len(ob.data.vertices) * 3, np.float32)
        ob.data.vertices.foreach_get("co", c)
        c = c.reshape(-1, 3)
        lingkup[b.nama] = (c[:, 2].min() + b.sendi[1], c[:, 2].max() + b.sendi[1])
        ringan.append(ob)
        # tinggi
        p = medan.pahat(b.fn, h, True, pt)
        nt = 0
        for l in p.lapisan:
            v, q = medan.jadi_mesh(l.D, p)
            if not len(v):
                continue
            m = np.asarray(l.m(tuple(v.T.astype(np.float32))), np.float32) if l.m else None
            if m is not None:
                m = np.broadcast_to(np.clip(m, 0, 1), (len(v),))
            tinggi.append(buat_mesh("t", ke_blender(v + geser), q, bahan.ambil(l.bahan), m))
            nt += len(q) * 2
        print("  %-9s ringan %6d -> %5d  tinggi %8d  pulau %d  %.0fs" % (b.nama, asal, tri(ob.data), nt, pul, time.time() - t0), flush=True)
    rendah = gabung(ringan, "rendah")
    rendah.data.shade_smooth()
    uv(rendah, bagian)
    atas = gabung(tinggi, "tinggi")
    # sangkar sinar: dikembangkan menurut bagian
    sk = rendah.copy()
    sk.data = rendah.data.copy()
    sk.name = "sangkar"
    bpy.context.scene.collection.objects.link(sk)
    n = len(sk.data.vertices)
    c, nr = np.empty(n * 3, np.float32), np.empty(n * 3, np.float32)
    sk.data.vertices.foreach_get("co", c)
    sk.data.vertices.foreach_get("normal", nr)
    c, nr = c.reshape(-1, 3), nr.reshape(-1, 3)
    ix = np.clip(np.round(c[:, 0] / J).astype(int), 0, len(bagian) - 1)
    ul = np.array([ULUR.get(dasar(b.nama), 1.0) * jr for b in bagian])[ix]
    sk.data.vertices.foreach_set("co", (c + nr * ul[:, None]).ravel())
    sk.data.update()
    dtex = os.path.join(keluar, "tex")
    gbr = panggang(rendah, atas, sk, sp["tekstur"] // (2 if draf else 1), nama, dtex, jr * 4)
    bpy.data.objects.remove(sk)
    bpy.data.objects.remove(atas)
    # skala tepat ke tinggi kontrak
    y0, y1 = min(a for a, _ in lingkup.values()), max(b for _, b in lingkup.values())
    s = sp["tinggi"] / (y1 - y0)
    # pisah lagi per bagian, susun hierarki
    bhn = {}
    for b in bagian:
        if b.bahan not in bhn:
            m = bpy.data.materials.new(nama + "_" + b.bahan)
            m.use_nodes = True
            pasang_tekstur(m, gbr)
            bhn[b.bahan] = m
    jadi, lap = {}, {}
    for i, b in enumerate(bagian):
        bm = bmesh.new()
        bm.from_mesh(rendah.data)
        ly = bm.faces.layers.int["bg"]
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[ly] != i], context="FACES")
        me = bpy.data.meshes.new(b.nama)
        for v in bm.verts:
            v.co = Vector((v.co.x - J * i, v.co.y, v.co.z)) * s
        bm.to_mesh(me)
        bm.free()
        me.attributes.remove(me.attributes["bg"])
        me.materials.clear()
        me.materials.append(bhn[b.bahan])
        me.shade_smooth()
        o = bpy.data.objects.new(b.nama, me)
        bpy.context.scene.collection.objects.link(o)
        sd = b.sendi - np.array([0, y0, 0])
        if b.induk:
            pr = next(x for x in bagian if x.nama == b.induk)
            o.parent = jadi[b.induk]
            sd = b.sendi - pr.sendi
        o.location = Vector((sd[0], -sd[2], sd[1])) * s
        jadi[b.nama] = o
        lap[b.nama] = {"induk": b.induk, "tri": tri(me), "sendi": [round(float(x) * s, 3) for x in (b.sendi - np.array([0, y0, 0]))], "bahan": nama + "_" + b.bahan}
    bpy.data.objects.remove(rendah)
    ekspor_glb(list(jadi.values()), os.path.join(keluar, "glb", nama + ".glb"))
    # koleksi untuk .blend gabungan
    kol = bpy.data.collections.new(nama)
    bpy.context.scene.collection.children.link(kol)
    for o in jadi.values():
        bpy.context.scene.collection.objects.unlink(o)
        kol.objects.link(o)
    for im in gbr.values():
        im.pack()
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(keluar, "blend", nama + ".blend"), compress=True)
    total = sum(x["tri"] for x in lap.values())
    json.dump({"tinggi": sp["tinggi"], "batas": sp["batas"], "tri": total, "tekstur": sp["tekstur"], "skala": s, "bagian": lap},
              open(os.path.join(keluar, "laporan_%s.json" % nama), "w"), indent=1)
    print("MAKHLUK %s tri %d/%d skala %.3f %.0fs" % (nama, total, sp["batas"], s, time.time() - t0), flush=True)


def ekspor_glb(obs, berkas):
    """GLB membawa nama bahan saja; tekstur dipasang di Godot lewat .tres"""
    asli = {o: o.data.materials[0] for o in obs}
    polos = {}
    for m in set(asli.values()):
        nm = m.name
        m.name = nm + "_tx"
        polos[m] = bpy.data.materials.new(nm)
        polos[m].name = nm
    for o, m in asli.items():
        o.data.materials[0] = polos[m]
    aktifkan(obs)
    bpy.ops.export_scene.gltf(filepath=berkas, export_format="GLB", use_selection=True, export_materials="EXPORT",
                              export_tangents=True, export_yup=True, export_animations=False)
    for o, m in asli.items():
        o.data.materials[0] = m
    for m, p in polos.items():
        nm = p.name
        bpy.data.materials.remove(p)
        m.name = nm


def pasang_tekstur(m, gbr):
    t = m.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")

    def tx(k):
        n = t.nodes.new("ShaderNodeTexImage")
        n.image = gbr[k]
        return n.outputs[0]
    t.links.new(tx("a"), b.inputs["Base Color"])
    sp = t.nodes.new("ShaderNodeSeparateColor")
    t.links.new(tx("o"), sp.inputs[0])
    t.links.new(sp.outputs[1], b.inputs["Roughness"])
    t.links.new(sp.outputs[2], b.inputs["Metallic"])
    nm = t.nodes.new("ShaderNodeNormalMap")
    t.links.new(tx("n"), nm.inputs["Color"])
    t.links.new(nm.outputs[0], b.inputs["Normal"])
    t.links.new(tx("e"), b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 1.6 if m.name.endswith("_menyala") else 1.2


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    keluar = argv[0]
    opsi = dict(a.split("=") for a in argv[1:])
    for d in ("glb", "tex", "blend"):
        os.makedirs(os.path.join(keluar, d), exist_ok=True)
    for nm in (opsi["hanya"].split(",") if opsi.get("hanya") else sorted(MAKHLUK)):
        buat(nm, keluar, opsi.get("draf") == "1")
    print("SELESAI")
