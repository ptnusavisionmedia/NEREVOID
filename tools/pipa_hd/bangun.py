"""Membuat seluruh model pipa dari jaringan.py.
blender -b --factory-startup -P tools/pipa_hd/bangun.py -- <folder glb> <manifes.json> [berkas.blend] [folder tekstur]
Mesh bernama <ruas>_<bagian>__<bahan>; koordinat = koordinat dunia Godot, kecuali modul dinding (asal di muka dinding)."""
import bpy, sys, os, math, json, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jaringan as J
from mathutils import Vector as V, Matrix

ARG = sys.argv[sys.argv.index("--") + 1:]
TAU = math.tau
UP = V((0, 1, 0))
EMB = 0.005            # kedalaman tanam pelat/pipa ke dalam permukaan
RUAS_MAKS = 4.0        # jarak sambungan terjauh (juga batas ukuran mesh untuk pembagian lampu)
kotak = {}             # berkas -> {nama mesh: [verts, faces, uvs]}
manifes = {"ruas": [], "duct": []}


def seg_r(r):
    return 10 if r < 0.035 else 12 if r < 0.07 else 16 if r < 0.1 else 20 if r < 0.15 else 24 if r < 0.35 else 32


def tegak(d):
    """vektor satuan tegak lurus d (sedapat mungkin mengarah ke atas, agar jahitan UV di sisi atas)"""
    a = UP if abs(d.y) < 0.9 else V((0, 0, -1))
    return (a - d * a.dot(d)).normalized()


class Isi:
    def __init__(self, berkas, nama):
        self.b = kotak.setdefault(berkas, {})
        self.nama = nama
        self.k = 0
        self.rng = random.Random(nama + berkas[3:])

    def wadah(self, bahan):
        return self.b.setdefault("%s_%02d__%s" % (self.nama, self.k, bahan), [[], [], []])

    def grid(self, bahan, baris, uv, tutup=True, balik=False):
        """baris = daftar cincin titik (jumlah sama); muka menghadap keluar bila cincin berlawanan jarum jam dilihat dari depan arah baris"""
        vs, fs, us = self.wadah(bahan)
        o, n = len(vs), len(baris[0])
        for b in baris:
            vs.extend(b)
        m = n if tutup else n - 1
        for i in range(len(baris) - 1):
            for j in range(m):
                a, b, c, d = o + i * n + j, o + i * n + (j + 1) % n, o + (i + 1) * n + (j + 1) % n, o + (i + 1) * n + j
                q = [(a, i, j), (b, i, j + 1), (c, i + 1, j + 1), (d, i + 1, j)]
                if balik:
                    q.reverse()
                fs.append([x[0] for x in q])
                us.append([uv(x[1], x[2]) for x in q])

    def cakram(self, bahan, p, d, r, seg, ref=None, rot=0.0):
        """cakram menghadap d"""
        vs, fs, us = self.wadah(bahan)
        u = ref or tegak(d); w = d.cross(u)
        o = len(vs)
        tt = [(math.cos(j * TAU / seg + rot) * r, math.sin(j * TAU / seg + rot) * r) for j in range(seg)]
        vs.extend(p + u * a + w * b for a, b in tt)
        fs.append([o + j for j in range(seg)])
        us.append([(a, b) for a, b in tt])

    def putar(self, bahan, p, d, profil, seg, rot=0.0, u=None):
        """benda putar sepanjang d; profil = [(jarak, radius)...]; tiap pita terpisah agar tepinya tajam. radius 0 = tutup"""
        u = u or tegak(d); w = d.cross(u)
        arah = [u * math.cos(j * TAU / seg + rot) + w * math.sin(j * TAU / seg + rot) for j in range(seg)]
        s = 0.0
        for (t0, r0), (t1, r1) in zip(profil, profil[1:]):
            l = math.hypot(t1 - t0, r1 - r0)
            if l < 1e-6:
                continue
            if r1 == 0 or r0 == 0:
                self.cakram(bahan, p + d * t0, d if r1 == 0 else -d, max(r0, r1), seg, u if r1 == 0 else None, rot)
                continue
            kel = max(r0, r1) * TAU
            s0 = s
            self.grid(bahan, [[p + d * t0 + a * r0 for a in arah], [p + d * t1 + a * r1 for a in arah]],
                      lambda i, j, s0=s0, l=l, kel=kel: (j / seg * kel, s0 + i * l))
            s += l

    def balok(self, bahan, c, sx, sy, sz, ax=V((1, 0, 0)), ay=UP):
        az = ax.cross(ay)
        vs, fs, us = self.wadah(bahan)
        for n, a, b, hn, ha, hb in ((ax, ay, az, sx, sy, sz), (-ax, az, ay, sx, sz, sy), (ay, az, ax, sy, sz, sx),
                                    (-ay, ax, az, sy, sx, sz), (az, ax, ay, sz, sx, sy), (-az, ay, ax, sz, sy, sx)):
            o = len(vs); p = c + n * (hn / 2)
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                vs.append(p + a * (x * ha / 2) + b * (y * hb / 2))
            fs.append([o, o + 1, o + 2, o + 3])
            us.append([(-ha / 2, -hb / 2), (ha / 2, -hb / 2), (ha / 2, hb / 2), (-ha / 2, hb / 2)])

    def baut(self, p, d, r):
        self.putar("galvanis", p - d * 0.002, d, [(0, r), (0.002 + r * 1.1, r), (0.002 + r * 1.1, 0)], 6)

    def tabung(self, bahan, pts, r, seg, v0=0.0, r1=None, ref=None, tepi=None):
        """tabung mulus melalui pts (kerangka diangkut sejajar). kembali: panjang, kerangka akhir"""
        tan = []
        for i in range(len(pts)):
            a = pts[max(0, i - 1)]; b = pts[min(len(pts) - 1, i + 1)]
            tan.append((b - a).normalized())
        if tepi:                 # garis singgung tepat di kedua ujung busur
            tan[0], tan[-1] = tepi
        u = ref if ref is not None else tegak(tan[0])
        baris, sv, s = [], [], v0
        ulang = max(1, round(TAU * r)) if r > 0.09 else TAU * r
        for i, p in enumerate(pts):
            t = tan[i]
            if i:
                q = tan[i - 1].rotation_difference(t)
                u = q @ u
                s += (p - pts[i - 1]).length
            u = (u - t * u.dot(t)).normalized()
            w = t.cross(u)
            rr = r if r1 is None else r + (r1 - r) * i / (len(pts) - 1)
            baris.append([p + (u * math.cos(j * TAU / seg) + w * math.sin(j * TAU / seg)) * rr for j in range(seg)])
            sv.append(s)
        self.grid(bahan, baris, lambda i, j: (j / seg * ulang, sv[i]))
        return s, u

    # ------------------------------------------------------------ sambungan
    def las(self, bahan, p, d, r):
        self.putar(bahan, p - d * 0.007, d, [(0, r - 0.002), (0.003, r + 0.0045), (0.011, r + 0.0045), (0.014, r - 0.002)], seg_r(r))

    def flensa(self, bahan, p, d, r, rf, n=None, leher=True):
        """satu flensa; muka rapat di p, badan ke arah d (menjauhi pasangannya)"""
        t = 0.016 + rf * 0.05
        s = max(seg_r(rf), 20)
        pr = [(0, 0.001), (0, rf), (t, rf), (t, r + 0.02 + r * 0.06)]
        if leher:
            pr += [(t + 0.03 + r * 0.14, r + 0.001)]
        self.putar(bahan, p, d, pr, s)
        n = n or (6 if rf < 0.12 else 8 if rf < 0.35 else 12 if rf < 0.6 else 16)
        u = tegak(d); w = d.cross(u)
        rb = (rf + r + 0.02) / 2 if rf - r > 0.05 else r + (rf - r) * 0.6
        for j in range(n):
            a = (j + 0.5) * TAU / n
            self.baut(p + d * t + (u * math.cos(a) + w * math.sin(a)) * rb, d, min(0.022, max(0.006, (rf - r) * 0.17)))
        return t

    def pasangan(self, bahan, p, d, r):
        """sambungan antar batang: flensa ganda berbaut + gasket untuk pipa besar, soket berulir untuk pipa kecil"""
        if r >= 0.1:
            rf = r * 1.18 + 0.065
            self.putar("hitam", p - d * 0.003, d, [(0, rf - 0.012), (0.006, rf - 0.012)], max(20, seg_r(rf)))
            self.flensa(bahan, p + d * 0.003, d, r, rf)
            self.flensa(bahan, p - d * 0.003, -d, r, rf)
        else:
            h = 0.03 + r * 0.45
            self.putar("besi", p - d * h, d, [(0, r - 0.001), (0, r + 0.012), (h * 0.3, r + 0.017), (h * 1.7, r + 0.017), (h * 2, r + 0.012), (h * 2, r - 0.001)], seg_r(r))

    def kerah(self, p, d, r, lebar=None, bahan="besi"):
        """kerah tembus dinding: p = titik di muka dinding, d = arah ke dalam ruangan. pelat berbaut + selongsong + sil karet"""
        lb = lebar if lebar else 0.055 + r * 0.22
        rp = r + lb
        s = max(20, seg_r(r))
        self.putar(bahan, p - d * EMB, d, [(0, rp), (EMB + 0.016, rp), (EMB + 0.022, rp - 0.006), (EMB + 0.022, r + 0.02 + r * 0.05)], s)
        rs = r + 0.02 + r * 0.05 if lb > 0.045 else r + 0.012
        h = 0.045 + r * 0.12
        self.putar(bahan, p, d, [(0.02, rs), (h, rs)], s)
        self.putar("hitam", p, d, [(h, rs), (h + 0.004, rs - 0.004), (h + 0.01, r - 0.001)], s)
        n = 4 if r < 0.06 else 6 if r < 0.1 else 8 if r < 0.35 else 14
        u = tegak(d); w = d.cross(u)
        for j in range(n):
            a = (j + 0.5) * TAU / n
            self.baut(p + d * 0.022 + (u * math.cos(a) + w * math.sin(a)) * ((rs + rp) / 2 + 0.002), d, min(0.02, max(0.005, (rp - rs) * 0.22)))
        return h

    def klem(self, p, d, r, sisi, bahan="besi"):
        """gelang klem dua belah berbaut; sisi = arah kuping"""
        b = 0.02 + r * 0.12
        self.putar(bahan, p - d * b, d, [(0, r - 0.001), (0, r + 0.008), (2 * b, r + 0.008), (2 * b, r - 0.001)], seg_r(r))
        for s in (-1, 1):
            c = p + sisi * (s * (r + 0.02))
            self.balok(bahan, c, 0.034, 2 * b, 0.022, sisi, d)
            nn = sisi.cross(d)
            self.baut(c + nn * 0.011 + sisi * (s * 0.004), nn, 0.007)
            self.baut(c - nn * 0.011 + sisi * (s * 0.004), -nn, 0.007)
        return b

    def gantung(self, p, d, r, atas):
        """klem + batang ulir + pelat di plafon"""
        sisi = d.cross(UP).normalized()
        self.klem(p, d, r, sisi)
        y0 = p.y + r + 0.006
        self.balok("besi", V((p.x, y0 + 0.014, p.z)), 0.05, 0.03, 0.04, d, UP)
        self.putar("galvanis", V((p.x, y0, p.z)), UP, [(0, 0.009), (atas - y0 - 0.008, 0.009)], 8)
        self.pelat(V((p.x, atas, p.z)), -UP, 0.12, 0.12)
        return V((p.x, atas, p.z))

    def pelat(self, p, d, a, b, ref=None):
        """pelat landasan berbaut, tertanam EMB; d = keluar dari permukaan"""
        u = ref or tegak(d); w = d.cross(u)
        self.balok("besi", p + d * (0.012 - EMB) / 2, 0.012 + EMB, a, b, d, u)
        for i in (-1, 1):
            for j in (-1, 1):
                self.baut(p + d * 0.012 + u * (i * (a / 2 - 0.018)) + w * (j * (b / 2 - 0.018)), d, 0.008)

    def konsol(self, p, d, r, n, jarak):
        """klem + lengan ke dinding. n = arah menuju dinding, jarak = sumbu pipa ke muka dinding"""
        sisi = d.cross(n).normalized()
        self.klem(p, d, r, sisi)
        l = jarak - r - 0.004
        self.balok("besi", p + n * (r + 0.004 + (l - 0.006) / 2), l - 0.006, 0.04 + r * 0.1, 0.03, n, d)
        self.pelat(p + n * jarak, -n, 0.12 + r * 0.3, 0.12 + r * 0.3, d)
        return p + n * jarak

    def pelana(self, bahan, p, d, rb, R, sumbu):
        """las pelana cabang beradius rb pada pipa beradius R bersumbu `sumbu` di titik p, cabang ke arah d"""
        w = d.cross(sumbu).normalized(); u = w.cross(d).normalized()
        s = seg_r(rb) + 4
        inti = []
        for j in range(s):
            a = j * TAU / s
            o = u * math.cos(a) + w * math.sin(a)
            x = math.sin(a) * rb
            inti.append((p + o * rb + d * math.sqrt(max(0.0, R * R - x * x)), o))
        baris = []
        for k in range(6):
            b = k * TAU / 6
            baris.append([c + o * (math.cos(b) * (0.008 + rb * 0.03)) + d * (math.sin(b) * (0.008 + rb * 0.03)) for c, o in inti])
        baris.append(baris[0])
        self.grid(bahan, baris, lambda i, j: (j / s * rb * TAU, i * 0.01), balik=True)

    def sobek(self, bahan, p, d, r, seed, L=0.34):
        """ujung pipa pecah: dinding berketebalan, bibir bergerigi melengkung keluar, bagian dalam berkarat"""
        g = random.Random(seed)
        n = 36
        u = tegak(d); w = d.cross(u)
        gig = [0.55 + 0.45 * abs(math.sin(j * 5 * math.pi / n + g.random() * 0.25)) * g.uniform(0.75, 1.0) for j in range(n)]
        lipat = [g.uniform(0.0, 0.10) + (0.20 if math.sin(j * TAU / n * 2.5 + 1.0) > 0.55 else 0.0) for j in range(n)]
        lipat = [(lipat[j - 1] + 2 * lipat[j] + lipat[(j + 1) % n]) / 4 for j in range(n)]
        t_ = 0.007
        def kulit(dr, m=7):
            brs = []
            for i in range(m + 1):
                f = i / m
                b = []
                for j in range(n):
                    a = j * TAU / n
                    o = u * math.cos(a) + w * math.sin(a)
                    penyok = -0.10 * r * math.exp(-((math.sin((a - 2.2) / 2)) ** 2) * 14) * f
                    b.append(p + d * (L * f * gig[j]) + o * (r + dr + penyok + lipat[j] * r * 2.2 * f ** 3))
                brs.append(b)
            return brs
        lu, da = kulit(0), kulit(-t_)
        kel = TAU * r
        self.grid(bahan, lu[:6], lambda i, j: (j / n * kel, i * 0.05))
        self.grid("karat", lu[5:], lambda i, j: (j / n * kel, 0.25 + i * 0.05))
        self.grid("karat", da, lambda i, j: (j / n * kel, i * 0.05), balik=True)
        self.grid("karat", [lu[-1], da[-1]], lambda i, j: (j / n * kel, i * t_))
        # bagian dalam diteruskan ke belakang dan ditutup gelap
        ring = lambda s: [p + d * s + (u * math.cos(j * TAU / n) + w * math.sin(j * TAU / n)) * (r - t_) for j in range(n)]
        self.grid("karat", [ring(-0.2), da[0]], lambda i, j: (j / n * kel, i * 0.2), balik=True)
        self.cakram("hitam", p - d * 0.2, d, r - t_, n)

    def tetes(self, p, r):
        self.putar("tetes", p, V((0, -1, 0)), [(0, 0.0), (0.0, r * 0.25), (r * 1.4, r * 0.4), (r * 2.4, r * 0.95), (r * 3.0, r), (r * 3.7, r * 0.7), (r * 4.0, r * 0.25), (r * 4.0, 0)], 10)


# ---------------------------------------------------------------- jalur
def fillet(titik, R):
    """potong sudut menjadi elemen ('L', a, b) dan ('B', [titik busur])"""
    P = [V(t) for t in titik]
    el, kini = [], P[0]
    for i in range(1, len(P) - 1):
        d0, d1 = (P[i] - P[i - 1]).normalized(), (P[i + 1] - P[i]).normalized()
        sud = d0.angle(d1)
        batas = min((P[i] - P[i - 1]).length * (1.0 if i == 1 else 0.5), (P[i + 1] - P[i]).length * (1.0 if i == len(P) - 2 else 0.5)) - 0.002
        t = min(R * math.tan(sud / 2), batas)
        rr = t / math.tan(sud / 2)
        a, b = P[i] - d0 * t, P[i] + d1 * t
        n = (d1 - d0 * d0.dot(d1)).normalized()
        c = a + n * rr
        k = max(2, math.ceil(sud / math.radians(11.25)))
        busur = [c + (-n * math.cos(sud * j / k) + d0 * math.sin(sud * j / k)) * rr for j in range(k + 1)]
        if (a - kini).length > 0.004:
            el.append(("L", kini, a))
        else:
            busur[0] = kini
        el.append(("B", busur, d0, d1))
        kini = b
    el.append(("L", kini, P[-1]))
    return el


class Isian:
    """posisi terpakai sepanjang satu batang lurus"""
    def __init__(s, L, awal, akhir):
        s.L, s.p = L, [(0.0, awal), (L, akhir)]

    def cari(s, x, w, boleh=None):
        for k in range(40):
            for t in (x + k * 0.05, x - k * 0.05):
                if 0 < t < s.L and all(abs(t - q) > w + h for q, h in s.p) and (boleh is None or boleh(t)):
                    s.p.append((t, w)); return t
        return None


def kena_rusuk(q, p, d):
    """rusuk dinding (lebar 0,28 m, tiap 4 m mulai 2 m dari sudut) tidak boleh ditimpa konsol"""
    x0, z0, wd, dp, yl, tg = J.RUANG[q["v"]][q["ruang"]]
    if abs(d.y) > 0.1:
        return False
    u, pj = (p.x - x0, wd) if abs(d.x) > 0.5 else (p.z - z0, dp)
    return pj > 6 and abs((u - 2.0 + 2.0) % 4.0 - 2.0) < 0.14 + 0.09 + q["r"] * 0.15


def bangun_ruas(q):
    v, rg = q["v"], q["ruang"]
    x0, z0, wd, dp, yl, tg = J.RUANG[v][rg]
    r, bh = q["r"], q["bahan"]
    m = Isi("%s_%s" % (v, rg), q["nama"])
    tekuk = q.get("tekuk", max(r * 2.5, 0.09))
    T = [V(t) for t in q["titik"]]
    dA, dB = (T[1] - T[0]).normalized(), (T[-1] - T[-2]).normalized()
    awal, akhir = q["awal"], q["akhir"]
    ujung, tumpu, label = [], [], []
    PERM = ("dinding", "lantai", "plafon", "kotak")
    PATAH = 0.30
    isi_awal = isi_akhir = 0.03
    pts = list(T)

    def pasang_ujung(jn, p, d, idx):
        """d = dari ujung ke arah badan pipa. kembali: (titik awal badan, panjang terpakai)"""
        tk = q.get("tusuk" if idx == 0 else "tusuk_akhir", 0.0)      # leher yang diteruskan ke dalam badan alat
        ujung.append({"jenis": jn if isinstance(jn, str) else jn[0], "p": list(p), "d": list(-d), "tusuk": tk})
        if tk:
            m.tabung(bh, [p, p - d * tk], r, seg_r(r))
        if jn == "kotak" and q.get("trapes"):          # kotak tembus bersama di dinding ujung, menutup lis atas
            sisi = V((0, 0, 1)) if abs(d.x) > 0.5 else V((1, 0, 0))
            c = p - sisi * q["trapes"][0] - d * (J.KOTAK / 2 + EMB / 2)
            s0, s1 = 0.082, q["trapes"][1] + 0.084
            ab, aa = yl + tg - 0.215, yl + tg + 2 * EMB
            m.balok("besi", V((c.x, (ab + aa) / 2, c.z)) + sisi * ((s0 + s1) / 2), J.KOTAK + EMB, aa - ab, s1 - s0, d if d.dot(V((1, 1, 1))) > 0 else -d, UP)
            for sx in (s0 + 0.016, s1 - 0.016):
                for yk in (ab + 0.016, yl + tg - 0.02):
                    b_ = p - sisi * q["trapes"][0] + sisi * sx
                    m.baut(V((b_.x, yk, b_.z)), d, 0.007)
        if jn in PERM:
            h = m.kerah(p, d, r, q.get("kerah"))
            return p - d * EMB, h + 0.03
        if jn == "patah":
            m.sobek(bh, p + d * PATAH, -d, r, q["nama"])
            m.las(bh, p + d * PATAH, d, r)
            return p + d * PATAH, 0.05
        if jn == "tutup":
            m.putar(bh, p, d, [(0, 0), (0, r * 0.6), (r * 0.25, r)], seg_r(r))
            return p + d * r * 0.25, 0.05
        if jn == "bebas":
            return p, 0.03
        if jn[0] == "mesin":
            t = m.flensa(bh, p, d, r, jn[1])
            return p, t + 0.05 + r * 0.14
        if jn[0] == "tee":
            R = jn[1]
            sb = q["tee_sumbu"][idx]
            m.pelana(bh, p, d, r, R, V(sb))
            return p + d * math.sqrt(max(0.0, R * R - r * r)) * 0.96, R + 0.05
    a0, isi_awal = pasang_ujung(awal, T[0], dA, 0)
    k_akhir_kotak = m.k
    pts[0] = a0
    # ujung akhir dibuat setelah badan (supaya masuk potongan mesh yang sama)
    L_tot = 0.0
    if akhir in PERM:
        pts[-1] = T[-1] + dB * EMB
    elif akhir == "patah":
        pts[-1] = T[-1] - dB * PATAH
    elif not isinstance(akhir, str) and akhir[0] == "tee":
        pts[-1] = T[-1] - dB * math.sqrt(max(0.0, akhir[1] ** 2 - r * r)) * 0.96
    kons = {"dinding": 0.08 + r * 0.12, "kotak": 0.08 + r * 0.12, "lantai": 0.08 + r * 0.12, "plafon": 0.08 + r * 0.12, "patah": 0.05, "bebas": 0.03, "tutup": 0.05}
    isi_akhir = kons[akhir] if isinstance(akhir, str) else (akhir[1] + 0.05 if akhir[0] == "tee" else 0.08 + r * 0.2)
    kc = q.get("kecil") or q.get("kecil_akhir")
    if kc:           # reduksi kerucut di ujung akhir
        r2, pj = kc
        e = pts[-1]; pts[-1] = e - dB * pj
        isi_akhir = 0.05
    el = fillet(pts, tekuk)
    seg = seg_r(r)
    s = m.rng.random()
    ref = None
    poli = []
    kuning = bh == "kuning"
    sumbu_ruang = V((x0 + wd / 2, yl + tg / 2, z0 + dp / 2))
    for i, e in enumerate(el):
        if e[0] == "B":
            s, ref = m.tabung(bh, e[1], r, seg, s, ref=ref, tepi=(e[2], e[3]))
            for ps, pt in ((e[1][0], e[2]), (e[1][-1], e[3])):
                if r > 0.02:
                    m.las(bh, ps, pt, r)
            poli += e[1]
            continue
        a, b = e[1], e[2]
        L = (b - a).length
        d = (b - a).normalized()
        poli += [a, b]
        slot = Isian(L, isi_awal if i == 0 else 0.03, isi_akhir if i == len(el) - 1 else 0.03)
        tetap = [abs((J.RUANG[v][rg][4] + y) - a.y) for y in q.get("flensa", [])]
        lewat = []
        for y, tb in q.get("lewat", []):
            if min(a.y, b.y) < y < max(a.y, b.y):
                for yy, dd in ((y, UP), (y - tb - 0.08, -UP)):       # muka atas pelat bordes dan sisi bawah bingkainya
                    pp = V((a.x, yy, a.z))
                    m.kerah(pp, dd, r, q.get("kerah"))
                    slot.p.append((abs(yy - a.y), 0.10))
                lewat.append([y - tb - 0.13, y + 0.05])
        for u0, u1 in q.get("lewat_x", []):        # menembus ambang tipis: kerah di kedua mukanya
            for xx, dd in ((u0, V((-1, 0, 0))), (u1, V((1, 0, 0)))):
                m.kerah(V((xx, a.y, a.z)), dd, r, q.get("kerah"))
            slot.p.append((abs((u0 + u1) / 2 - a.x), 0.15))
        # sambungan antar batang
        n = max(1, math.ceil(L / RUAS_MAKS))
        sam = sorted(tetap) if tetap else [x for x in (slot.cari(L * k / n, 0.05 + r * 0.25) for k in range(1, n)) if x]
        if tetap:
            slot.p += [(x, 0.05 + r * 0.25) for x in sam]
        batas = [0.0] + sam + [L]
        for k in range(len(batas) - 1):
            if k:
                m.k += 1
                m.pasangan(bh, a + d * batas[k], d, r)
            s, ref = m.tabung(bh, [a + d * batas[k], a + d * batas[k + 1]], r, seg, s, ref=ref)
            # penumpu
            pj = batas[k + 1] - batas[k]
            g = q.get("gantung", "otomatis")
            if g and pj > 0.7:
                nt = max(1, round(pj / 2.6))
                for t in range(nt):
                    x = slot.cari(batas[k] + pj * (t + 0.5) / nt, 0.05 + r * 0.12, lambda x_: not kena_rusuk(q, a + d * x_, d))
                    if x is None:
                        continue
                    p = a + d * x
                    datar = abs(d.y) < 0.1
                    dind = []
                    for nn, jr in ((V((-1, 0, 0)), p.x - x0), (V((1, 0, 0)), x0 + wd - p.x), (V((0, 0, -1)), p.z - z0), (V((0, 0, 1)), z0 + dp - p.z)):
                        if abs(nn.dot(d)) < 0.1:
                            dind.append((jr, nn))
                    jr, nn = min(dind, key=lambda c: c[0])
                    if q.get("tembok"):
                        nn = {"N": V((0, 0, -1)), "S": V((0, 0, 1)), "W": V((-1, 0, 0)), "E": V((1, 0, 0))}[q["tembok"]]
                        jr = next(c[0] for c in dind if c[1] == nn)
                    atas = yl + tg - p.y
                    if datar and (g == "plafon" or (g == "otomatis" and atas < 1.4)):
                        if r + 0.03 < atas:
                            tumpu.append([list(m.gantung(p, d, r, yl + tg)), list(p + UP * (r + 0.02))])
                    elif jr < 0.95 and jr > r + 0.015:
                        tumpu.append([list(m.konsol(p, d, r, nn, jr)), list(p + nn * (r + 0.02))])
            tr = q.get("trapes")
            if tr:
                nt = max(1, round(pj / 2.4))
                for t in range(nt):
                    x = slot.cari(batas[k] + pj * (t + 0.5) / nt, 0.05)
                    if x is None:
                        continue
                    p = a + d * x
                    atas = yl + tg
                    sisi = V((0, 0, 1)) if abs(d.x) > 0.5 else V((1, 0, 0))
                    o = p - sisi * (tr[0])       # titik di muka dinding
                    s0, s1 = tr[0] - tr[2] - 0.035, tr[1] + tr[3] + 0.035
                    yb = p.y - tr[2]
                    m.balok("galvanis", V((o.x, yb - 0.016, o.z)) + sisi * ((s0 + s1) / 2), s1 - s0, 0.032, 0.04, sisi, UP)
                    for sx in (s0 + 0.014, s1 - 0.014):
                        c = V((o.x, yb - 0.04, o.z)) + sisi * sx
                        tumpu.append([[c.x, atas, c.z], [c.x, c.y, c.z]])
                        m.putar("galvanis", c, UP, [(0, 0), (0, 0.007), (atas - c.y - 0.006, 0.007)], 6)
                        m.baut(V((c.x, yb, c.z)), UP, 0.011)
                        m.baut(V((c.x, yb - 0.032, c.z)), -UP, 0.011)
                        m.putar("besi", V((c.x, atas + EMB, c.z)), -UP, [(0, 0.03), (EMB + 0.012, 0.03), (EMB + 0.012, 0)], 10)
                    for sx, rr in ((tr[0], tr[2]), (tr[1], tr[3])):      # klem U
                        c = V((o.x, p.y, o.z)) + sisi * sx
                        m.putar("besi", c - d * 0.012, d, [(0, rr), (0, rr + 0.006), (0.024, rr + 0.006), (0.024, rr)], seg_r(rr))
                        if rr < tr[2]:        # ganjal di bawah pipa kecil
                            m.balok("besi", V((c.x, (yb + p.y - rr) / 2 + 0.001, c.z)), 0.05, p.y - rr - yb + 0.004, 0.036, sisi, UP)
            # pita dan tulisan P-03
            if kuning and pj > 1.3:
                nt = max(1, int(pj / 2.6))
                for t in range(nt):
                    x = slot.cari(batas[k] + pj * (t + 0.5) / nt, 0.30)
                    if x is None:
                        continue
                    p = a + d * x
                    for o in (-0.26, 0.26):
                        m.putar("hitam", p + d * (o - 0.03), d, [(0, r), (0, r + 0.003), (0.06, r + 0.003), (0.06, r)], seg)
                    if q.get("label", True):
                        k_ = sumbu_ruang - p
                        sisi = d.cross(UP) if abs(d.y) < 0.9 else (V((1, 0, 0)) if abs(k_.x) > abs(k_.z) else V((0, 0, 1)))
                        sisi = sisi.normalized()
                        if sisi.dot(k_) < 0:
                            sisi = -sisi
                        label.append({"p": list(p + sisi * (r + 0.006)), "n": list(sisi)})
    # ------------------------------------------------ ujung akhir dan tambahan
    if kc:
        e = pts[-1]
        m.las(bh, e, dB, r)
        m.tabung(bh, [e, e + dB * kc[1]], r, seg, s, r1=kc[0], ref=ref)
        m.las(bh, e + dB * kc[1], dB, kc[0])
        poli.append(e + dB * kc[1])
        ujung.append({"jenis": "bebas", "p": list(e + dB * kc[1]), "d": list(dB)})
    else:
        pasang_ujung(akhir, T[-1], -dB, 1)
    if q.get("las_ujung"):
        m.las(bh, T[-1], dB, r - 0.004)
        m.putar(bh, T[-1], dB, [(0, r), (0.012, r - 0.02)], seg)
    if q.get("las_tee"):
        p, d, rb = q["las_tee"]
        m.pelana(bh, V(p), V(d), rb, r, UP)
    if q.get("soket"):
        p = T[0]
        m.putar("besi", p, UP, [(0, r - 0.002), (0, q["soket"]), (0.1, q["soket"]), (0.1, r)], seg)
    if q.get("lubang"):       # tutup pemeriksaan pada pipa induk
        p = V((T[0].x, yl + q["lubang"], T[0].z))
        d = V((0, 0, 1)) if sumbu_ruang.z > p.z else V((0, 0, -1))
        m.k = 0
        m.pelana(bh, p, d, 0.19, r, UP)
        m.putar(bh, p, d, [(r * 0.9, 0.19), (r + 0.09, 0.19)], 24)
        m.flensa(bh, p + d * (r + 0.115), -d, 0.19, 0.27, 10, False)
        m.putar(bh, p + d * (r + 0.115), d, [(0, 0.27), (0.03, 0.27), (0.03, 0.12), (0.045, 0.1), (0.045, 0)], 24)
        for j in range(10):
            t = (j + 0.5) * TAU / 10
            u = tegak(d); w = d.cross(u)
            m.baut(p + d * (r + 0.145) + (u * math.cos(t) + w * math.sin(t)) * 0.235, d, 0.015)
        for s_ in (-1, 1):
            m.balok("besi", p + d * (r + 0.17) + V((1, 0, 0)) * (s_ * 0.07), 0.016, 0.016, 0.055, V((1, 0, 0)), UP)
        m.balok("besi", p + d * (r + 0.198), 0.156, 0.016, 0.016, V((1, 0, 0)), UP)
    if q.get("kaki"):
        if q["nama"] == "Masuk":       # dudukan pelana untuk pipa mendatar besar
            for x in (-24.0, -21.4):
                c = V((x, T[0].y, T[0].z))
                m.k += 1
                hh = c.y - r - yl
                m.balok("besi", V((x, yl + 0.012 - 0.0025, c.z)), 0.34, 0.029, 1.0)
                m.balok("besi", V((x, yl + (hh + 0.12) / 2 + 0.01, c.z)), 0.05, hh + 0.12, 0.84)
                for zz in (-0.36, 0.36):
                    m.balok("besi", V((x, yl + (hh + 0.12) / 2 + 0.01, c.z + zz)), 0.24, hh + 0.12, 0.03)
                m.putar("besi", c - V((0.09, 0, 0)), V((1, 0, 0)), [(0, r - 0.001), (0, r + 0.012), (0.18, r + 0.012), (0.18, r - 0.001)], seg)
                for zz in (-0.45, 0.45):
                    for xx in (-0.12, 0.12):
                        m.baut(V((x + xx, yl + 0.024, c.z + zz)), UP, 0.016)
        else:                          # tiang kecil di bawah siku katup
            p = V((T[2].x + tekuk * 0.29, 0, T[2].z))
            atas = T[2].y + tekuk * 0.29 - r
            m.putar("besi", V((p.x, yl + 0.055, p.z)), UP, [(0, 0.09), (0.02, 0.09), (0.02, 0.035), (atas - yl - 0.045, 0.035)], 14)
    if q.get("tetes"):
        p = T[0] + (T[1] - T[0]).normalized() * 0.06
        m.k = 0
        for dx, rr in ((0.02, 0.014), (0.07, 0.009)):
            m.tetes(V((p.x + dx, p.y - r * 0.86, p.z)), rr)
    manifes["ruas"].append(dict(v=v, ruang=rg, nama=q["nama"], bahan=bh, r=r, poli=[list(p) for p in poli], titik=[list(t) for t in T], ujung=ujung, tumpu=tumpu,
                                label=label, lewat_x=q.get("lewat_x", []), lewat=[[y - tb - 0.15, y + 0.06] for y, tb in q.get("lewat", [])], kecil=kc))


# ---------------------------------------------------------------- saluran udara persegi
def bangun_duct(q, no):
    m = Isi("%s_%s" % (q["v"], q["ruang"]), "Duct%d" % no)
    a, b = V(q["a"]), V(q["b"])
    x0, z0, wd, dp, yl, tg = J.RUANG[q["v"]][q["ruang"]]
    w, h = q["w"], q["h"]
    L = b.x - a.x
    X, Z = V((1, 0, 0)), V((0, 0, 1))
    n = max(1, math.ceil(L / 2.0))
    atas = yl + tg
    akhir_kisi = q["akhir"] == "kisi"

    def cincin(x, hh, ww, sx, bahan):
        """bingkai persegi (profil siku) mengelilingi saluran"""
        t = (hh - h) / 2
        for s in (-1, 1):
            m.balok(bahan, V((x, a.y + s * (h / 2 + t / 2 - 0.002), a.z)), sx, t + 0.004, ww)
            m.balok(bahan, V((x, a.y, a.z + s * (w / 2 + t / 2 - 0.002))), sx, h, t + 0.004)
    for i in range(n):
        m.k = i
        xa, xb = a.x + L * i / n, a.x + L * (i + 1) / n
        ea = EMB if i == 0 else 0.0
        eb = EMB if (i == n - 1 and not akhir_kisi) else 0.0
        vs, fs, us = m.wadah("galvanis")
        # empat panel, masing-masing dengan lipatan silang (puncak menonjol 8 mm) agar tidak tampak kotak polos
        for nn, tt, hn, ht in ((UP, Z, h, w), (-UP, -Z, h, w), (Z, -UP, w, h), (-Z, UP, w, h)):
            o = len(vs)
            c = V(((xa + xb) / 2, a.y, a.z)) + nn * (hn / 2)
            hl = (xb - xa) / 2
            q4 = [c - X * (hl + ea) - tt * (ht / 2), c + X * (hl + eb) - tt * (ht / 2), c + X * (hl + eb) + tt * (ht / 2), c - X * (hl + ea) + tt * (ht / 2)]
            vs.extend(q4 + [c + nn * 0.008])
            uv = [(-hl, -ht / 2), (hl, -ht / 2), (hl, ht / 2), (-hl, ht / 2), (0, 0)]
            for j in range(4):
                f = [j, (j + 1) % 4, 4]
                nf = (vs[o + f[1]] - vs[o + f[0]]).cross(vs[o + f[2]] - vs[o + f[0]])
                if nf.dot(nn) < 0:
                    f.reverse()
                fs.append([o + k for k in f]); us.append([uv[k] for k in f])
        if i:            # flensa sambungan ganda dengan baut sudut
            for s in (-1, 1):
                cincin(xa + s * 0.014, h + 0.07, w + 0.07, 0.024, "galvanis")
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for s in (-1, 1):
                        m.baut(V((xa + s * 0.026, a.y + sy * (h / 2 + 0.017), a.z + sz * (w / 2 + 0.017))), X * s, 0.008)
        # gantungan: rel C di bawah + dua batang ulir ke plafon
        xm = (xa + xb) / 2
        m.balok("galvanis", V((xm, a.y - h / 2 - 0.02, a.z)), 0.045, 0.034, w + 0.16)
        for s in (-1, 1):
            c = V((xm, a.y - h / 2 - 0.05, a.z + s * (w / 2 + 0.05)))
            m.putar("galvanis", c, UP, [(0, 0), (0, 0.007), (atas - c.y - 0.006, 0.007)], 6)
            m.baut(c + UP * 0.014, -UP, 0.012)
            m.putar("besi", V((c.x, atas + EMB, c.z)), -UP, [(0, 0.035), (EMB + 0.012, 0.035), (EMB + 0.012, 0)], 10)
        # kisi hembus pada sisi bawah, selang-seling
        if i % 3 == 1:
            kisi(m, V((xm + 0.52, a.y - h / 2 - 0.004, a.z)), -UP, X, 0.5, 0.3)
    # kerah dinding
    for x, d in ((a.x, 1), (b.x, -1)):
        if d < 0 and akhir_kisi:
            continue
        m.k = 0 if d > 0 else n - 1
        cincin(x + d * (0.02 - EMB) / 2, h + 0.15, min(w + 0.15, 2 * (min(a.z - z0, z0 + dp - a.z))) if False else w + 0.15, 0.02 + EMB, "besi")
        cincin(x + d * 0.045, h + 0.05, w + 0.05, 0.07, "besi")
        for sy in (-1, 1):
            for k in range(5):
                m.baut(V((x + d * 0.02, a.y + sy * (h / 2 + 0.052), a.z + (k - 2) * w / 4.4)), X * d, 0.011)
        for sz in (-1, 1):
            for k in range(3):
                m.baut(V((x + d * 0.02, a.y + (k - 1) * h / 2.6, a.z + sz * (w / 2 + 0.052))), X * d, 0.011)
    if akhir_kisi:       # ujung terbuka: kisi hembus besar
        m.k = n - 1
        cincin(b.x - 0.02, h + 0.09, w + 0.09, 0.05, "besi")
        m.balok("hitam", V((b.x - 0.06, a.y, a.z)), 0.01, h - 0.01, w - 0.01)
        for k in range(8):
            yk = a.y - h / 2 + h * (k + 0.5) / 8
            ax = (X * math.cos(0.6) - UP * math.sin(0.6)); ay = Z.cross(ax)
            m.balok("galvanis", V((b.x - 0.025, yk, a.z)), 0.055, 0.004, w, ax, ay)
    manifes["duct"].append(dict(v=q["v"], ruang=q["ruang"], a=list(a), b=list(b), w=w, h=h, akhir=q["akhir"]))


def kisi(m, p, d, u, a, b):
    w = d.cross(u)
    m.balok("hitam", p, 0.02, a - 0.02, b - 0.02, d, u)
    for s in (-1, 1):
        m.balok("besi", p + d * 0.012 + u * (s * (a / 2 - 0.012)), 0.024, 0.024, b, d, u)
        m.balok("besi", p + d * 0.012 + w * (s * (b / 2 - 0.012)), 0.024, a - 0.048, 0.024, d, u)
    for k in range(6):
        o = -b / 2 + 0.024 + (b - 0.048) * (k + 0.5) / 6
        ax = (d * math.cos(0.7) + w * math.sin(0.7)); ay = u
        m.balok("galvanis", p + d * 0.014 + w * o, 0.026, a - 0.05, 0.003, ax, ay)


# ---------------------------------------------------------------- modul dinding (asal = muka dinding, +Z ke dalam ruangan)
def modul():
    Z, X = V((0, 0, 1)), V((1, 0, 0))
    for h in J.TINGGI_DINDING:
        nm = "%d" % round(h * 10)
        # pipa tegak lantai-plafon, asal di tengah tinggi
        m = Isi("modul", "tegak" + nm)
        r, z = 0.045, 0.125
        n = max(1, math.ceil(h / RUAS_MAKS))
        lo, hi = -h / 2, h / 2
        s = 0.0; ref = None
        slot = Isian(h, 0.12, 0.12); slot.p.append((h / 2, 0.17))
        jt = [x for x in (slot.cari(h * (k / n) + 0.4, 0.08) for k in range(1, n)) if x]
        bt = [0.0] + sorted(jt) + [h]
        m.kerah(V((0, lo, z)), UP, r, 0.036)
        for k in range(len(bt) - 1):
            if k:
                m.pasangan("galvanis", V((0, lo + bt[k], z)), UP, r)
            a, b = lo + bt[k] - (EMB if k == 0 else 0), lo + bt[k + 1] + (EMB if k == len(bt) - 2 else 0)
            s, ref = m.tabung("galvanis", [V((0, a, z)), V((0, b, z))], r, 12, s, ref=ref)
        m.kerah(V((0, hi, z)), -UP, r, 0.036)
        for k in range(max(2, round(h / 1.6))):
            x = slot.cari(h * (k + 0.5) / max(2, round(h / 1.6)), 0.06)
            if x:
                m.konsol(V((0, lo + x, z)), UP, r, -Z, z)
        # katup bola berflensa kecil di tengah
        m.putar("besi", V((0, -0.1, z)), UP, [(0, r), (0, 0.075), (0.018, 0.075), (0.018, 0.055), (0.05, 0.068), (0.15, 0.068), (0.182, 0.055), (0.182, 0.075), (0.2, 0.075), (0.2, r)], 16)
        m.putar("besi", V((0, 0, z)), Z, [(0.05, 0.034), (0.085, 0.034), (0.085, 0.02), (0.1, 0.02), (0.1, 0)], 12)
        m.putar("galvanis", V((0, 0, z + 0.09)), Z, [(0, 0.008), (0.05, 0.008), (0.05, 0)], 8)
        cz = V((0, 0, z + 0.128))
        lk = [cz + V((math.cos(j * TAU / 20), math.sin(j * TAU / 20), 0)) * 0.085 for j in range(21)]
        m.tabung("kuning", lk[:-1] + [lk[0]], 0.009, 6)
        for j in range(3):
            a = j * TAU / 3 + 0.5
            o = V((math.cos(a), math.sin(a), 0))
            m.tabung("kuning", [cz, cz + o * 0.085], 0.006, 6)
        m.putar("besi", cz - Z * 0.012, Z, [(0, 0.018), (0.024, 0.018), (0.024, 0)], 6)
        # kotak sambung dengan konduit ke plafon; asal di 1,45 m dari lantai
        m = Isi("modul", "kotak" + nm)
        up = h - 1.45
        m.balok("besi", V((0, 0, 0.07 - EMB / 2)), 0.32, 0.42, 0.14 + EMB)
        m.balok("galvanis", V((0, -0.02, 0.146)), 0.284, 0.344, 0.012)
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.baut(V((sx * 0.128, -0.02 + sy * 0.158, 0.152)), Z, 0.007)
        m.balok("hitam", V((0.1, -0.02, 0.157)), 0.03, 0.06, 0.016)
        zz = 0.088
        kon = lambda p, d, rr: m.putar("besi", p, d, [(0, rr + 0.013), (0.016, rr + 0.013), (0.022, rr + 0.008), (0.03, rr + 0.008), (0.03, rr)], 10)
        kon(V((0, 0.209, zz)), UP, 0.02)
        m.tabung("galvanis", [V((0, 0.2, zz)), V((0, up + EMB, zz))], 0.02, 10)
        m.kerah(V((0, up, zz)), -UP, 0.02, 0.022)
        nk = max(1, round((up - 0.3) / 0.9))
        for k in range(nk):
            y = 0.3 + (up - 0.45) * (k + 0.5) / nk
            m.konsol(V((0, y, zz)), UP, 0.02, -Z, zz)
        # konduit bawah melengkung masuk dinding
        kon(V((0.1, -0.209, zz)), -UP, 0.016)
        ps = [V((0.1, -0.2, zz)), V((0.1, -0.4, zz)), V((0.1, -0.4, -EMB))]
        el = fillet(ps, 0.055)
        jl = []
        for e in el:
            jl += [p for p in (e[1] if e[0] == "B" else [e[1], e[2]]) if not jl or (p - jl[-1]).length > 1e-4]
        m.tabung("galvanis", jl, 0.016, 10)
        m.kerah(V((0.1, -0.4, 0)), Z, 0.016, 0.02)
        # tegak kecil partisi A05 dibuat terpisah di bawah
    m = Isi("modul", "konduit")          # dua konduit mendatar antara dua kotak tarik (panjang 2,6)
    for y, r in ((0.0, 0.026), (-0.11, 0.015)):
        m.tabung("galvanis", [V((-1.3, y, 0.055)), V((1.3, y, 0.055))], r, 12)
        for sx in (-1, 1):
            m.putar("besi", V((sx * 1.296, y, 0.055)), V((-sx, 0, 0)), [(0, r + 0.012), (0.018, r + 0.012), (0.03, r + 0.006), (0.03, r)], 12)
        for x in (-0.78, 0.0, 0.78):
            m.putar("besi", V((x - 0.012, y, 0.055)), X, [(0, r), (0, r + 0.004), (0.024, r + 0.004), (0.024, r)], 12)
    for x in (-0.78, 0.0, 0.78):
        m.balok("besi", V((x, -0.05, 0.012)), 0.03, 0.24, 0.034)
        for y in (0.056, -0.156):
            m.baut(V((x, y, 0.029)), Z, 0.007)
    for sx in (-1, 1):
        m.balok("besi", V((sx * 1.36, -0.05, 0.05 - EMB / 2)), 0.13, 0.25, 0.1 + EMB)
        m.balok("galvanis", V((sx * 1.36, -0.05, 0.103)), 0.11, 0.23, 0.008)
        for a in (-1, 1):
            for b in (-1, 1):
                m.baut(V((sx * 1.36 + a * 0.043, -0.05 + b * 0.103, 0.107)), Z, 0.006)
    for k in range(3):                   # leher pipa yang putus di tutup tangki pecah; asal di muka tutup
        m = Isi("modul", "robek%d" % k)
        m.flensa("abu", V((0, -0.004, 0)), UP, 0.065, 0.125, 6)
        pj = (0.42, 0.24, 0.55)[k]
        ps = fillet([V((0, -0.02, 0)), V((0, pj, 0)), V(((0.22, 0.12, 0.3)[k], pj + 0.2, 0.05))], 0.16)
        for e in ps:
            if e[0] == "B":
                m.tabung("abu", e[1], 0.065, 12, tepi=(e[2], e[3]))
            else:
                m.tabung("abu", [e[1], e[2]], 0.065, 12)
        d = (ps[-1][2] - ps[-1][1]).normalized()
        m.las("abu", ps[-1][2], d, 0.065)
        m.sobek("abu", ps[-1][2], d, 0.065, "robek%d" % k, 0.16)
    # pipa partisi A05: lantai -> siku -> masuk pelat partisi; asal di lantai pada sumbu pipa, pelat di -X sejauh 0,14
    for hgt in (1.6, 1.9):
        m = Isi("modul", "partisi%d" % round(hgt * 10))
        t = hgt - 0.22
        ps = fillet([V((0, -EMB, 0)), V((0, t, 0)), V((-0.14 - EMB, t, 0))], 0.09)
        jl = []
        for e in ps:
            jl += [p for p in (e[1] if e[0] == "B" else [e[1], e[2]]) if not jl or (p - jl[-1]).length > 1e-4]
        m.tabung("galvanis", jl, 0.04, 12)
        m.kerah(V((0, 0, 0)), UP, 0.04, 0.034)
        m.kerah(V((-0.14, t, 0)), X, 0.04, 0.034)
        m.las("galvanis", V((0, t - 0.09, 0)), UP, 0.04)
        for y in (0.55, 1.15):
            m.konsol(V((0, y, 0)), UP, 0.04, -X, 0.14)


# sumbu pipa induk untuk tiap sambungan T: arah batang terdekat pada titik itu
def sumbu_tee():
    for q in J.RUAS:
        q["tee_sumbu"] = [None, None]
        for i, jn in enumerate((q["awal"], q["akhir"])):
            if not isinstance(jn, str) and jn[0] == "tee":
                p = V(q["titik"][0 if i == 0 else -1])
                for o in J.RUAS:
                    if o is q or o["v"] != q["v"] or o["ruang"] != q["ruang"]:
                        continue
                    for a, b in zip(o["titik"], o["titik"][1:]):
                        a, b = V(a), V(b)
                        d = (b - a).normalized(); t = (p - a).dot(d)
                        if -0.01 < t < (b - a).length + 0.01 and (a + d * t - p).length < 0.01 and abs(o["r"] - jn[1]) < 1e-6:
                            q["tee_sumbu"][i] = d
                assert q["tee_sumbu"][i] is not None, "T tanpa induk: " + q["nama"]


sumbu_tee()
for q in J.RUAS:
    bangun_ruas(q)
for i, q in enumerate(J.DUCT):
    bangun_duct(q, i)
modul()

# ---------------------------------------------------------------- tulis
bpy.ops.wm.read_factory_settings(use_empty=True)
dglb = ARG[0]
os.makedirs(dglb, exist_ok=True)
bahan = {}
for nm, (w, k, l) in {"kuning": ((.7, .37, .01), .4, 0), "abu": ((.2, .24, .26), .5, 0), "galvanis": ((.35, .38, .4), .4, .8), "besi": ((.03, .035, .04), .6, .5),
                      "karat": ((.18, .06, .02), .9, .1), "hitam": ((.01, .01, .01), .6, 0), "tetes": ((.1, .5, .45), .1, 0)}.items():
    b = bpy.data.materials.new("pipa_" + nm); b.use_nodes = True
    t = b.node_tree
    p = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (*w, 1); p.inputs["Roughness"].default_value = k; p.inputs["Metallic"].default_value = l
    if len(ARG) > 3 and os.path.exists(os.path.join(ARG[3], nm + "_a.jpg")):
        def im(s, warna):
            n = t.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(os.path.join(ARG[3], nm + s))
            if not warna:
                n.image.colorspace_settings.name = "Non-Color"
            return n
        t.links.new(im("_a.jpg", True).outputs[0], p.inputs["Base Color"])
        o = im("_o.jpg", False); sp = t.nodes.new("ShaderNodeSeparateColor")
        t.links.new(o.outputs[0], sp.inputs[0]); t.links.new(sp.outputs[1], p.inputs["Roughness"]); t.links.new(sp.outputs[2], p.inputs["Metallic"])
        nn = t.nodes.new("ShaderNodeNormalMap"); t.links.new(im("_n.jpg", False).outputs[0], nn.inputs["Color"]); t.links.new(nn.outputs[0], p.inputs["Normal"])
    bahan[nm] = b
tot = {}
manifes["berkas"] = {}
sidik = {}
for berkas, isi in list(kotak.items()):
    kunci = json.dumps([[n, [[round(c, 5) for c in p] for p in w[0]], w[1]] for n, w in isi.items()])
    if kunci in sidik:
        manifes["berkas"][berkas] = sidik[kunci]; del kotak[berkas]
    else:
        manifes["berkas"][berkas] = sidik[kunci] = berkas
for berkas, isi in kotak.items():
    kol = bpy.data.collections.new(berkas)
    bpy.context.scene.collection.children.link(kol)
    obs = []
    for nama, (vs, fs, us) in isi.items():
        me = bpy.data.meshes.new(nama)
        me.from_pydata([(p.x, -p.z, p.y) for p in vs], [], fs)
        lay = me.uv_layers.new(name="UVMap")
        k = 0
        for f in us:
            for uv in f:
                lay.data[k].uv = uv; k += 1
        me.shade_smooth()
        me.materials.append(bahan[nama.split("__")[1]])
        ob = bpy.data.objects.new(nama if berkas == "modul" else nama, me)
        kol.objects.link(ob); obs.append((ob, nama))
        tot[berkas] = tot.get(berkas, 0) + sum(len(f) - 2 for f in fs)
    for o in bpy.context.scene.objects:
        o.select_set(False)
    asal = {}
    for ob, nama in obs:
        ob.name = "sementara"
    for o in bpy.data.objects:
        if o.name in isi:
            asal[o] = o.name; o.name = "x_" + o.name
    for ob, nama in obs:
        ob.name = nama; ob.select_set(True)
        assert ob.name == nama, ob.name
    bpy.ops.export_scene.gltf(filepath=os.path.join(dglb, berkas + ".glb"), export_format="GLB", use_selection=True, export_materials="NONE", export_tangents=False, export_yup=True)
    for ob, nama in obs:
        ob.name = berkas + "." + nama
json.dump(manifes, open(ARG[1], "w"), indent=0)
print("SEGITIGA", {k: v for k, v in tot.items()}, "v1", sum(v for k, v in tot.items() if k[:2] == "v1"), "v2", sum(v for k, v in tot.items() if k[:2] == "v2"))
if len(ARG) > 2 and ARG[2] != "-":
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=ARG[2], compress=True)
