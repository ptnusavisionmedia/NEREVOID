"""geser pulau mesh yang permukaannya sebidang searah (< 2,6 mm) dengan pulau lain, supaya tidak z-fighting di game"""
import bmesh
from mathutils import Vector

TOL, JARAK, LUAS_MIN = 0.0027, 0.0034, 0.00035


def _luas(poly):
    return abs(sum(poly[i][0] * poly[i - 1][1] - poly[i - 1][0] * poly[i][1] for i in range(len(poly)))) / 2


def _tumpang(a, b):
    """luas irisan dua segitiga 2D (Sutherland-Hodgman)"""
    s = sum(b[i - 1][0] * b[i][1] - b[i][0] * b[i - 1][1] for i in range(3))
    if s < 0:
        b = b[::-1]
    poly = list(a)
    for i in range(3):
        p, q = b[i - 1], b[i]
        ex, ey = q[0] - p[0], q[1] - p[1]
        sisi = lambda v: ex * (v[1] - p[1]) - ey * (v[0] - p[0])
        hasil = []
        for k in range(len(poly)):
            u, v = poly[k - 1], poly[k]
            su, sv = sisi(u), sisi(v)
            if (su >= 0) != (sv >= 0):
                t = su / (su - sv)
                hasil.append((u[0] + (v[0] - u[0]) * t, u[1] + (v[1] - u[1]) * t))
            if sv >= 0:
                hasil.append(v)
        poly = hasil
        if len(poly) < 3:
            return 0.0
    return _luas(poly)


def renggangkan(meshes, putaran=16):
    bm = bmesh.new()
    for me in meshes:
        bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    pulau = [-1] * len(bm.faces)
    isi = []
    for f in bm.faces:
        if pulau[f.index] >= 0:
            continue
        k = len(isi)
        tumpuk, vs, luas = [f], set(), 0.0
        pulau[f.index] = k
        while tumpuk:
            g = tumpuk.pop()
            vs.update(g.verts)
            luas += g.calc_area()
            for v in g.verts:
                for h in v.link_faces:
                    if pulau[h.index] < 0:
                        pulau[h.index] = k
                        tumpuk.append(h)
        isi.append((list(vs), luas))
    sisa = 0
    for ke in range(putaran + 6):
        muka = ke >= putaran          # putaran akhir: cukup geser titik muka yang masih bandel
        bm.normal_update()
        bak = {}
        for f in bm.faces:
            n = f.normal
            if n.length < 0.5 or f.calc_area() < LUAS_MIN:
                continue
            kunci = (round(n.x * 25), round(n.y * 25), round(n.z * 25))
            d = n.dot(f.verts[0].co)
            bak.setdefault(kunci, []).append((d, f))
        geser = {}
        sisa = 0
        for lst in bak.values():
            lst.sort(key=lambda t: t[0])
            for i, (d, f) in enumerate(lst):
                n = f.normal
                u = n.orthogonal().normalized()
                w = n.cross(u)
                a = None
                for j in range(i + 1, len(lst)):
                    e, g = lst[j]
                    if e - d > TOL + 0.02:
                        break
                    if pulau[g.index] == pulau[f.index] or n.dot(g.normal) < 0.999:
                        continue
                    gap = n.dot(g.verts[0].co - f.verts[0].co)
                    if abs(gap) > TOL:
                        continue
                    if a is None:
                        a = [(v.co.dot(u), v.co.dot(w)) for v in f.verts]
                    if _tumpang(a, [(v.co.dot(u), v.co.dot(w)) for v in g.verts]) < LUAS_MIN:
                        continue
                    sisa += 1
                    p, q = pulau[f.index], pulau[g.index]
                    # pulau yang lebih kecil yang digeser, menjauh dari bidang lawannya
                    if isi[p][1] < isi[q][1]:
                        kecil, arah = p, -gap
                    else:
                        kecil, arah = q, gap
                    tanda = -1.0 if arah < -1e-5 else 1.0
                    jauh = JARAK - abs(gap)
                    if muka:
                        for v in (f if kecil == p else g).verts:
                            v.co += n * (tanda * jauh)
                        continue
                    vek = n * (tanda * jauh)
                    lama = geser.setdefault(kecil, [])
                    if all(vek.normalized().dot(x.normalized()) < 0.99 for x in lama):
                        lama.append(vek)
        if not sisa:
            break
        for k, vekt in geser.items():
            total = sum(vekt, Vector())
            if len(vekt) >= 3 or (len(vekt) == 2 and total.length < 0.0015):
                # bidang lawan dari banyak arah (silinder sepusat): kembungkan pulau, jangan digeser
                tebal = max(x.length for x in vekt)
                tanda = 1.0 if sum(x.normalized().dot(total.normalized()) for x in vekt) >= 0 else 1.0
                nv = [(v, v.normal.copy()) for v in isi[k][0]]
                for v, n in nv:
                    v.co += n * (tebal * tanda)
                continue
            for v in isi[k][0]:
                v.co += total
    bm.verts.ensure_lookup_table()
    i = 0
    for me in meshes:
        for v in me.vertices:
            v.co = bm.verts[i].co
            i += 1
        me.update()
    bm.free()
    return sisa
