"""Model Blender untuk benda peta yang dulunya kotak/tabung polos. Tiap (keluarga, ukuran) dimodelkan pas pada
ukuran aslinya: selubung (AABB) sama dengan bentuk lama, jadi tumpuan, tabrakan, dan sambungan tidak berubah.
Daftar ukuran dikumpulkan generator (tools/nadir_v2/kulit.gd). Koordinat di sini = koordinat lokal Godot (Y atas).
pakai: blender -b --factory-startup -P kulit.py -- minta.json keluaran.glb kulit.json [sumber.blend]
Nama objek k<nomor>__<bahan>; bahan "u" = bahan simpul aslinya, selain itu kunci bahan Kit."""
import bpy, bmesh, sys, json, math, random
from mathutils import Vector

T = math.tau


class Benda:
    def __init__(self):
        self.d = {}

    def _isi(self, m):
        return self.d.setdefault(m, ([], []))

    def muka(self, m, pts):
        v, f = self._isi(m)
        n = len(v)
        v.extend(pts)
        f.append(list(range(n, n + len(pts))))

    def mesh(self, m, pts, faces):
        vol = 0.0                       # arah muka selalu keluar (dipakai rapikan): volume bertanda bagian ini harus positif
        for fc in faces:
            p = pts[fc[0]]
            for i in range(1, len(fc) - 1):
                q, r = pts[fc[i]], pts[fc[i + 1]]
                vol += (p[0] * (q[1] * r[2] - q[2] * r[1]) - p[1] * (q[0] * r[2] - q[2] * r[0]) + p[2] * (q[0] * r[1] - q[1] * r[0]))
        if vol < 0:
            faces = [list(fc)[::-1] for fc in faces]
        v, f = self._isi(m)
        n = len(v)
        v.extend(pts)
        f.extend([[n + i for i in fc] for fc in faces])

    # ---- kotak berbevel satu ruas
    def kotak(self, m, c, s, r=None):
        h = [max(x, 0.0006) / 2 for x in s]
        if min(h) < 0.016 or r == 0:        # tipis sekali: bevel tidak terlihat, cukup 12 segitiga
            pts = [(c[0] + sx * h[0], c[1] + sy * h[1], c[2] + sz * h[2]) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
            self.mesh(m, pts, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]])
            return
        r = min(min(h) * 0.45, 0.008) if r is None else min(r, min(h) * 0.9)
        pts, idx = [], {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    sg = (sx, sy, sz)
                    for a in range(3):                      # titik milik muka sumbu a
                        p = [c[i] + sg[i] * (h[i] - (0 if i == a else r)) for i in range(3)]
                        idx[(sg, a)] = len(pts)
                        pts.append(tuple(p))
        faces = []
        for a in range(3):
            u, w = (a + 1) % 3, (a + 2) % 3
            for s_ in (-1, 1):
                q = []
                for su, sw in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    sg = [0, 0, 0]
                    sg[a], sg[u], sg[w] = s_, su, sw
                    q.append(idx[(tuple(sg), a)])
                faces.append(q)
        for a in range(3):                                  # rusuk sejajar sumbu a
            u, w = (a + 1) % 3, (a + 2) % 3
            for su in (-1, 1):
                for sw in (-1, 1):
                    g = [0, 0, 0]
                    g[u], g[w] = su, sw
                    g0, g1 = list(g), list(g)
                    g0[a], g1[a] = -1, 1
                    faces.append([idx[(tuple(g0), u)], idx[(tuple(g1), u)], idx[(tuple(g1), w)], idx[(tuple(g0), w)]])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    faces.append([idx[((sx, sy, sz), a)] for a in range(3)])
        for k, fc in enumerate(faces):                      # kotak cembung: tiap muka diarahkan menjauhi pusatnya
            n = _bidang(pts, fc)
            if n is not None and sum(n[i] * (sum(pts[j][i] for j in fc) / len(fc) - c[i]) for i in range(3)) < 0:
                faces[k] = fc[::-1]
        self.mesh(m, pts, faces)

    # ---- bubut: profil [(jari, tinggi)] mengelilingi sumbu a
    def bubut(self, m, c, prof, a=1, seg=16, sudut0=0.0):
        u, w = (a + 1) % 3, (a + 2) % 3

        def titik(r, t, k):
            an = sudut0 + T * k / seg
            p = list(c)
            p[a] += t
            p[u] += r * math.cos(an)
            p[w] += r * math.sin(an)
            return tuple(p)
        pts, ring = [], []
        for r, t in prof:
            if r <= 1e-6:
                ring.append([len(pts)] * seg)
                pts.append(titik(0, t, 0))
            else:
                ring.append(list(range(len(pts), len(pts) + seg)))
                pts.extend(titik(r, t, k) for k in range(seg))
        faces = []
        for i in range(len(ring) - 1):
            A, B = ring[i], ring[i + 1]
            for k in range(seg):
                q = [A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k]]
                q = [x for n, x in enumerate(q) if x != q[n - 1]]
                if len(q) >= 3:
                    faces.append(q)
        self.mesh(m, pts, faces)

    def silinder(self, m, c, r, h, a=1, seg=16, bev=None):
        b = min(r, h / 2) * 0.18 if bev is None else bev
        if b < 0.004:
            self.bubut(m, c, [(0, -h / 2), (r, -h / 2), (r, h / 2), (0, h / 2)], a, seg)
        else:
            self.bubut(m, c, [(0, -h / 2), (r - b, -h / 2), (r, -h / 2 + b), (r, h / 2 - b), (r - b, h / 2), (0, h / 2)], a, seg)

    def baut(self, m, c, r, h, a=1):
        """ring + kepala segi enam; c = pusat, memenuhi tinggi h"""
        self.silinder(m, _geser(c, a, -h * 0.35), r, h * 0.3, a, 8, 0)
        self.silinder(m, _geser(c, a, h * 0.12), r * 0.74, h * 0.76, a, 6, 0)

    # ---- prisma: poligon pada bidang (u, w) diekstrusi sepanjang sumbu a
    def prisma(self, m, c, poli, tebal, a):
        u, w = (a + 1) % 3, (a + 2) % 3
        n = len(poli)
        pts = []
        for s in (-1, 1):
            for pu, pw in poli:
                p = list(c)
                p[a] += s * tebal / 2
                p[u] += pu
                p[w] += pw
                pts.append(tuple(p))
        faces = [list(range(n))[::-1], [n + i for i in range(n)]]
        faces += [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
        self.mesh(m, pts, faces)


def _geser(c, a, d):
    p = list(c)
    p[a] += d
    return tuple(p)


def V(a, va, u, vu, w, vw):
    p = [0.0, 0.0, 0.0]
    p[a], p[u], p[w] = va, vu, vw
    return tuple(p)


def sumbu(s):
    """(tipis, tengah, panjang)"""
    return tuple(sorted(range(3), key=lambda i: s[i]))


def bingkai(b, m, s, a, lebar, tebal=None, dalam=0.0):
    """empat batang keliling pada bidang tegak lurus sumbu a; tebal = sepanjang a"""
    u, w = (a + 1) % 3, (a + 2) % 3
    t = s[a] if tebal is None else tebal
    hu, hw = s[u] / 2 - dalam, s[w] / 2 - dalam
    for sg in (-1, 1):
        b.kotak(m, V(a, 0, u, sg * (hu - lebar / 2), w, 0), V(a, t, u, lebar, w, 2 * hw))
        b.kotak(m, V(a, 0, u, 0, w, sg * (hw - lebar / 2)), V(a, t, u, 2 * hu - 2 * lebar, w, lebar))


def baut_dua_muka(b, a, s, titik, r, h, m="metal"):
    u, w = (a + 1) % 3, (a + 2) % 3
    for pu, pw in titik:
        for sg in (-1, 1):
            c = V(a, sg * (s[a] / 2 - h / 2 - 0.0012), u, pu, w, pw)
            b.silinder(m, c, r * 1.2, h, a, 6, 0)


def rata(n_, a, b_):
    return [a + (b_ - a) * i / max(1, n_ - 1) for i in range(n_)] if n_ > 1 else [(a + b_) / 2]


# ================================================================ keluarga
def f_slab(b, s, k):
    """pelat/dinding baja berbingkai, bidang cekung, rusuk, dan baut"""
    a, i, j = sumbu(s)
    t = s[a]
    u, w = (a + 1) % 3, (a + 2) % 3
    su, sw = s[u], s[w]
    kecil = min(su, sw)
    if kecil < 0.12 or t < 0.009:
        return f_plat(b, s, k)
    d = min(0.02, t * 0.22)
    lb = min(0.11, max(0.03, kecil * 0.08))
    b.kotak("u", (0, 0, 0), V(a, t - 2 * d, u, su - lb, w, sw - lb), min(0.004, d * 0.5))
    bingkai(b, "u", s, a, lb, dalam=0.0)
    # rusuk melintang pada sumbu panjang, tegak lurus panjangnya
    pj = u if su >= sw else w
    lt = w if pj == u else u
    n = int(s[pj] / 0.85)
    for n_ in range(1, n):
        x = -s[pj] / 2 + s[pj] * n_ / n
        b.kotak("u", V(a, 0, pj, x, lt, 0), V(a, t - 0.003, pj, lb * 0.7, lt, s[lt] - 2 * lb + 0.01))
    if t > 0.03:
        titik = []
        r = min(0.016, lb * 0.22)
        nu, nw = max(2, int(su / 0.8) + 1), max(2, int(sw / 0.8) + 1)
        for x in rata(nu, -su / 2 + lb / 2, su / 2 - lb / 2):
            titik += [(x, -sw / 2 + lb / 2), (x, sw / 2 - lb / 2)]
        for y in rata(nw, -sw / 2 + lb / 2, sw / 2 - lb / 2)[1:-1]:
            titik += [(-su / 2 + lb / 2, y), (su / 2 - lb / 2, y)]
        baut_dua_muka(b, a, s, titik, r, min(0.012, d + 0.002))


def f_plat(b, s, k):
    a = sumbu(s)[0]
    t = s[a]
    u, w = (a + 1) % 3, (a + 2) % 3
    su, sw = s[u], s[w]
    kecil = min(su, sw)
    if t > 0.02 and kecil > 0.1:
        lb = min(0.035, kecil * 0.14)
        d = min(0.006, t * 0.18)
        b.kotak("u", (0, 0, 0), V(a, t - 2 * d, u, su - 0.002, w, sw - 0.002))
        bingkai(b, "u", s, a, lb)
    else:
        b.kotak("u", (0, 0, 0), s, min(0.006, t * 0.3))
    if kecil > 0.09 and max(su, sw) > 0.14:
        r = max(0.005, min(0.014, kecil * 0.055))
        ins = max(r * 2.2, min(0.045, kecil * 0.16))
        titik = [(x * (su / 2 - ins), y * (sw / 2 - ins)) for x in (-1, 1) for y in (-1, 1)]
        h = min(0.008, t * 0.45)
        for pu, pw in titik:
            for sg in (-1, 1):
                b.silinder("metal", V(a, sg * (t / 2 - h / 2), u, pu, w, pw), r, h + 0.0016, a, 6, 0)


def f_mesin(b, s, k):
    """lemari/rumah mesin: plin, tutup, tiang sudut, panel cekung, kisi udara, gagang"""
    sx, sy, sz = s
    kc = min(sx, sy, sz)
    if kc < 0.09:
        return f_slab(b, s, k)
    d = min(0.025, kc * 0.07)
    tp = min(0.06, sy * 0.09)
    p = min(0.05, kc * 0.14)
    b.kotak("u", (0, 0, 0), (sx - 2 * d, sy - tp, sz - 2 * d), min(0.01, d))
    b.kotak("metal_dark", (0, -sy / 2 + tp / 2 + 0.0012, 0), (sx - 0.003, tp - 0.0024, sz - 0.003))
    b.kotak("u", (0, sy / 2 - tp / 2, 0), (sx, tp, sz), min(0.012, tp * 0.3))
    for x in (-1, 1):
        for z in (-1, 1):
            b.kotak("u", (x * (sx / 2 - p / 2), 0, z * (sz / 2 - p / 2)), (p, sy - tp, p), p * 0.22)
    for a, o in ((2, 0), (0, 2)):
        lebar = s[o] - 2 * p
        if lebar < 0.08:
            continue
        for sg in (-1, 1):
            muka = s[a] / 2 - d
            tinggi = sy - 2 * tp
            np_ = 2 if lebar > 0.9 else 1
            for n in range(np_):
                lw = lebar / np_
                x = -lebar / 2 + lw * (n + 0.5)
                b.kotak("u", V(a, sg * (muka + d * 0.18), 1, 0, o, x), V(a, d * 0.5, 1, tinggi * 0.86, o, lw * 0.86), d * 0.15)
                if tinggi > 0.3 and lw > 0.18:
                    nk = min(7, max(3, int(tinggi * 0.3 / 0.035)))
                    for q in range(nk):
                        y = -tinggi * 0.36 + q * 0.032
                        b.kotak("black", V(a, sg * (muka + d * 0.52), 1, y, o, x), V(a, d * 0.5, 1, 0.012, o, lw * 0.5), 0.002)
                    hx = x + lw * 0.3
                    b.kotak("metal", V(a, sg * (s[a] / 2 - d * 0.3), 1, tinggi * 0.12, o, hx), V(a, d * 0.45, 1, min(0.16, tinggi * 0.18), o, 0.018), 0.004)
                    for yy in (-1, 1):
                        b.kotak("metal", V(a, sg * (muka + d * 0.5), 1, tinggi * (0.12 + yy * 0.07), o, hx), V(a, d, 1, 0.014, o, 0.018), 0.002)
                for qx in (-1, 1):
                    for qy in (-1, 1):
                        r = min(0.009, lw * 0.03)
                        b.silinder("metal", V(a, sg * (muka + d * 0.45), 1, qy * tinggi * 0.38, o, x + qx * lw * 0.37), r, d * 0.7, a, 6, 0)


def f_balok(b, s, k):
    """profil baja: I untuk penampang besar, pipa persegi berpelat ujung untuk yang kecil"""
    a, i, j = sumbu(s)          # a tipis, i tengah, j panjang
    L = s[j]
    if L < 2.2 * s[i] or s[a] < 0.012:
        return f_plat(b, s, k)
    if s[a] >= 0.07 and s[i] >= 0.07:
        h, w = (i, a)           # sayap tegak lurus sumbu tengah
        tf = min(0.022, s[h] * 0.18)
        tw = min(0.03, s[w] * 0.28)
        for sg in (-1, 1):
            b.kotak("u", V(h, sg * (s[h] / 2 - tf / 2), w, 0, j, 0), V(h, tf, w, s[w], j, L), min(0.004, tf * 0.3))
        b.kotak("u", (0, 0, 0), V(h, s[h] - 2 * tf + 0.004, w, tw, j, L), 0.003)
        for sg in (-1, 1):      # pelat ujung
            b.kotak("u", V(h, 0, w, 0, j, sg * (L / 2 - 0.008)), V(h, s[h] - 0.002, w, s[w] - 0.002, j, 0.016), 0.003)
        n = int(L / 0.7)
        for q in range(1, n):
            x = -L / 2 + L * q / n
            b.kotak("u", V(h, 0, w, 0, j, x), V(h, s[h] - 2 * tf + 0.002, w, s[w] * 0.86, j, 0.012), 0.002)
        r = min(0.012, s[w] * 0.11)
        for sg in (-1, 1):
            for x in (-L / 2 + 0.06, L / 2 - 0.06):
                for q in (-1, 1):
                    b.silinder("metal", V(h, sg * (s[h] / 2 - tf - 0.003), w, q * s[w] * 0.3, j, x), r, 0.012, h, 6, 0)
    else:
        b.kotak("u", (0, 0, 0), V(a, s[a] - 0.002, i, s[i] - 0.002, j, L - 0.002), min(0.006, s[a] * 0.2))
        ep = min(0.014, L * 0.05)
        for sg in (-1, 1):
            b.kotak("u", V(a, 0, i, 0, j, sg * (L / 2 - ep / 2)), V(a, s[a], i, s[i], j, ep), min(0.003, ep * 0.3))


def f_daun_slat(b, s, k):
    """bilah pintu gulung: rusuk mendatar membulat"""
    sx, sy, sz = s
    a = 0 if sx < sz else 2
    o = 2 - a
    u, w = (a + 1) % 3, (a + 2) % 3
    n = max(2, int(sy / 0.25))
    h = sy / n
    for q in range(n):
        y = -sy / 2 + h * (q + 0.5)
        poli = [(-s[a] * 0.30, -h / 2), (s[a] * 0.30, -h / 2), (s[a] / 2, -h * 0.22), (s[a] / 2, h * 0.28), (s[a] * 0.30, h * 0.48),
                (-s[a] * 0.30, h * 0.48), (-s[a] / 2, h * 0.28), (-s[a] / 2, -h * 0.22)]
        # prisma sepanjang sumbu o; titik (a, y) disusun menurut urutan sumbunya
        uu, ww = (o + 1) % 3, (o + 2) % 3
        pts = [(pa, pb + y) if uu == a else (pb + y, pa) for pa, pb in poli]
        if uu != a:
            pts = pts[::-1]
        b.prisma("u", (0, 0, 0), pts, s[o], o)


def f_kisi(b, s, k):
    """kisi baja: bingkai, bilah rapat, dan batang pengikat"""
    a = sumbu(s)[0]
    t = s[a]
    u, w = (a + 1) % 3, (a + 2) % 3
    pj, pd = (u, w) if s[u] >= s[w] else (w, u)
    lb = min(0.05, s[pd] * 0.08)
    bingkai(b, "u", s, a, lb, tebal=max(t, 0.02) if t >= 0.02 else t)
    # alas gelap di balik bilah: tidak tembus pandang (bentuk lama juga pejal; lantai di bawahnya tidak selalu digambar)
    b.kotak("black", V(a, -(t / 2 - 0.002) if a == 1 else 0.0, u, 0, w, 0), V(a, 0.004, u, s[u] - 2 * lb, w, s[w] - 2 * lb), 0)
    jarak = 0.085
    n = int((s[pj] - 2 * lb) / jarak)
    for q in range(1, n):
        x = -s[pj] / 2 + lb + (s[pj] - 2 * lb) * q / n
        b.kotak("u", V(a, 0, pj, x, pd, 0), V(a, t * 0.92, pj, 0.008, pd, s[pd] - 2 * lb + 0.006), 0.0015)
    m = max(2, int(s[pd] / 0.28))
    for q in range(1, m):
        y = -s[pd] / 2 + s[pd] * q / m
        b.kotak("u", V(a, 0, pd, y, pj, 0), V(a, t * 0.7, pd, 0.007, pj, s[pj] - 2 * lb + 0.006), 0.0015)


def f_lampu(b, s, k):
    """lensa (bahan aslinya) dalam bezel baja bersekrup"""
    a = sumbu(s)[0]
    t = s[a]
    u, w = (a + 1) % 3, (a + 2) % 3
    su, sw = s[u], s[w]
    lb = max(0.004, min(su, sw) * 0.18)
    bingkai(b, "metal_dark", s, a, lb, tebal=max(t * 0.9, 0.004))
    b.kotak("u", (0, 0, 0), V(a, t, u, su - 1.4 * lb, w, sw - 1.4 * lb), min(t * 0.3, lb * 0.6))
    if max(su, sw) > 0.3:       # jeruji pelindung lensa panjang
        pj, pd = (u, w) if su >= sw else (w, u)
        n = int(s[pj] / 0.16)
        for q in range(1, n):
            x = -s[pj] / 2 + s[pj] * q / n
            b.kotak("metal_dark", V(a, 0, pj, x, pd, 0), V(a, t + 0.004, pj, 0.008, pd, s[pd] - lb), 0.002)


def f_baut_kotak(b, s, k):
    a = max(range(3), key=lambda i: -s[i])
    u, w = (a + 1) % 3, (a + 2) % 3
    r = min(s[u], s[w]) / 2
    b.baut("u", (0, 0, 0), r, s[a], a)


def f_baut(b, s, k):
    r, h = s[0] / 2, s[1]
    if h > r * 3:
        b.silinder("u", (0, -h * 0.15, 0), r * 0.55, h * 0.7, 1, 8)
        b.silinder("u", (0, h * 0.25, 0), r * 1.0, h * 0.14, 1, 12)
        b.silinder("u", (0, h * 0.41, 0), r * 0.8, h * 0.18, 1, 6)
    else:
        b.baut("u", (0, 0, 0), r, h, 1)


def _seg(r):
    return 6 if r < 0.025 else 10 if r < 0.1 else 14 if r < 0.3 else 24 if r < 1.0 else 32


def f_pipa(b, s, k):
    r, h = s[0] / 2, s[1]
    seg = _seg(r)
    b.silinder("u", (0, 0, 0), r * 0.86, h - 0.004, 1, seg, 0)
    ck = min(h * 0.12, max(0.02, r * 0.5))
    n = max(1, int(h / 1.6))
    for q in range(n + 1):
        y = -h / 2 + ck / 2 + (h - ck) * q / n
        b.silinder("u", (0, y, 0), r, ck, 1, seg, min(ck, r) * 0.18)
        if r >= 0.15:
            for j in range(6):
                an = T * j / 6
                b.silinder("metal", (math.cos(an) * r * 0.93, y, math.sin(an) * r * 0.93), r * 0.06, ck * 0.98, 1, 6, 0)


def f_tiang(b, s, k):
    """tiang/bolar: pelat kaki berbaut, batang, cincin, topi"""
    r, h = s[0] / 2, s[1]
    seg = _seg(r)
    rb = r * 0.74
    pk = min(0.02, h * 0.04)
    b.silinder("u", (0, -h / 2 + pk / 2, 0), r, pk, 1, seg)
    b.silinder("u", (0, 0, 0), rb, h - 2 * pk, 1, seg, 0)
    b.bubut("u", (0, h / 2 - pk * 2.6, 0), [(rb, 0), (r, pk * 0.5), (r, pk * 1.6), (r * 0.72, pk * 2.35), (0, pk * 2.6)], 1, seg)
    if h > 0.3:
        b.silinder("u", (0, -h / 2 + pk * 2.2, 0), rb * 1.18, pk * 1.6, 1, seg, 0)
    if r >= 0.04:
        for j in range(4):
            an = T * (j + 0.5) / 4
            b.silinder("metal", (math.cos(an) * r * 0.86, -h / 2 + pk, math.sin(an) * r * 0.86), r * 0.11, pk * 1.4, 1, 6)
    if h > 0.6:
        b.silinder("black" if r > 0.07 else "u", (0, h / 2 - pk * 9, 0), rb * 1.04, pk * 3, 1, seg, 0.002)


def f_klem(b, s, k):
    r, h = s[0] / 2, s[1]
    b.bubut("u", (0, 0, 0), [(r * 0.55, -h / 2), (r * 0.86, -h / 2), (r * 0.86, h / 2), (r * 0.55, h / 2)], 1, 10)
    for sg in (-1, 1):
        b.kotak("u", (sg * r * 0.9, 0, 0), (r * 0.2, h * 0.9, r * 0.36), 0)
        b.silinder("metal", (sg * r * 0.9, 0, r * 0.2), r * 0.09, r * 0.06, 2, 6, 0)


def f_flens(b, s, k):
    r, h = s[0] / 2, s[1]
    seg = max(12 if r < 0.15 else 20, _seg(r))
    b.bubut("u", (0, 0, 0), [(0, -h * 0.3), (r * 0.62, -h * 0.3), (r * 0.68, -h / 2), (r * 0.97, -h / 2), (r, -h * 0.3), (r, h * 0.3),
                             (r * 0.97, h / 2), (r * 0.68, h / 2), (r * 0.62, h * 0.3), (0, h * 0.3)], 1, seg)
    b.silinder("u", (0, 0, 0), r * 0.4, h, 1, seg)
    n = 6 if r < 0.15 else 8 if r < 0.5 else 16
    for j in range(n):
        an = T * j / n
        b.silinder("metal", (math.cos(an) * r * 0.83, 0, math.sin(an) * r * 0.83), min(r * 0.07, 0.08), h * 0.98, 1, 6, 0)


def f_bejana(b, s, k):
    """badan mesin/tangki silindris: sambungan berflens, pita, rusuk tegak, baut"""
    r, h = s[0] / 2, s[1]
    if r < 0.12:
        return f_pipa(b, s, k)
    seg = max(32, _seg(r))
    fl = min(h * 0.14, max(0.03, r * 0.09))
    rb = r * 0.93
    b.silinder("u", (0, 0, 0), rb, h - fl, 1, seg, 0)
    ys = [-h / 2 + fl / 2, h / 2 - fl / 2]
    n = int(h / 1.3)
    ys += [-h / 2 + h * q / (n + 1) for q in range(1, n + 1)]
    for y in ys:
        b.silinder("u", (0, y, 0), r, fl, 1, seg, min(0.02, fl * 0.2))
        nb = 12 if r < 0.8 else 24
        ujung = abs(y) > h / 2 - fl
        if ujung:
            sg = 1 if y > 0 else -1
            for j in range(nb):
                an = T * j / nb
                b.silinder("metal", (math.cos(an) * r * 0.87, sg * (h / 2 - fl * 0.15), math.sin(an) * r * 0.87), min(0.04, r * 0.035), fl * 0.3, 1, 6)
    if h > 0.5:
        nr = 6 if r < 0.8 else 10
        for j in range(nr):
            an = T * (j + 0.3) / nr
            u, w = math.cos(an), math.sin(an)
            lw, tl = r * 0.07, (r - rb) * 1.0
            pts = [(u * rb * 0.98 - w * lw / 2, w * rb * 0.98 + u * lw / 2), (u * rb * 0.98 + w * lw / 2, w * rb * 0.98 - u * lw / 2),
                   (u * (rb + tl * 0.8) + w * lw / 2, w * (rb + tl * 0.8) - u * lw / 2), (u * (rb + tl * 0.8) - w * lw / 2, w * (rb + tl * 0.8) + u * lw / 2)]
            # sumbu y: bidang (z, x)
            b.prisma("u", (0, 0, 0), [(pz, px) for px, pz in pts], h - 2 * fl, 1)


def f_kaleng(b, s, k):
    r, h = s[0] / 2, s[1]
    seg = 16
    b.bubut("u", (0, 0, 0), [(0, -h / 2 + h * 0.06), (r * 0.88, -h / 2 + h * 0.06), (r, -h / 2), (r, -h / 2 + h * 0.08), (r * 0.94, -h / 2 + h * 0.13),
                             (r * 0.94, h / 2 - h * 0.13), (r, h / 2 - h * 0.08), (r, h / 2), (r * 0.88, h / 2 - h * 0.06), (0, h / 2 - h * 0.06)], 1, seg)
    b.bubut("paper", (0, 0, 0), [(r * 0.955, -h * 0.25), (r * 0.955, h * 0.25)], 1, seg)
    b.silinder("metal", (r * 0.3, h / 2 - h * 0.07, 0), r * 0.22, h * 0.04, 1, 8)


def f_meter(b, s, k):
    """pengukur tekanan: bezel, muka, jarum; sumbu tipis = arah muka"""
    a = sumbu(s)[0]
    u, w = (a + 1) % 3, (a + 2) % 3
    t = s[a]
    r = min(s[u], s[w]) / 2
    b.bubut("metal_dark", (0, 0, 0), [(r * 0.8, -t / 2), (r, -t / 2), (r, t * 0.3), (r * 0.93, t / 2), (r * 0.82, t / 2), (r * 0.8, t * 0.2), (r * 0.8, -t / 2)], a, 24)
    b.silinder("u" if k == "layar" else "paper", (0, 0, 0), r * 0.82, t * 0.55, a, 24, 0)
    for sg in (-1, 1):
        for j in range(9):
            an = math.radians(-140 + j * 35)
            b.kotak("black", V(a, sg * t * 0.29, u, math.cos(an) * r * 0.66, w, math.sin(an) * r * 0.66), V(a, t * 0.06, u, r * 0.06, w, r * 0.06), 0)
        b.prisma("black", V(a, sg * t * 0.31, u, 0, w, 0), [(-r * 0.05, -r * 0.08), (r * 0.08, -r * 0.05), (r * 0.42, r * 0.52)], t * 0.05, a)
        b.silinder("metal", V(a, sg * t * 0.34, u, 0, w, 0), r * 0.09, t * 0.12, a, 10)


def f_kertas(b, s, k):
    """lembar kertas sedikit terangkat di satu sudut, dengan baris tulisan"""
    a = sumbu(s)[0]
    t = s[a]
    u, w = (a + 1) % 3, (a + 2) % 3
    su, sw = s[u], s[w]
    rnd = random.Random(int(su * 1000) * 31 + int(sw * 1000))
    N_ = 2
    tb = max(0.0012, t * 0.25)

    def z(i, j):
        q = max(0, i + j - N_ - 1) / (N_ - 1)
        return -t / 2 + tb / 2 + (t - tb) * q * 0.8

    pts = []
    for sg in (-1, 1):
        for i in range(N_ + 1):
            for j in range(N_ + 1):
                pts.append(V(a, z(i, j) + sg * tb / 2, u, -su / 2 + su * i / N_, w, -sw / 2 + sw * j / N_))
    n = (N_ + 1) ** 2
    id_ = lambda l, i, j: l * n + i * (N_ + 1) + j
    faces = []
    for i in range(N_):
        for j in range(N_):
            faces.append([id_(1, i, j), id_(1, i + 1, j), id_(1, i + 1, j + 1), id_(1, i, j + 1)])
            faces.append([id_(0, i, j), id_(0, i, j + 1), id_(0, i + 1, j + 1), id_(0, i + 1, j)])
    tepi = [(i, 0) for i in range(N_)] + [(N_, j) for j in range(N_)] + [(i, N_) for i in range(N_, 0, -1)] + [(0, j) for j in range(N_, 0, -1)]
    for q in range(len(tepi)):
        p, r = tepi[q], tepi[(q + 1) % len(tepi)]
        faces.append([id_(0, *p), id_(0, *r), id_(1, *r), id_(1, *p)])
    b.mesh("u", pts, faces)
    # tulisan pada muka +a
    pj, pd = (u, w) if su >= sw else (w, u)
    nb = max(2, min(4, int(s[pd] / 0.05))) if s[pd] >= 0.08 else 0        # terlalu sempit: tanpa baris tulisan
    for q in range(nb):
        y = -s[pd] * 0.34 + s[pd] * 0.62 * q / nb
        L = s[pj] * (0.35 + 0.35 * rnd.random())
        b.kotak("black", V(a, -t / 2 + tb + 0.0004, pj, -s[pj] * 0.36 + L / 2, pd, y), V(a, 0.0006, pj, L, pd, s[pd] * 0.022), 0)


def f_kasur(b, s, k):
    """bantalan/kasur: tepi membulat penuh, jahitan tepi"""
    a = sumbu(s)[0]
    u, w = (a + 1) % 3, (a + 2) % 3
    t, su, sw = s[a], s[u], s[w]
    N_ = 8

    def tk(i):
        x = -1 + 2 * i / N_
        return math.copysign(abs(x) ** 0.7, x)

    pts, faces = [], []
    for sg in (-1, 1):
        base = len(pts)
        for i in range(N_ + 1):
            for j in range(N_ + 1):
                x, y = tk(i), tk(j)
                d = max(0.0, (1 - x ** 6) * (1 - y ** 6)) ** 0.5
                pts.append(V(a, sg * (t * 0.22 + t * 0.28 * d), u, x * su / 2, w, y * sw / 2))
        for i in range(N_):
            for j in range(N_):
                q = [base + i * (N_ + 1) + j, base + (i + 1) * (N_ + 1) + j, base + (i + 1) * (N_ + 1) + j + 1, base + i * (N_ + 1) + j + 1]
                faces.append(q if sg > 0 else q[::-1])
    n = (N_ + 1) ** 2
    tepi = [(i, 0) for i in range(N_)] + [(N_, j) for j in range(N_)] + [(i, N_) for i in range(N_, 0, -1)] + [(0, j) for j in range(N_, 0, -1)]
    for q in range(len(tepi)):
        (i0, j0), (i1, j1) = tepi[q], tepi[(q + 1) % len(tepi)]
        p, r = i0 * (N_ + 1) + j0, i1 * (N_ + 1) + j1
        faces.append([p, r, n + r, n + p])
    b.mesh("u", pts, faces)
    for sg in (-1, 1):
        for q in (-1, 1):
            b.kotak("u", V(a, sg * t * 0.2, u, 0, w, q * (sw / 2 - 0.006)), V(a, 0.012, u, su * 0.9, w, 0.012), 0.004)
            b.kotak("u", V(a, sg * t * 0.2, u, q * (su / 2 - 0.006), w, 0), V(a, 0.012, u, 0.012, w, sw * 0.9), 0.004)


def f_ranjang(b, s, k):
    """ranjang rangka pipa: kaki, palang, kasur, sandaran kepala"""
    sx, sy, sz = s
    a = 0 if sx >= sz else 2
    o = 2 - a
    L, W = s[a], s[o]
    r = min(0.03, W * 0.04)
    if sy < 0.25:       # rangka ranjang terguling: pipa keliling, anyaman pelat, kasur tipis yang melorot
        r = min(r, sy * 0.3)
        for z in (-1, 1):
            b.silinder("metal_dark", V(a, 0, 1, -sy / 2 + r, o, z * (W / 2 - r)), r, L, a, 10)
        for x in (-1, -0.33, 0.33, 1):
            b.silinder("metal_dark", V(a, x * (L / 2 - r), 1, -sy / 2 + r, o, 0), r * 0.8, W - 2 * r, o, 8)
        for q in range(1, 9):
            b.kotak("u", V(a, 0, 1, -sy / 2 + r, o, -W / 2 + W * q / 9), V(a, L - 2 * r, 1, 0.006, o, 0.025), 0)
        for q in range(1, 12):
            b.kotak("u", V(a, -L / 2 + L * q / 12, 1, -sy / 2 + r + 0.006, o, 0), V(a, 0.025, 1, 0.006, o, W - 2 * r), 0)
        b.kotak("cloth", V(a, -L * 0.12, 1, r * 0.7, o, W * 0.03), V(a, L * 0.7, 1, sy - 2 * r, o, W * 0.86), sy * 0.2)
        for x in (-1, 1):
            for z in (-1, 1):
                b.silinder("metal", V(a, x * (L / 2 - r), 1, 0, o, z * (W / 2 - r)), r * 0.9, sy, 1, 8)
        return
    for x in (-1, 1):
        for z in (-1, 1):
            h = sy if x < 0 else sy * 0.72
            b.silinder("metal_dark", V(a, x * (L / 2 - r), 1, -sy / 2 + h / 2, o, z * (W / 2 - r)), r, h, 1, 10)
        b.silinder("metal_dark", V(a, x * (L / 2 - r), 1, (sy / 2 - r) if x < 0 else sy * 0.2, o, 0), r, W - 2 * r, o, 10)
        for q in (-0.5, 0, 0.5):
            h = (sy if x < 0 else sy * 0.72) - sy * 0.45
            b.silinder("metal_dark", V(a, x * (L / 2 - r), 1, -sy * 0.05 + h / 2 - 0.02, o, q * (W - 4 * r) / 1.5), r * 0.55, h, 1, 8)
    for z in (-1, 1):
        b.kotak("u", V(a, 0, 1, -sy * 0.1, o, z * (W / 2 - r)), V(a, L - 2 * r, 1, sy * 0.08, o, r * 1.6))
    b.kotak("u", V(a, 0, 1, -sy * 0.05, o, 0), V(a, L - 4 * r, 1, 0.02, o, W - 3 * r), 0.004)
    b.kotak("cloth", V(a, 0, 1, sy * 0.07, o, 0), V(a, L - 4 * r, 1, sy * 0.2, o, W - 4 * r), min(0.05, sy * 0.07))
    b.kotak("paper", V(a, -L * 0.3, 1, sy * 0.21, o, 0), V(a, L * 0.18, 1, sy * 0.09, o, W * 0.6), 0.04)


def f_sungkup(b, s, k):
    """sungkup dapur: corong terpancung berongga dengan talang tepi"""
    sx, sy, sz = s
    t = 0.02
    atas = [(sx * 0.24, sz * 0.3), (sx * 0.24, sz * 0.3)]
    hx, hz = sx / 2, sz / 2
    ax, az = sx * 0.24, sz * 0.3
    y0, y1 = -sy / 2, sy / 2
    lim = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    luar0 = [(x * hx, y0 + 0.05, z * hz) for x, z in lim]
    luar1 = [(x * ax, y1, z * az) for x, z in lim]
    dalam0 = [(x * (hx - t * 2), y0 + 0.05, z * (hz - t * 2)) for x, z in lim]
    dalam1 = [(x * (ax - t), y1 - t, z * (az - t)) for x, z in lim]
    for i in range(4):
        j = (i + 1) % 4
        b.muka("u", [luar0[i], luar1[i], luar1[j], luar0[j]])
        b.muka("u", [dalam0[j], dalam1[j], dalam1[i], dalam0[i]])
        b.muka("u", [luar0[j], dalam0[j], dalam0[i], luar0[i]])
    b.muka("u", luar1[::-1])
    b.muka("black", dalam1)
    bingkai(b, "u", s, 1, 0.035, tebal=0.06)
    # bingkai di atas berpusat y=0: geser ke tepi bawah
    v, f = b.d["u"]
    for q in range(len(v) - 4 * 24, len(v)):
        v[q] = (v[q][0], v[q][1] + y0 + 0.03, v[q][2])
    for x in (-1, 0, 1):
        b.silinder("metal", (x * sx * 0.3, y0 + 0.03, hz - 0.004), 0.012, 0.012, 2, 6)


def f_rusak(b, s, k):
    """panel rusak: lembar bergerigi, bengkok, dengan sisa baut"""
    a = sumbu(s)[0]
    u, w = (a + 1) % 3, (a + 2) % 3
    t, su, sw = s[a], s[u], s[w]
    rnd = random.Random(int(su * 997) + int(sw * 577) + int(t * 331))
    tb = min(0.025, t * 0.3)
    N_ = 6
    pts, faces = [], []

    def titik(i, j):
        x = -su / 2 + su * i / N_
        y = -sw / 2 + sw * j / N_
        if (i in (0, N_)) and 0 < j < N_:
            x *= 1 - rnd.random() * 0.14
        if (j in (0, N_)) and 0 < i < N_:
            y *= 1 - rnd.random() * 0.14
        q = max(0.0, (i / N_) + (j / N_) - 1.0)
        z = -t / 2 + tb / 2 + (t - tb) * min(1.0, q * q * 1.2 + rnd.random() * 0.12)
        return x, y, z

    grid = [[titik(i, j) for j in range(N_ + 1)] for i in range(N_ + 1)]
    for sg in (-1, 1):
        for i in range(N_ + 1):
            for j in range(N_ + 1):
                x, y, z = grid[i][j]
                pts.append(V(a, z + sg * tb / 2, u, x, w, y))
    n = (N_ + 1) ** 2
    id_ = lambda l, i, j: l * n + i * (N_ + 1) + j
    for i in range(N_):
        for j in range(N_):
            faces.append([id_(1, i, j), id_(1, i + 1, j), id_(1, i + 1, j + 1), id_(1, i, j + 1)])
            faces.append([id_(0, i, j), id_(0, i, j + 1), id_(0, i + 1, j + 1), id_(0, i + 1, j)])
    tepi = [(i, 0) for i in range(N_)] + [(N_, j) for j in range(N_)] + [(i, N_) for i in range(N_, 0, -1)] + [(0, j) for j in range(N_, 0, -1)]
    for q in range(len(tepi)):
        p, r = tepi[q], tepi[(q + 1) % len(tepi)]
        faces.append([id_(0, *p), id_(0, *r), id_(1, *r), id_(1, *p)])
    b.mesh("u", pts, faces)
    for i, j in ((1, 1), (1, N_ - 1), (N_ - 1, 1), (3, 1), (1, 3)):
        x, y, z = grid[i][j]
        b.silinder("black", V(a, z + tb / 2, u, x, w, y), 0.014, 0.006, a, 6)


def f_beling(b, s, k):
    a = sumbu(s)[0]
    u, w = (a + 1) % 3, (a + 2) % 3
    su, sw = s[u], s[w]
    rnd = random.Random(int(su * 991) + int(sw * 613))
    n = 4
    pj, pd = (u, w) if su >= sw else (w, u)
    for q in range(n):
        x0 = -s[pj] / 2 + s[pj] * q / n
        x1 = x0 + s[pj] / n
        h = s[pd] * (1.0 if q == 1 else 0.35 + 0.6 * rnd.random())
        tri = [(x0, -s[pd] / 2), (x1, -s[pd] / 2), (x0 + (x1 - x0) * rnd.random(), -s[pd] / 2 + h)]
        uu, ww = (a + 1) % 3, (a + 2) % 3
        poli = [(x, y) if uu == pj else (y, x) for x, y in tri]
        if uu != pj:
            poli = poli[::-1]
        b.prisma("u", (0, 0, 0), poli, s[a], a)


def f_siku(b, s, k):
    """penopang segitiga berlubang dengan dua sayap"""
    a = sumbu(s)[0]
    u, w = (a + 1) % 3, (a + 2) % 3
    su, sw, t = s[u], s[w], s[a]
    hu, hw = su / 2, sw / 2
    tt = min(0.02, min(su, sw) * 0.14)
    b.kotak("u", V(a, 0, u, -hu + tt / 2, w, 0), V(a, t, u, tt, w, sw), 0.003)
    b.kotak("u", V(a, 0, u, 0, w, hw - tt / 2), V(a, t, u, su, w, tt), 0.003)
    b.prisma("u", (0, 0, 0), [(-hu + tt * 0.6, -hw), (-hu + tt * 2.0, -hw), (hu, hw - tt * 2.0), (hu, hw - tt * 0.6), (-hu + tt * 0.6, hw - tt * 0.6)][:4], t * 0.45, a)


def f_engsel(b, s, k):
    j = sumbu(s)[2]
    a, i = sumbu(s)[0], sumbu(s)[1]
    r = min(s[a], s[i]) * 0.36
    b.silinder("u", (0, 0, 0), r, s[j], j, 12)
    for q in (-1, 0, 1):
        b.silinder("metal", V(a, 0, i, 0, j, q * s[j] * 0.3), r * 1.14, s[j] * 0.04, j, 12)
    b.kotak("u", V(a, -s[a] / 2 + s[a] * 0.15, i, 0, j, 0), V(a, s[a] * 0.3, i, s[i], j, s[j] * 0.86), 0.003)


def f_katup(b, s, k):
    sx, sy, sz = s
    j = sumbu(s)[2]
    a, i = sumbu(s)[0], sumbu(s)[1]
    r = min(s[a], s[i]) / 2
    b.silinder("u", (0, 0, 0), r * 0.7, s[j], j, 12)
    for sg in (-1, 1):
        b.silinder("u", V(a, 0, i, 0, j, sg * (s[j] / 2 - s[j] * 0.07)), r, s[j] * 0.14, j, 6)
    b.silinder("metal", (0, 0, 0), r * 0.85, s[j] * 0.34, j, 12)
    b.kotak("yellow", (0, sy / 2 - 0.008, 0), V(1, 0.016, j, s[j] * 0.55, a if a != 1 else i, r * 0.5), 0.004)


def f_talang(b, s, k):
    """baki kabel berlubang dengan bibir samping"""
    sx, sy, sz = s
    a = 0 if sx >= sz else 2
    o = 2 - a
    L, W = s[a], s[o]
    for sg in (-1, 1):
        b.kotak("u", V(a, 0, 1, 0, o, sg * (W / 2 - 0.008)), V(a, L, 1, sy, o, 0.016), 0.003)
        b.kotak("u", V(a, 0, 1, -sy / 2 + 0.006, o, sg * W * 0.17), V(a, L, 1, 0.01, o, 0.03), 0.002)
    n = max(2, int(L / 0.25))
    for q in range(n + 1):
        x = -L / 2 + 0.03 + (L - 0.06) * q / n
        b.kotak("u", V(a, x, 1, -sy / 2 + 0.008, o, 0), V(a, 0.06, 1, 0.012, o, W - 0.02), 0.002)


def f_kabel(b, s, k):
    """berkas kabel di dalam baki: beberapa kabel dan pengikat"""
    sx, sy, sz = s
    a = 0 if sx >= sz else 2
    o = 2 - a
    L, W = s[a], s[o]
    rnd = random.Random(int(L * 100))
    r = sy / 2
    n = max(3, int(W / (r * 1.5)))
    for q in range(n):
        x = -W / 2 + r + (W - 2 * r) * q / (n - 1)
        rr = r * (0.55 + 0.45 * ((q * 7) % 3) / 2)
        b.silinder("u", V(a, 0, 1, -sy / 2 + rr, o, x), rr, L, a, 6, 0)
    m = max(2, int(L / 0.9))
    for q in range(m):
        x = -L / 2 + L * (q + 0.5) / m
        b.kotak("metal", V(a, x, 1, 0, o, 0), V(a, 0.028, 1, sy, o, W), r * 0.6)


def f_bilah(b, s, k):
    """bilah kisi ventilasi miring"""
    sx, sy, sz = s
    j = 2 if sz >= sx else 0
    a = 2 - j
    u, w = (j + 1) % 3, (j + 2) % 3
    ha, hy = s[a] / 2, sy / 2
    tri = [(-ha, hy), (-ha, hy * 0.45), (ha * 0.7, -hy), (ha, -hy), (ha, -hy * 0.5), (-ha * 0.55, hy)]
    poli = [(x, y) if u == a else (y, x) for x, y in tri]
    if u != a:
        poli = poli[::-1]
    b.prisma("u", (0, 0, 0), poli, s[j] - 0.012, j)
    for sg in (-1, 1):
        b.kotak("u", V(a, 0, 1, 0, j, sg * (s[j] / 2 - 0.005)), V(a, s[a], 1, sy, j, 0.01), 0.002)


def f_daun_rata(b, s, k):
    """daun pintu servis: muka tetap rata (lampu dan pita hazard menempel padanya), alur sambungan dan baut tepi"""
    a = sumbu(s)[0]
    u, w = (1, 2) if a == 0 else (1, 0)          # u = tegak, w = lebar
    b.kotak("u", (0, 0, 0), s, 0.01)
    for sg in (-1, 1):
        muka = sg * (s[a] / 2 - 0.001)
        for y in (-0.22, 0.12):
            b.kotak("black", V(a, muka, u, y * s[u], w, 0), V(a, 0.002, u, 0.012, w, s[w] * 0.94), 0)
        for qu in (-1, 1):
            for qw in (-1, 0, 1):
                b.silinder("metal", V(a, muka, u, qu * (s[u] / 2 - 0.05), w, qw * (s[w] / 2 - 0.05)), min(0.016, s[w] * 0.04), 0.002, a, 8, 0)


def f_catok(b, s, k):
    """ragum meja: alas berbaut, rahang tetap, rahang geser, ulir, dan tuas"""
    sx, sy, sz = s
    b.kotak("u", (0, -sy / 2 + sy * 0.09, 0), (sx * 0.7, sy * 0.18, sz), 0.004)              # alas
    for tx in (-1, 1):
        for tz in (-1, 1):
            b.silinder("metal", (tx * sx * 0.27, -sy / 2 + sy * 0.20, tz * sz * 0.36), sz * 0.06, sy * 0.05, 1, 8)
    b.kotak("u", (-sx * 0.02, -sy * 0.14, 0), (sx * 0.56, sy * 0.36, sz * 0.46), 0.006)     # badan
    for x in (-sx * 0.22, sx * 0.12):                                                        # dua rahang
        b.kotak("u", (x, sy * 0.19, 0), (sx * 0.14, sy * 0.46, sz * 0.62), 0.006)
    for x in (-sx * 0.14, sx * 0.04):                                                        # mulut rahang baja
        b.kotak("metal", (x, sy / 2 - sy * 0.12, 0), (sx * 0.035, sy * 0.24, sz * 0.74), 0.002)
    b.silinder("metal", (sx * 0.29, -sy * 0.14, 0), sz * 0.11, sx * 0.30, 0, 12)             # ulir
    b.silinder("u", (sx * 0.45, -sy * 0.14, 0), sz * 0.17, sx * 0.08, 0, 12)                 # kepala ulir
    b.silinder("metal", (sx * 0.47, -sy * 0.14, 0), sz * 0.035, sz * 0.9, 2, 8)              # tuas
    for tz in (-1, 1):
        b.silinder("metal", (sx * 0.47, -sy * 0.14, tz * sz * 0.45), sz * 0.07, sz * 0.07, 2, 8)


KELUARGA = {n[2:]: f for n, f in globals().items() if n.startswith("f_")}


# ---- muka sejajar yang nyaris sebidang (z-fighting; audit G02: < 2,5 mm): bahan sama dibuat rata, beda bahan dijarakkan 3 mm
def _luas2(p):
    return sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))) / 2


def _tumpang(sub, potong):
    out = sub
    for i in range(len(potong)):
        a, c = potong[i], potong[(i + 1) % len(potong)]
        masuk, out = out, []
        if not masuk:
            return 0.0
        sisi = lambda q: (c[0] - a[0]) * (q[1] - a[1]) - (c[1] - a[1]) * (q[0] - a[0])
        for j in range(len(masuk)):
            p, q = masuk[j], masuk[(j + 1) % len(masuk)]
            sp, sq = sisi(p), sisi(q)
            if sp >= 0:
                out.append(p)
            if sp * sq < 0:
                t = sp / (sp - sq)
                out.append((p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])))
    return abs(_luas2(out)) if len(out) > 2 else 0.0


def _bidang(v, f):
    n = [0.0, 0.0, 0.0]
    for k in range(len(f)):
        p, q = v[f[k]], v[f[(k + 1) % len(f)]]
        for i in range(3):
            j, l = (i + 1) % 3, (i + 2) % 3
            n[i] += (p[j] - q[j]) * (p[l] + q[l])
    pj = math.sqrt(sum(x * x for x in n))
    if pj < 2 * 0.0003:
        return None
    return [x / pj for x in n]


def rapikan(d, ulang=12):
    for _ in range(ulang):
        for data in d.values():
            data_v = data[0]
            data_v[:] = [list(p) for p in data_v]
        keranjang = {}
        for m, (v, faces) in d.items():
            for f in faces:
                n = _bidang(v, f)
                if n is not None:
                    keranjang.setdefault(tuple(round(x * 40) for x in n), []).append((m, v, f, n))
        ubah = 0
        for daftar in keranjang.values():
            if len(daftar) < 2:
                continue
            n = daftar[0][3]
            ref = (0, 1, 0) if abs(n[1]) < 0.9 else (1, 0, 0)
            u = (n[1] * ref[2] - n[2] * ref[1], n[2] * ref[0] - n[0] * ref[2], n[0] * ref[1] - n[1] * ref[0])
            pu = math.sqrt(sum(x * x for x in u))
            u = [x / pu for x in u]
            w = (n[1] * u[2] - n[2] * u[1], n[2] * u[0] - n[0] * u[2], n[0] * u[1] - n[1] * u[0])
            titik = lambda p, e: p[0] * e[0] + p[1] * e[1] + p[2] * e[2]
            brs = []
            for m, v, f, _n in daftar:
                q = [(titik(v[i], u), titik(v[i], w)) for i in f]
                if _luas2(q) < 0:
                    q.reverse()
                brs.append((titik(v[f[0]], n), min(x for x, _ in q), max(x for x, _ in q), min(y for _, y in q), max(y for _, y in q), q, m, v, f))
            brs.sort(key=lambda x: x[0])
            for a in range(len(brs)):
                A = brs[a]
                for c in range(a + 1, len(brs)):
                    B = brs[c]
                    if B[0] - A[0] >= 0.0062:
                        break
                    if not (B[1] < A[2] - 1e-4 and B[2] > A[1] + 1e-4 and B[3] < A[4] - 1e-4 and B[4] > A[3] + 1e-4):
                        continue
                    da = titik(A[7][A[8][0]], n)           # posisi terkini (bisa sudah digeser)
                    db = titik(B[7][B[8][0]], n)
                    sama = A[6] == B[6]
                    gap = db - da
                    if sama:
                        if abs(gap) < 2e-6 or abs(gap) >= 0.0062:
                            continue
                    elif abs(gap) >= 0.0029:
                        continue
                    if _tumpang(A[5], B[5]) < 0.0002:
                        continue
                    if sama:                                 # yang lebih dalam diratakan ke yang luar
                        kena, tuju = (A, db) if gap > 0 else (B, da)
                    elif A[6] == "u":                        # rincian (baut, tulisan, bezel) menonjol 3 mm di atas badan
                        kena, tuju = B, da + 0.0032
                    elif B[6] == "u":
                        kena, tuju = A, db + 0.0032
                    else:
                        kena, tuju = (B, da + 0.0032) if gap >= 0 else (A, db + 0.0032)
                    for i in kena[8]:
                        geser = tuju - titik(kena[7][i], n)  # ditetapkan mutlak: titik bersama tidak tergeser dua kali
                        for k in range(3):
                            kena[7][i][k] += n[k] * geser
                    ubah += 1
        if not ubah:
            break
    for data in d.values():
        data_v = data[0]
        data_v[:] = [tuple(p) for p in data_v]


def jadi_mesh(nama, v, f, col):
    me = bpy.data.meshes.new(nama)
    me.from_pydata([(x, -z, y) for x, y, z in v], [], f)          # Godot (Y atas) -> Blender (Z atas)
    me.validate()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    # potong tiap 1,5 m supaya Godot bisa memecahnya per chunk lampu
    lo = [min(p.co[i] for p in bm.verts) for i in range(3)]
    hi = [max(p.co[i] for p in bm.verts) for i in range(3)]
    for i in range(3):
        n = int((hi[i] - lo[i]) / 2.4)
        for q in range(1, n + 1):
            c = lo[i] + (hi[i] - lo[i]) * q / (n + 1)
            no = [0, 0, 0]
            no[i] = 1
            co = [0, 0, 0]
            co[i] = c
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])          # segitiga segaris/luas nol (sisa perataan muka) dibuang
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 8e-7], context="FACES")
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(35))
    uv = me.uv_layers.new(name="UVMap")         # proyeksi kotak, sama susunannya dengan BoxMesh (bahan memakai triplanar)
    for poli in me.polygons:
        a = max(range(3), key=lambda i: abs(poli.normal[i]))
        for li in poli.loop_indices:
            p = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = (p[(a + 1) % 3], p[(a + 2) % 3])
    o = bpy.data.objects.new(nama, me)
    col.objects.link(o)
    return o


def buang_kembar(meshes):
    """segitiga yang sama persis: searah disisakan satu; berlawanan arah (dua padatan saling menempel, tidak terlihat) dibuang keduanya"""
    lihat, buang = {}, [set() for _ in meshes]
    for m, me in enumerate(meshes):
        for poli in me.polygons:
            pts = [me.vertices[i].co.copy() for i in poli.vertices]
            k = [tuple(round(c * 1000) for c in p) for p in pts]
            a = k.index(min(k))
            r, pts = tuple(k[a:] + k[:a]), pts[a:] + pts[:a]
            if r in lihat:
                buang[m].add(poli.index)
                continue
            lawan = lihat.get((r[0], r[2], r[1]))
            # lawan arah: hanya yang benar-benar berimpit (lembaran tipis tidak boleh hilang)
            if lawan is not None and all((p - q).length < 0.0003 for p, q in zip(pts, (lawan[2][0], lawan[2][2], lawan[2][1]))):
                buang[m].add(poli.index)
                buang[lawan[0]].add(lawan[1])
            lihat[r] = (m, poli.index, pts)
    for me, hapus in zip(meshes, buang):
        if hapus:
            bm = bmesh.new()
            bm.from_mesh(me)
            bm.faces.ensure_lookup_table()
            bmesh.ops.delete(bm, geom=[bm.faces[i] for i in hapus], context="FACES")
            bm.to_mesh(me)
            bm.free()


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    minta = json.load(open(argv[0], encoding="utf-8"))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.context.scene.collection
    hasil, tri, objs = {}, 0, []
    for idx, key in enumerate(sorted(minta)):
        fam, varian, *uk = key.split("|")
        s = [float(x) for x in uk]
        b = Benda()
        KELUARGA[fam](b, s, varian)
        for _ in range(3):                  # merapikan muka nyaris sebidang, lalu selubung dikembalikan
            rapikan(b.d)
            # selubung harus sama dengan bentuk lama
            semua = [p for v, _ in b.d.values() for p in v]
            lo = [min(p[i] for p in semua) for i in range(3)]
            hi = [max(p[i] for p in semua) for i in range(3)]
            for i in range(3):
                skala = s[i] / max(1e-6, hi[i] - lo[i])
                tengah = (hi[i] + lo[i]) / 2
                if abs(skala - 1) > 0.002 or abs(tengah) > 0.0005:
                    for v, _ in b.d.values():
                        for q, p in enumerate(v):
                            p = list(p)
                            p[i] = (p[i] - tengah) * skala
                            v[q] = tuple(p)
        peran = []
        for m, (v, f) in b.d.items():
            o = jadi_mesh("k%04d__%s" % (idx, m), v, f, col)
            tri += sum(len(p.vertices) - 2 for p in o.data.polygons)
            o["kunci"] = key
            objs.append((idx, o))
            peran.append(m)
        buang_kembar([o.data for _, o in objs[-len(peran):]])
        hasil[key] = {"i": idx, "bahan": peran}
    for o in col.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=argv[1], export_format="GLB", use_selection=True, export_apply=True, export_materials="NONE",
                              export_texcoords=True, export_tangents=True, export_yup=True)
    json.dump(hasil, open(argv[2], "w", encoding="utf-8"), indent=0)
    if len(argv) > 3:           # berkas sumber: semua model dijejer supaya bisa dibuka dan diperiksa
        for idx, o in objs:
            o.location = ((idx % 24) * 4.0, -(idx // 24) * 4.0, 0)
            o.name = o["kunci"].split("|")[0] + "_" + o.name
        bpy.ops.wm.save_as_mainfile(filepath=argv[3])
    print("KULIT %d model, %d mesh, %d segitiga" % (len(hasil), len(objs), tri))


main()
