"""Pahat prosedural: tiap bagian tubuh = beberapa lapis medan jarak (SDF) di kisi voxel, lalu dijadikan mesh lewat OpenVDB.
Koordinat seperti di game: Y ke atas, depan ke -Z, meter, dihitung dari lantai (y = 0)."""
import numpy as np
import openvdb

JAUH = 1e3
f32 = np.float32


def V(*a):
    return np.array(a if len(a) > 1 else a[0], dtype=np.float64)


def satuan(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def basis(maju, atas=(0, 1, 0)):
    """kolom: samping, atas, maju"""
    f = satuan(maju)
    s = np.cross(atas, f)
    if np.linalg.norm(s) < 1e-4:
        s = np.cross((0, 0, 1), f)
    s = satuan(s)
    return np.stack([s, np.cross(f, s), f], 1)


def putar(x=0, y=0, z=0):
    x, y, z = np.radians([x, y, z])
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return (np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
            @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]))


def lengkung(pts, n=8, jari=None):
    """Catmull-Rom lewat titik-titik; jari-jari ikut diinterpolasi"""
    p = [np.asarray(q, float) for q in pts]
    r = list(jari) if jari is not None else [0] * len(p)
    out, rr = [], []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for k in range(n):
            t = k / n
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
            rr.append(r[i] + (r[i + 1] - r[i]) * t)
    out.append(p[-1])
    rr.append(r[-1])
    return np.array(out), np.array(rr)


# ---------------------------------------------------------------- derau
_T = np.random.default_rng(7).random((64, 64, 64)).astype(f32)


def derau(P, skala, benih=0):
    """derau nilai 0..1 pada titik (x, y, z) datar"""
    q = [np.asarray(P[i], f32) * (skala if np.isscalar(skala) else skala[i]) + 17.3 * benih + 5.1 * i for i in range(3)]
    i0 = [np.floor(c) for c in q]
    t = [c - i for c, i in zip(q, i0)]
    t = [c * c * c * (c * (c * 6 - 15) + 10) for c in t]
    a = [i.astype(np.int32) & 63 for i in i0]
    b = [(i + 1) & 63 for i in a]
    x0 = _T[a[0], a[1], a[2]] * (1 - t[0]) + _T[b[0], a[1], a[2]] * t[0]
    x1 = _T[a[0], b[1], a[2]] * (1 - t[0]) + _T[b[0], b[1], a[2]] * t[0]
    x2 = _T[a[0], a[1], b[2]] * (1 - t[0]) + _T[b[0], a[1], b[2]] * t[0]
    x3 = _T[a[0], b[1], b[2]] * (1 - t[0]) + _T[b[0], b[1], b[2]] * t[0]
    return (x0 * (1 - t[1]) + x1 * t[1]) * (1 - t[2]) + (x2 * (1 - t[1]) + x3 * t[1]) * t[2]


def fbm(P, skala, okt=4, benih=0, redam=0.5):
    s, a, tot = 0, 1.0, 0
    for o in range(okt):
        k = 2.03 ** o
        s = s + a * derau(P, skala * k if np.isscalar(skala) else [c * k for c in skala], benih + o)
        tot += a
        a *= redam
    return s / tot


def punggung(P, skala, okt=3, benih=0):
    """derau berpunggung tajam 0..1 (lipatan, urat)"""
    s, a, tot = 0, 1.0, 0
    for o in range(okt):
        k = 2.03 ** o
        d = derau(P, skala * k if np.isscalar(skala) else [c * k for c in skala], benih + o)
        s = s + a * (1 - np.abs(2 * d - 1)) ** 2
        tot += a
        a *= 0.5
    return s / tot


def halus(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


# ---------------------------------------------------------------- lapis
class Medan:
    """satu lapis berbahan satu. ukur=True: hanya mencatat kotak batas."""

    def __init__(self, pb, bahan, k=0.0):
        self.pb, self.bahan, self.k, self.m = pb, bahan, k, None
        self.D = None if pb.ukur else np.full(pb.dim, JAUH, f32)

    # --- dasar
    def _kotak(self, lo, hi, pad):
        pb = self.pb
        a = np.maximum(np.floor((np.asarray(lo) - pad - pb.lo) / pb.h).astype(int), 0)
        b = np.minimum(np.ceil((np.asarray(hi) + pad - pb.lo) / pb.h).astype(int) + 1, pb.dim)
        if (b - a <= 1).any():
            return None, None
        sl = tuple(slice(i, j) for i, j in zip(a, b))
        x = [pb.sumbu[i][sl[i]] for i in range(3)]
        return sl, (x[0][:, None, None], x[1][None, :, None], x[2][None, None, :])

    def pakai(self, fn, lo, hi, k=None, op="+"):
        k = self.k if k is None else k
        lo, hi = np.minimum(lo, hi), np.maximum(lo, hi)
        if self.pb.ukur:
            if op == "+":
                self.pb.catat(lo, hi)
            return self
        sl, P = self._kotak(lo, hi, max(k * 1.05, self.pb.pita) + self.pb.h * 2)
        if sl is None:
            return self
        d = fn(P).astype(f32)
        A = self.D[sl]
        if op == "+":
            self.D[sl] = smin(A, d, k)
        elif op == "-":
            self.D[sl] = -smin(-A, d, k)
        return self

    def rc(self, a, b, ra, rb=None, k=None, op="+", pipih=None):
        """kapsul mengerucut; pipih=(arah, faktor) memipihkan penampang"""
        a, b = V(a), V(b)
        rb = ra if rb is None else rb
        r = max(ra, rb)
        ab = b - a
        L = max(ab @ ab, 1e-12)

        def f(P):
            q = [P[i] - a[i] for i in range(3)]
            t = np.clip((q[0] * ab[0] + q[1] * ab[1] + q[2] * ab[2]) / L, 0, 1)
            v = [q[i] - t * ab[i] for i in range(3)]
            if pipih is None:
                return np.sqrt(v[0] ** 2 + v[1] ** 2 + v[2] ** 2) - (ra + (rb - ra) * t)
            n = satuan(pipih[0])
            s = v[0] * n[0] + v[1] * n[1] + v[2] * n[2]
            c = pipih[1]
            tot = v[0] ** 2 + v[1] ** 2 + v[2] ** 2
            return (np.sqrt(np.maximum(tot - s * s, 0) + (s / c) ** 2) - (ra + (rb - ra) * t)) * min(1, c + 0.25)
        return self.pakai(f, np.minimum(a, b) - r, np.maximum(a, b) + r, k, op)

    def rantai(self, pts, jari, k=None, op="+", n=6, pipih=None):
        """batang melengkung halus lewat titik-titik"""
        p, r = lengkung(pts, n, jari)
        kk = self.k if k is None else k
        for i in range(len(p) - 1):
            # ruas pertama menyatu halus dengan tubuh, ruas lain menyambung ruas sebelumnya
            self.rc(p[i], p[i + 1], r[i], r[i + 1], kk if i < 2 else min(kk, r[i] * 0.5), op, pipih)
        return self

    def el(self, c, r, R=None, k=None, op="+"):
        c, r = V(c), V(r)
        R = np.eye(3) if R is None else R
        ext = np.sqrt((R ** 2) @ (r ** 2))

        def f(P):
            q = [P[i] - c[i] for i in range(3)]
            l = [q[0] * R[0, j] + q[1] * R[1, j] + q[2] * R[2, j] for j in range(3)]
            k0 = np.sqrt(sum((l[j] / r[j]) ** 2 for j in range(3)))
            k1 = np.sqrt(sum((l[j] / r[j] ** 2) ** 2 for j in range(3)))
            return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
        return self.pakai(f, c - ext, c + ext, k, op)

    def kt(self, c, s, r=0.005, R=None, k=None, op="+"):
        """kotak bersudut bulat; s = ukuran penuh"""
        c, hs = V(c), V(s) / 2
        R = np.eye(3) if R is None else R
        ext = np.abs(R) @ hs

        def f(P):
            q = [P[i] - c[i] for i in range(3)]
            l = [np.abs(q[0] * R[0, j] + q[1] * R[1, j] + q[2] * R[2, j]) - hs[j] + r for j in range(3)]
            return (np.sqrt(np.maximum(l[0], 0) ** 2 + np.maximum(l[1], 0) ** 2 + np.maximum(l[2], 0) ** 2)
                    + np.minimum(np.maximum(l[0], np.maximum(l[1], l[2])), 0) - r)
        return self.pakai(f, c - ext, c + ext, k, op)

    def sl(self, a, b, ra, rb=None, r=0.003, k=None, op="+"):
        """tabung berujung datar"""
        a, b = V(a), V(b)
        rb = ra if rb is None else rb
        ax = satuan(b - a)
        L = np.linalg.norm(b - a)
        R = max(ra, rb)

        def f(P):
            q = [P[i] - a[i] for i in range(3)]
            t = q[0] * ax[0] + q[1] * ax[1] + q[2] * ax[2]
            rad = np.sqrt(np.maximum(q[0] ** 2 + q[1] ** 2 + q[2] ** 2 - t * t, 0))
            dx = rad - (ra + (rb - ra) * np.clip(t / L, 0, 1)) + r
            dy = np.abs(t - L / 2) - L / 2 + r
            return np.sqrt(np.maximum(dx, 0) ** 2 + np.maximum(dy, 0) ** 2) + np.minimum(np.maximum(dx, dy), 0) - r
        return self.pakai(f, np.minimum(a, b) - R, np.maximum(a, b) + R, k, op)

    def tr(self, c, ax, R, r, k=None, op="+"):
        """cincin"""
        c, ax = V(c), satuan(ax)

        def f(P):
            q = [P[i] - c[i] for i in range(3)]
            t = q[0] * ax[0] + q[1] * ax[1] + q[2] * ax[2]
            rad = np.sqrt(np.maximum(q[0] ** 2 + q[1] ** 2 + q[2] ** 2 - t * t, 0))
            return np.sqrt((rad - R) ** 2 + t * t) - r
        return self.pakai(f, c - R - r, c + R + r, k, op)

    def otot(self, a, b, r, k=None, puncak=0.45, op="+"):
        """gumpal otot: menebal di tengah"""
        a, b = V(a), V(b)
        m = a + (b - a) * puncak
        self.rc(a, m, r * 0.35, r, k, op)
        return self.rc(m, b, r, r * 0.3, k, op)

    # --- ubahan pada pita dekat permukaan
    def _pita(self, lebar):
        idx = np.nonzero(np.abs(self.D) < lebar)
        s = self.pb.sumbu
        return idx, (s[0][idx[0]], s[1][idx[1]], s[2][idx[2]])

    def riak(self, fn, lebar=None, detail=True):
        """geser permukaan: D -= fn(P) (positif = menonjol). detail=True hanya pada versi tinggi"""
        if self.pb.ukur or (detail and not self.pb.det):
            return self
        idx, P = self._pita(lebar or self.pb.pita)
        self.D[idx] -= np.asarray(fn(P), f32)
        return self

    def potong(self, fn, lebar=None, k=0.0):
        """sisakan hanya daerah fn(P) < 0"""
        if self.pb.ukur:
            return self
        idx, P = self._pita(lebar or 0.5)
        d = np.asarray(fn(P), f32)
        self.D[idx] = -smin(-self.D[idx], -d, k)
        return self

    def salin(self, G, tebal, daerah=None, k=0.0):
        """lapis baru mengikuti permukaan G setebal `tebal`, hanya di daerah(P) < 0"""
        if self.pb.ukur:
            return self
        d = G.D - f32(tebal)
        if daerah is not None:
            idx = np.nonzero(d < self.pb.pita)
            s = self.pb.sumbu
            P = (s[0][idx[0]], s[1][idx[1]], s[2][idx[2]])
            d[idx] = np.maximum(d[idx], np.asarray(daerah(P), f32))
        self.D = smin(self.D, d, k)
        return self

    def tanda(self, fn):
        """nilai m per titik, dipakai bahan (ujung karang, lebam, noda)"""
        self.m = fn
        return self


class Pembangun:
    def __init__(self, h, det, ukur, lo=None, hi=None, pita=0.03):
        self.h, self.det, self.ukur, self.pita = h, det, ukur, pita
        self.lapisan = []
        if ukur:
            self.lo, self.hi = np.full(3, 1e9), np.full(3, -1e9)
        else:
            pad = pita + h * 3
            self.lo = np.asarray(lo) - pad
            self.dim = np.ceil((np.asarray(hi) + pad - self.lo) / h).astype(int) + 1
            self.sumbu = [(self.lo[i] + np.arange(self.dim[i]) * h).astype(f32) for i in range(3)]

    def catat(self, lo, hi):
        self.lo, self.hi = np.minimum(self.lo, lo), np.maximum(self.hi, hi)

    def lapis(self, bahan, k=0.0):
        m = Medan(self, bahan, k)
        self.lapisan.append(m)
        return m

    def bantu(self, k=0.0):
        """medan bantu yang tidak ikut dijadikan mesh"""
        return Medan(self, None, k)


def pahat(fn, h, det, pita=0.03):
    u = Pembangun(h, det, True, pita=pita)
    fn(u)
    p = Pembangun(h, det, False, u.lo, u.hi, pita)
    fn(p)
    return p


def jadi_mesh(D, p):
    D = np.clip(D, -p.h * 4, p.h * 4).astype(f32)
    # tepi kisi selalu di luar supaya mesh tertutup
    for ax in range(3):
        s = [slice(None)] * 3
        for i in (0, -1):
            s[ax] = i
            D[tuple(s)] = p.h * 4
    if D.min() >= 0:
        return np.zeros((0, 3)), np.zeros((0, 4), int)
    g = openvdb.FloatGrid(p.h * 4)
    g.copyFromArray(D)
    v, q = g.convertToQuads(isovalue=0.0)
    return v * p.h + p.lo, q
