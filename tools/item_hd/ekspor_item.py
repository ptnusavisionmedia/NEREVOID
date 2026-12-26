"""Item interaksi: bangun versi ringan + tinggi, panggang tinggi ke ringan, ekspor satu GLB per item.
Nama mesh di GLB: <bagian>__<bahan>. bahan 'bake' = tekstur panggang item itu, selain itu kunci bahan Kit.
pakai: blender -b -P ekspor_item.py -- folder_glb folder_tekstur laporan.json [hanya=a,b] [bagi=i/n]"""
import bpy, sys, os, json, math, importlib, time
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import alat, hp
import i_a, i_b, i_c, i_d
import k3_a, k3_b, k3_c, k3_d
import renggang
from renggang import renggangkan

KHUSUS = {"led_g": "led_g", "led_r": "led_r", "led_a": "led_a", "lampu_putih": "lamp_w", "lampu_hangat": "lamp_warm",
          "lampu_sian": "lamp_cyan", "lampu_merah": "lamp_red", "layar_hijau": "screen_g", "layar_biru": "screen_b",
          "layar_amber": "screen_a", "layar_merah": "screen_r", "kaca": "glass", "kaca_kotor": "glass_dirty", "cairan": "liquid"}


def kosongkan():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hp._MAT.clear()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    sc.render.use_persistent_data = True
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


def sc_dev():
    return bpy.context.scene.cycles.device


def aktifkan(obs, aktif):
    bpy.context.view_layer.update()
    for o in bpy.context.scene.collection.all_objects:
        o.select_set(False)
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = aktif


def jadikan_mesh(col):
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    hasil, lama = [], list(col.objects)
    for o in lama:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
        if not me.polygons:
            continue
        me.transform(o.matrix_world)
        n = bpy.data.objects.new("g", me)
        n["bagian"] = o["bagian"]
        col.objects.link(n)
        hasil.append(n)
    for o in lama:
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


def bahan_dari(o):
    return KHUSUS.get(o.data.materials[0].name[3:], "bake")


def soket(t, s, warna=False):
    if s.is_linked:
        return s.links[0].from_socket
    n = t.nodes.new("ShaderNodeRGB" if warna else "ShaderNodeValue")
    n.outputs[0].default_value = s.default_value
    return n.outputs[0]


def panggang(rendah, tinggi, ukuran, nama, ulur, dtex):
    gbr = {k: bpy.data.images.new(nama + "_" + k, ukuran, ukuran, alpha=False) for k in "aon"}
    for k in "on":
        gbr[k].colorspace_settings.name = "Non-Color"
    # satu objek sumber: jauh lebih cepat daripada ratusan objek terpisah
    tinggi = [gabung(tinggi, "tinggi")]
    wadah = bpy.data.materials.new("wadah")
    wadah.use_nodes = True
    it = wadah.node_tree.nodes.new("ShaderNodeTexImage")
    wadah.node_tree.nodes.active = it
    rendah.data.materials.clear()
    rendah.data.materials.append(wadah)
    for p in rendah.data.polygons:
        p.material_index = 0
    simpan = []
    for mt in set(tinggi[0].data.materials):
        t = mt.node_tree
        b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
        out = next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL")
        em = t.nodes.new("ShaderNodeEmission")
        kb = t.nodes.new("ShaderNodeCombineColor")
        kb.inputs[0].default_value = 1.0
        t.links.new(soket(t, b.inputs["Roughness"]), kb.inputs[1])
        t.links.new(soket(t, b.inputs["Metallic"]), kb.inputs[2])
        simpan.append((t, b, out, em, kb.outputs[0], soket(t, b.inputs["Base Color"], True)))
    aktifkan(tinggi + [rendah], rendah)
    for k, tipe in (("a", "EMIT"), ("o", "EMIT"), ("n", "NORMAL")):
        for t, b, out, em, orm, alb in simpan:
            if tipe == "EMIT":
                t.links.new(alb if k == "a" else orm, em.inputs["Color"])
                t.links.new(em.outputs[0], out.inputs["Surface"])
            else:
                t.links.new(b.outputs[0], out.inputs["Surface"])
        it.image = gbr[k]
        bpy.ops.object.bake(type=tipe, margin=6, use_selected_to_active=True, cage_extrusion=ulur, max_ray_distance=ulur * 3.0)
        im = gbr[k]
        im.filepath_raw = os.path.join(dtex, "%s_%s.png" % (nama, k))
        im.file_format = "PNG"
        im.save()


def bobot_uv(me, arah):
    """perkecil pulau UV yang tidak menghadap arah penting: samping 0,55, belakang 0,2"""
    bm = bmesh.new()
    bm.from_mesh(me)
    uv = bm.loops.layers.uv.active
    sudah = set()
    for f in bm.faces:
        if f in sudah:
            continue
        tumpuk, isi = [f], [f]
        sudah.add(f)
        while tumpuk:
            for l in tumpuk.pop().loops:
                for k in l.link_loops:          # sambung bila UV kedua ujung rusuk sama
                    if k.face not in sudah and (k[uv].uv - l.link_loop_next[uv].uv).length < 1e-5 and (k.link_loop_next[uv].uv - l[uv].uv).length < 1e-5:
                        sudah.add(k.face)
                        tumpuk.append(k.face)
                        isi.append(k.face)
        n = sum((g.normal * g.calc_area() for g in isi), Vector())
        n = n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))
        d = max(n.dot(a) for a in arah)
        s = 1.0 if d > 0.35 else 0.55 if d > -0.35 else 0.2
        if s < 1.0:
            L = [l for g in isi for l in g.loops]
            c = sum((l[uv].uv for l in L), Vector((0, 0))) / len(L)
            for l in L:
                l[uv].uv = c + (l[uv].uv - c) * s
    bm.to_mesh(me)
    bm.free()


def pisah(o, bagian_list, nama_bahan):
    """pisahkan mesh gabungan per bagian memakai atribut muka, kembalikan ke porosnya"""
    hasil = []
    for i, bg in enumerate(bagian_list):
        bm = bmesh.new()
        bm.from_mesh(o.data)
        ly = bm.faces.layers.int["bg"]
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[ly] != i], context="FACES")
        if bm.faces:
            me = bpy.data.meshes.new("%s__%s" % (bg, nama_bahan))
            bm.to_mesh(me)
            me.transform(__import__("mathutils").Matrix.Translation(Vector((-alat.JARAK * i, 0, 0))))
            n = bpy.data.objects.new(me.name, me)
            bpy.context.scene.collection.objects.link(n)
            hasil.append(n)
        bm.free()
    bpy.data.objects.remove(o)
    return hasil


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    dglb, dtex, lap = argv[:3]
    opsi = dict(a.split("=") for a in argv[3:])
    for d in (dglb, dtex):
        os.makedirs(d, exist_ok=True)

    daftar = opsi["hanya"].split(",") if opsi.get("hanya") else sorted(alat.ITEM)
    if opsi.get("bagi"):
        i, n = map(int, opsi["bagi"].split("/"))
        daftar = daftar[i::n]
    laporan = {}
    for nama in daftar:
        fn, batas, ukuran, wilayah = alat.ITEM[nama]
        kosongkan()
        koleksi = {}
        waktu = time.time()
        for k in ("ringan", "tinggi"):
            koleksi[k] = bpy.data.collections.new(k)
            bpy.context.scene.collection.children.link(koleksi[k])
        m = alat.bangun(nama, koleksi["ringan"], True)
        alat.bangun(nama, koleksi["tinggi"], False)
        rendah, tinggi = jadikan_mesh(koleksi["ringan"]), jadikan_mesh(koleksi["tinggi"])
        for o in [o for o in tinggi if bahan_dari(o) != "bake"]:
            tinggi.remove(o)
            bpy.data.objects.remove(o)
        kel = {}
        for o in rendah:
            at = o.data.attributes.new("bg", "INT", "FACE")
            idx = m.daftar.index(o["bagian"])
            at.data.foreach_set("value", [idx] * len(o.data.polygons))
            kel.setdefault(bahan_dari(o), []).append(o)
        jadi = {}
        for k, lst in kel.items():
            jadi[k] = gabung(lst, k)
            segitigakan(jadi[k])
        asal = sum(map(tri, jadi.values()))
        badan = jadi.get("bake")
        if badan and asal > batas:
            for _ in range(3):
                sisa = sum(map(tri, jadi.values())) - tri(badan)
                md = badan.modifiers.new("d", "DECIMATE")
                md.ratio = min(1.0, max(0.1, (batas - sisa) / tri(badan)) * 0.98)
                aktifkan([badan], badan)
                bpy.ops.object.modifier_apply(modifier="d")
                segitigakan(badan)
                if sum(map(tri, jadi.values())) <= batas:
                    break
        renggang.TOL, renggang.JARAK = alat.RENGGANG.get(nama, (0.0027, 0.0034))
        renggang.LUAS_MIN = 0.00001 if nama in alat.RENGGANG else 0.00035
        sis = renggangkan([o.data for o in jadi.values()])
        if sis:
            print("SEBIDANG", nama, sis, flush=True)
        if badan:
            me = badan.data
            while me.uv_layers:
                me.uv_layers.remove(me.uv_layers[0])
            me.uv_layers.new(name="UVMap")
            me.shade_smooth()
            me.set_sharp_from_angle(angle=math.radians(40))
            aktifkan([badan], badan)
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.0, area_weight=0.0, scale_to_bounds=False)
            bpy.ops.uv.average_islands_scale()
            if nama in alat.BOBOT:
                bpy.ops.object.mode_set(mode="OBJECT")
                bobot_uv(me, [Vector(v) for v in alat.BOBOT[nama]])
                bpy.ops.object.mode_set(mode="EDIT")
                bpy.ops.mesh.select_all(action="SELECT")
                bpy.ops.uv.select_all(action="SELECT")
            bpy.ops.uv.pack_islands(margin=0.004, rotate=True)
            bpy.ops.object.mode_set(mode="OBJECT")
            panggang(badan, tinggi, ukuran, nama, alat.ULUR.get(nama, 0.006), dtex)
        total = sum(map(tri, jadi.values()))
        akhir = []
        for k, o in jadi.items():
            o.data.materials.clear()
            if not o.data.uv_layers:
                o.data.uv_layers.new(name="UVMap")
            akhir += pisah(o, m.daftar, k)
        for o in akhir:
            o.data.shade_smooth()
            o.data.set_sharp_from_angle(angle=math.radians(40))
        aktifkan(akhir, akhir[0])
        bpy.ops.export_scene.gltf(filepath=os.path.join(dglb, nama + ".glb"), export_format="GLB", use_selection=True, export_apply=True,
                                  export_materials="NONE", export_tangents=True, export_yup=True)
        uk = {}
        for bg in m.daftar:
            pts = [Vector(v.co) for o in akhir if o.name.split("__")[0] == bg for v in o.data.vertices]
            if not pts:
                continue
            lo, hi = ([f(p[k] for p in pts) for k in range(3)] for f in (min, max))
            uk[bg] = {"min": [round(lo[0], 3), round(lo[2], 3), round(-hi[1], 3)], "maks": [round(hi[0], 3), round(hi[2], 3), round(-lo[1], 3)]}
        laporan[nama] = {"tri": total, "tri_asal": asal, "batas": batas, "tekstur": ukuran if badan else 0, "wilayah": wilayah,
                         "bagian": uk, "mesh": sorted(o.name for o in akhir)}
        json.dump(laporan, open(lap, "w"), indent=1)
        print("EKSPOR %s %d/%d (asal %d) %s %.0fs %s" % (nama, total, batas, asal, list(uk), time.time() - waktu, sc_dev()), flush=True)
    print("SELESAI", len(laporan))
