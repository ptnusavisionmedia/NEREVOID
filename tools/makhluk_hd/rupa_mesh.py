"""Tahap A rupa makhluk: semua bagian disatukan jadi satu kulit di pose ikat, disederhanakan, lalu tekstur dipanggang.
pakai: blender -b --factory-startup -P rupa_mesh.py -- folder_kerja hanya=awak_a,.. [draf=1]
keluaran: <kerja>/kulit/<nama>.npz  <kerja>/tex/<nama>_{a,n,o,e}.png (2048, dikecilkan saat dipasang)"""
import bpy, sys, os, time
import numpy as np
import openvdb

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import medan, bahan
import ekspor_makhluk as em
from tubuh import MAKHLUK
from rupa_data import RUPA, ikatan

f32 = np.float32


def terap(X, v):
    return v @ X[:3, :3].T + X[:3, 3]


def satukan(jala, h):
    """jala = [(v, quads)] -> (mesh gabungan, label bagian per titik)"""
    lo = np.floor(np.min([v.min(0) for v, _ in jala], 0) / h).astype(int) - 5
    hi = np.ceil(np.max([v.max(0) for v, _ in jala], 0) / h).astype(int) + 5
    dim = hi - lo
    D = np.full(dim, 3 * h, f32)
    L = np.full(dim, -1, np.int16)
    tr = openvdb.createLinearTransform(voxelSize=h)
    for i, (v, q) in enumerate(jala):
        g = openvdb.FloatGrid.createLevelSetFromPolygons(v.astype(f32), quads=q.astype(np.uint32), transform=tr, halfWidth=3.0)
        a = np.maximum(np.floor(v.min(0) / h).astype(int) - 4, lo)
        b = np.minimum(np.ceil(v.max(0) / h).astype(int) + 4, hi)
        A = np.empty(b - a, f32)
        g.copyToArray(A, ijk=tuple(int(x) for x in a))
        s = tuple(slice(x, y) for x, y in zip(a - lo, b - lo))
        k = A < D[s]
        L[s][k] = i
        D[s] = medan.smin(D[s], A, h * 1.5)
    g = openvdb.FloatGrid(3 * h)
    g.copyFromArray(D)
    v, q = g.convertToQuads(isovalue=0.0)
    ix = np.clip(np.round(v).astype(int), 0, dim - 1)
    lab = L[ix[:, 0], ix[:, 1], ix[:, 2]]
    return (v + lo) * h, q, lab


def atribut(me, nama, tipe, dom, nilai):
    a = me.attributes.new(nama, tipe, dom)
    a.data.foreach_set("value", nilai)


def baca(me):
    v = np.empty(len(me.vertices) * 3, f32)
    me.vertices.foreach_get("co", v)
    return v.reshape(-1, 3)


def ke_game(v):
    return np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1)


def tetangga_label(ob, padat_v, padat_l):
    from mathutils.kdtree import KDTree
    kd = KDTree(len(padat_v))
    for i, p in enumerate(padat_v):
        kd.insert(p, i)
    kd.balance()
    return kd


def sederhana_padat(ob, target, jaga):
    """decimate dengan kelompok titik: jaga 0..1 = makin dijaga"""
    n = em.tri(ob.data)
    vg = ob.vertex_groups.new(name="jaga")
    for w in np.unique(np.round(jaga, 2)):
        vg.add([int(i) for i in np.nonzero(np.abs(jaga - w) < 0.005)[0]], float(1 - w), "REPLACE")
    md = ob.modifiers.new("d", "DECIMATE")
    md.vertex_group = "jaga"
    md.vertex_group_factor = 1.0
    md.ratio = target / n
    # cari rasio yang pas (kelompok titik menggeser jumlah akhir)
    lo_, hi_ = 0.0, 1.0
    r = target / n
    for _ in range(9):
        md.ratio = r
        dg = bpy.context.evaluated_depsgraph_get()
        t = em.tri(ob.evaluated_get(dg).data)
        if abs(t - target) < target * 0.012:
            break
        if t > target:
            hi_ = r
        else:
            lo_ = r
        r = (lo_ + hi_) / 2 if _ > 2 else np.clip(r * target / max(t, 1), lo_ + 1e-5, hi_)
    em.aktifkan([ob])
    bpy.ops.object.modifier_apply(modifier="d")
    ob.vertex_groups.clear()
    em.sederhanakan(ob, 10 ** 9)


def buat(nama, kerja, draf):
    t0 = time.time()
    sp, rp = MAKHLUK[nama], RUPA[nama]
    em.kosongkan()
    bagian = sp["fn"]()
    nb = [b.nama for b in bagian]
    X = ikatan(rp, {b.nama: (b.induk, b.sendi) for b in bagian})
    ringan, tinggi, y0, y1 = [], [], 1e9, -1e9
    for b in bagian:
        h = (b.h or sp["h"]) * (1.7 if draf else 1.0)
        p = medan.pahat(b.fn, h * 1.35, False, sp["pita"])
        D = p.lapisan[0].D
        for l in p.lapisan[1:]:
            D = np.minimum(D, l.D)
        v, q = medan.jadi_mesh(D, p)
        y0, y1 = min(y0, v[:, 1].min()), max(y1, v[:, 1].max())
        ringan.append((terap(X[b.nama], v), q))
        p = medan.pahat(b.fn, h, True, sp["pita"])
        nt = 0
        for l in p.lapisan:
            v, q = medan.jadi_mesh(l.D, p)
            if not len(v):
                continue
            m = np.asarray(l.m(tuple(v.T.astype(f32))), f32) if l.m else None
            if m is not None:
                m = np.broadcast_to(np.clip(m, 0, 1), (len(v),))
            tinggi.append(em.buat_mesh("t", em.ke_blender(terap(X[b.nama], v)), q, bahan.ambil(l.bahan), m))
            nt += len(q) * 2
        print("  %-10s tinggi %8d  %.0fs" % (b.nama, nt, time.time() - t0), flush=True)
    # satu kulit per grup (cangkang dan inti Induk tetap lepas)
    grup = {}
    for i, n in enumerate(nb):
        grup.setdefault(rp.get("grup", {}).get(n, "tubuh"), []).append(i)
    obs, PV, PQ, PL = [], [], [], []
    hs = rp.get("h_satu", sp["h"]) * (1.7 if draf else 1.0)
    tot_b = sum(b.bobot for b in bagian)
    for gn, isi in grup.items():
        v, q, lab = satukan([ringan[i] for i in isi], hs)
        lab = np.array(isi)[np.maximum(lab, 0)]
        ob = em.buat_mesh("r_" + gn, em.ke_blender(v), q)
        atribut(ob.data, "lb", "INT", "POINT", lab.astype(np.int32))
        em.bersihkan(ob, 0.004)
        me = ob.data
        lab = np.empty(len(me.vertices), np.int32)
        me.attributes["lb"].data.foreach_get("value", lab)
        pv = ke_game(baca(me))
        pq = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", pq)
        off = sum(len(x) for x in PV)
        PV.append(pv)
        PL.append(lab)
        PQ.append(pq.reshape(-1, 4) + off)
        tgt = rp["batas"] * 0.985 * sum(bagian[i].bobot for i in isi) / tot_b
        jg = np.array([rp.get("jaga", {}).get(em.dasar(n), em.dasar(n) in ("kepala", "hasta", "tangan") and 0.55 or 0.25) for n in nb])[lab]
        asal = em.tri(me)
        sederhana_padat(ob, tgt, jg)
        print("  kulit %-8s %7d -> %6d tri" % (gn, asal, em.tri(ob.data)), flush=True)
        obs.append(ob)
    PV, PL, PQ = np.concatenate(PV), np.concatenate(PL), np.concatenate(PQ)
    rendah = em.gabung(obs, "rendah")
    me = rendah.data
    me.shade_smooth()
    # label muka dari titik padat terdekat
    kd = tetangga_label(rendah, PV, PL)
    c = ke_game(np.array([p.center[:] for p in me.polygons], f32))
    fl = np.array([PL[kd.find(x)[1]] for x in c], np.int32)
    if "lb" in me.attributes:
        me.attributes.remove(me.attributes["lb"])
    atribut(me, "bg", "INT", "FACE", fl)
    em.PADAT.update(rp.get("padat", {}))
    em.uv(rendah, bagian)
    atas = em.gabung(tinggi, "tinggi")
    sk = rendah.copy()
    sk.data = rendah.data.copy()
    sk.name = "sangkar"
    bpy.context.scene.collection.objects.link(sk)
    c = baca(sk.data)
    nr = np.empty(len(c) * 3, f32)
    sk.data.vertices.foreach_get("normal", nr)
    vl = np.zeros(len(c), np.int32)
    for p in me.polygons:
        for i in p.vertices:
            vl[i] = fl[p.index]
    ul = np.array([em.ULUR.get(em.dasar(n), 1.0) * sp["ulur"] for n in nb])[vl]
    sk.data.vertices.foreach_set("co", (c + nr.reshape(-1, 3) * ul[:, None]).ravel())
    sk.data.update()
    em.panggang(rendah, atas, sk, 1024 if draf else 2048, nama, os.path.join(kerja, "tex"), sp["ulur"] * 4)
    print("  panggang %.0fs" % (time.time() - t0), flush=True)
    me = rendah.data
    uv = np.empty(len(me.loops) * 2, f32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    tr = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", tr)
    fl = np.empty(len(me.polygons), np.int32)
    me.attributes["bg"].data.foreach_get("value", fl)
    np.savez_compressed(os.path.join(kerja, "kulit", nama + ".npz"), v=ke_game(baca(me)), f=tr.reshape(-1, 3), uv=uv.reshape(-1, 2), fl=fl,
                        pv=PV, pq=PQ, pl=PL, nb=np.array(nb), skala=sp["tinggi"] / (y1 - y0), y0=y0,
                        sendi=np.array([b.sendi for b in bagian]), X=np.array([X[n] for n in nb]))
    print("KULIT %s tri %d skala %.3f %.0fs" % (nama, len(fl), sp["tinggi"] / (y1 - y0), time.time() - t0), flush=True)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    opsi = dict(a.split("=") for a in argv[1:])
    for d in ("kulit", "tex"):
        os.makedirs(os.path.join(argv[0], d), exist_ok=True)
    for nm in opsi["hanya"].split(","):
        buat(nm, argv[0], opsi.get("draf") == "1")
    print("SELESAI")
