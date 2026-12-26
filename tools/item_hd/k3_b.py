"""Barang kecil V3: peluru, bahan racikan, obat, peningkatan, barang kunci, gantungan kunci, segel.
Ditulis menghadap +Z, asal di alas tengah; benda rebah terbaca dari atas dengan bagian atas tulisan menjauhi pemain."""
import math
from mathutils import Matrix, Vector
from k3_alat import benda, bg, kt, pr, sl, bb, tb, cincin, pegas, oval, lingkar, ukir, halus_jalur, jadi, _bantalan

DATAR = (-90, 0, 0)     # tulisan di muka atas
B, T = 1500, 512


def label(m, isi, pos, w, h, tinggi, latar="kertas", tinta="tinta", rot=(0, 0, 0), r=0.002, pita=None):
    """stiker tipis yang dipanggang; pita = warna garis di tepi atas"""
    with m.grup(pos, rot), m.halus():
        pr(m, latar, oval(w, h, r, 5), 0.0004, "z", (0, 0, 0.0001), 0)
        if pita:
            kt(m, pita, (0, h / 2 - h * 0.09, 0.0003), (w * 0.98, h * 0.16, 0.0003), 0)
        ukir(m, isi, (0, -h * 0.05 if pita else 0, 0.0005), tinggi, (0, 0, 0), tinta)


def label_lengkung(m, isi, r, y, h, tinggi, latar="kertas", tinta="tinta", lebar=150, pita=None, garis=1.2):
    """label pada tabung tegak (sumbu Y), muka +Z; huruf ditaruh satu per satu mengikuti lengkung"""
    with m.halus():
        n = 30
        a0, a1 = math.radians(90 - lebar / 2), math.radians(90 + lebar / 2)
        P = [(math.cos(a0 + (a1 - a0) * i / n), math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
        def busur(spec, y0, tg, r0, r1):
            pr(m, spec, [(c * r1, s * r1) for c, s in P] + [(c * r0, s * r0) for c, s in P[::-1]], tg, "y", (0, y0, 0), 0)
        busur(latar, y, h, r - 0.0003, r + 0.0004)
        if pita:
            busur(pita, y + h / 2 - h * 0.1, h * 0.17, r, r + 0.0007)
        baris = isi.split("\n")
        for b, brs in enumerate(baris):
            besar = 1.0
            if brs.startswith("*"):
                brs, besar = brs[1:], 1.5
            yy = y - (h * 0.06 if pita else 0) + ((len(baris) - 1) / 2 - b) * tinggi * garis
            lb = tinggi * 0.66 * besar
            for k, huruf in enumerate(brs):
                a = (k - (len(brs) - 1) / 2) * lb / r
                ukir(m, huruf, (math.sin(a) * (r + 0.0006), yy, math.cos(a) * (r + 0.0006)), tinggi * besar, (0, math.degrees(a), 0), tinta)


def silang(m, spec, pos, u, rot=(0, 0, 0), t=0.0008):
    with m.grup(pos, rot):
        a, b = u / 2, u / 6
        pr(m, spec, [(b, a), (-b, a), (-b, b), (-a, b), (-a, -b), (-b, -b), (-b, -a), (b, -a), (b, -b), (a, -b), (a, b), (b, b)], t, "z", (0, 0, 0), 0)


def peluru9(m, pos, rot=(0, 0, 0), hi=20, ujung=False):
    """ujung=True: hanya bagian yang menyembul dari wadah"""
    with m.grup(pos, rot):
        if ujung:
            sl(m, "k3l:kuningan", (0, 0.0165, 0), 0.0048, 0.0050, "y", 0.0003, 7, hi)
            bb(m, "k3l:tembaga", (0, 0.019, 0), [(0.0045, 0.0), (0.0044, 0.004), (0.0032, 0.0084), (0.0003, 0.0107)], 7, hi, sudut=70)
            return
        bb(m, "k3l:kuningan", (0, 0, 0), [(0.0046, 0.0), (0.0049, 0.0004), (0.0049, 0.0014), (0.0043, 0.0018), (0.0048, 0.0030), (0.0048, 0.019)], 7, hi)
        bb(m, "k3l:tembaga", (0, 0.019, 0), [(0.0045, 0.0), (0.0044, 0.004), (0.0034, 0.0080), (0.0014, 0.0104), (0.0002, 0.0108)], 7, hi, sudut=70)


def selongsong12(m, pos, rot=(0, 0, 0), kosong=False, lo=8, warna="k3P:merah"):
    """selongsong kaliber 12; berdiri di atas pangkal kuningan"""
    with m.grup(pos, rot):
        bb(m, "k3l:kuningan", (0, 0, 0), [(0.0108, 0.0), (0.0112, 0.0006), (0.0112, 0.0016), (0.0102, 0.0022), (0.0103, 0.0165)], lo, 28)
        if kosong:
            bb(m, warna, (0, 0.0165, 0), [(0.0100, 0.0), (0.0100, 0.046), (0.0086, 0.0462), (0.0084, 0.004)], lo, 28)
            sl(m, "karet", (0, 0.024, 0), 0.0084, 0.002, "y", 0, lo, 24)
        else:
            bb(m, warna, (0, 0.0165, 0), [(0.0100, 0.0), (0.0100, 0.0400), (0.0088, 0.0425), (0.0055, 0.0412), (0.0008, 0.0402)], lo, 28)
            with m.halus():
                for i in range(6):
                    kt(m, "karet", (math.cos(i * math.pi / 3) * 0.004, 0.0165 + 0.0412, math.sin(i * math.pi / 3) * 0.004), (0.0070, 0.0008, 0.0006), 0, (0, -60 * i, 0))


# ------------------------------------------------------------------ peluru
@benda(B, T, "V3 barang", 0.002, bobot="muka-atas")
def k3_peluru_p9(m):
    # kotak karton 9 mm terbuka: 0,105 x 0,055 x 0,07; 15 butir di wadah plastik dan dua butir tercecer
    kt(m, "kardus", (0, 0.0150, 0), (0.0900, 0.0300, 0.0600), 0.0008, lo=True)
    kt(m, "k3p:arang", (0, 0.0305, 0), (0.0840, 0.0030, 0.0540), 0.0005)
    for i in range(5):
        for j in range(3):
            if (i, j) == (4, 2):
                continue
            peluru9(m, (-0.032 + i * 0.016, 0.0165, -0.016 + j * 0.016), ujung=True)
    # tutup terlipat ke belakang
    kt(m, "kardus", (0, 0.0450, -0.0345), (0.0900, 0.0400, 0.0012), 0.0003, (-14, 0, 0))
    kt(m, "kardus", (0, 0.0640, -0.0330), (0.0860, 0.0140, 0.0010), 0.0003, (38, 0, 0))
    label(m, "9 mm  P-9", (0, 0.0150, 0.0300), 0.0840, 0.0240, 0.0125, "k3c:olive", "tinta:putih")
    label(m, "50 BUTIR", (0.0450, 0.0150, 0), 0.0500, 0.0200, 0.0085, "k3c:olive", "tinta:putih", (0, 90, 0))
    peluru9(m, (0.0850, 0.0049, 0.0050), (0, 35, 90))
    peluru9(m, (0.0560, 0.0049, 0.0470), (0, -20, 90))


@benda(B, T, "V3 barang", 0.002, bobot="muka-atas")
def k3_peluru_sg4(m):
    # kotak kaliber 12 terbuka berisi 8 selongsong merah; satu di luar
    kt(m, "kardus", (0, 0.0225, 0), (0.1060, 0.0450, 0.0580), 0.0008, lo=True)
    kt(m, "karet", (0, 0.0453, 0), (0.1000, 0.0012, 0.0520), 0)
    for i in range(4):
        for j in range(2):
            selongsong12(m, (-0.0365 + i * 0.0243, 0.0060, -0.0125 + j * 0.0250))
    for s in (-1, 1):
        kt(m, "kardus", (s * 0.0625, 0.0420, 0), (0.0200, 0.0010, 0.0540), 0.0003, (0, 0, -s * 32))
    kt(m, "kardus", (0, 0.0590, -0.0345), (0.1060, 0.0290, 0.0012), 0.0003, (-16, 0, 0))
    label(m, "KALIBER 12\nSG-4", (0, 0.0225, 0.0290), 0.0980, 0.0390, 0.0140, "k3c:merah", "tinta:putih")
    label(m, "25 BUTIR", (0.0530, 0.0190, 0), 0.0500, 0.0240, 0.0090, "k3c:merah", "tinta:putih", (0, 90, 0))
    selongsong12(m, (0.0780, 0.0112, 0.0330), (0, 60, 90))


@benda(B, T, "V3 barang", 0.002)
def k3_tombak3(m):
    # tiga tombak 0,66 m rebah sepanjang X, diikat dua tali kanvas
    from k3_a import tombak
    for y, z in ((0.0068, -0.0085), (0.0068, 0.0085), (0.0205, 0.0)):
        with m.grup((0.3300, y, z), (0, 90, 0)):
            tombak(m)
    for x in (-0.150, 0.170):
        tb(m, "k3k:kanvas", [(x, 0.0010, -0.0150), (x, 0.0010, 0.0150), (x, 0.0110, 0.0165), (x, 0.0262, 0.0060), (x, 0.0262, -0.0060), (x, 0.0110, -0.0165)], 0.0100, 6, 10, False, True, 0.14, (0, 0, 1))
        kt(m, "k3l:krom", (x, 0.0275, 0), (0.0220, 0.0030, 0.0120), 0.0008)


@benda(B, T, "V3 barang", 0.002, kaya=True)
def k3_mesiu(m):
    # kaleng mesiu 0,08 x 0,125: badan bergaris bubut, tutup ulir, label bahaya
    bb(m, "k3c:olive", (0, 0, 0), [(0.0365, 0.0), (0.0395, 0.0025), (0.0395, 0.0050), (0.0380, 0.0065), (0.0380, 0.0900), (0.0395, 0.0915), (0.0395, 0.0940), (0.0300, 0.1010), (0.0225, 0.1020)], 18, 64)
    bb(m, "k3l:gelap", (0, 0.1015, 0), [(0.0240, 0.0), (0.0250, 0.0015), (0.0250, 0.0165), (0.0235, 0.0185), (0.0180, 0.0185), (0.0170, 0.0172), (0.0005, 0.0172)], 16, 56)
    with m.halus():
        for i in range(36):
            a = math.tau * i / 36
            kt(m, "k3l:gelap", (math.cos(a) * 0.0250, 0.1105, math.sin(a) * 0.0250), (0.0012, 0.0130, 0.0014), 0.0003, (0, -math.degrees(a), 0))
        for y in (0.0200, 0.0760):
            cincin(m, "k3c:olive", (0, y, 0), 0.0380, 0.0010, "y")
    label_lengkung(m, "*MESIU\nJAUHKAN DARI API\n250 g", 0.0380, 0.0480, 0.0480, 0.0072, "k3c:kuning", "tinta", 170, "k3c:merah", 1.55)


@benda(B, T, "V3 barang", 0.002, bobot="muka-atas")
def k3_selongsong(m):
    # enam selongsong kosong di baki karton; satu tergeletak
    kt(m, "kardus", (0, 0.0020, 0), (0.0900, 0.0040, 0.0620), 0.0005)
    for s in (-1, 1):
        kt(m, "kardus", (0, 0.0130, s * 0.0305), (0.0900, 0.0240, 0.0014), 0.0004)
        kt(m, "kardus", (s * 0.0445, 0.0130, 0), (0.0014, 0.0240, 0.0610), 0.0004)
    for i, (x, z, r) in enumerate(((-0.0280, -0.0140, 0), (0.0, -0.0145, 3), (0.0270, -0.0140, -2), (-0.0270, 0.0135, -3), (0.0010, 0.0140, 2))):
        selongsong12(m, (x, 0.0042, z), (r, 40 * i, r * 0.7), True, 9)
    selongsong12(m, (0.0150, 0.0112, 0.0500), (0, 12, 90), True, 9)
    label(m, "SELONGSONG KOSONG", (-0.0010, 0.0130, 0.0312), 0.0840, 0.0180, 0.0076)


@benda(B, T, "V3 barang", 0.002, kaya=True)
def k3_besi(m):
    # lima batang besi 0,34 m berulir diikat kawat
    for i, (y, z) in enumerate(((0.0075, -0.0150), (0.0075, 0.0), (0.0075, 0.0150), (0.0205, -0.0075), (0.0205, 0.0075))):
        x = (0.004, -0.006, 0.009, -0.003, 0.006)[i]
        sl(m, "k3t:baja", (x, y, z), 0.0074, 0.3400, "x", 0.0010, 9, 28)
        with m.halus():
            for k in range(32):
                cincin(m, "k3t:baja", (x - 0.160 + k * 0.0103, y, z), 0.0073, 0.0008, "x", (8, 4), (24, 6), (0, 0, 14))
    for x in (-0.100, 0.090):
        for d in (0, 0.0032):
            tb(m, "k3l:gelap", [(x + d, 0.0011, -0.0165), (x + d, 0.0011, 0.0165), (x + d, 0.0090, 0.0236), (x + d, 0.0287, 0.0090), (x + d, 0.0287, -0.0090), (x + d, 0.0090, -0.0236)], 0.0011, 4, 8, False, True)
        tb(m, "k3l:gelap", [(x, 0.0287, 0.0020), (x + 0.004, 0.0350, 0.0030), (x + 0.012, 0.0365, 0.0060)], 0.0012, 4, 8)


def kain_lipat(m, spec, w, d, y0, t, geser=0.0, benih=0.0):
    """lembar kain terlipat: tepi depan membulat, permukaan sedikit bergelombang"""
    import bmesh
    from mathutils import noise
    nx, n = (6, 4) if m.ringan else (28, 14)
    prof = []
    for i in range(n + 1):
        a = -math.pi / 2 + math.pi * i / n
        prof.append((d / 2 - t / 2 + math.cos(a) * t / 2, t / 2 + math.sin(a) * t / 2))
    bagi = 3 if m.ringan else 12
    atas = [(d / 2 - t / 2 - (d - t / 2) * i / bagi, t) for i in range(1, bagi + 1)]
    bawah = [(-d / 2, 0.0)]
    P = prof + atas + bawah
    bm = bmesh.new()
    baris = []
    for i in range(nx + 1):
        x = -w / 2 + w * i / nx
        r = []
        for z, y in P:
            g = noise.noise(Vector((x * 22 + benih, z * 22, benih))) * t * 0.16 if y > t * 0.4 else 0
            r.append(bm.verts.new((x + geser, y0 + y + g, z + noise.noise(Vector((x * 18, benih, 3))) * 0.003)))
        baris.append(r)
    for a, b in zip(baris, baris[1:]):
        for k in range(len(P)):
            j = (k + 1) % len(P)
            bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(baris[0])
    bm.faces.new(baris[-1])
    jadi(m, spec, bm, Matrix(), 0, 50)


@benda(B, T, "V3 barang", 0.003, kaya=True, bobot="muka-atas")
def k3_kain(m):
    # tumpukan kain bersih terlipat 0,17 x 0,13, dililit pita kertas
    for i in range(4):
        kain_lipat(m, "k3k:kain", 0.170 - i * 0.003, 0.128 - (i % 2) * 0.004, i * 0.0118, 0.0128, (0.002, -0.002, 0.001, 0)[i], i * 5.3)
    tb(m, "kertas", [(0.028, 0.0002, -0.0655), (0.028, 0.0002, 0.0655), (0.028, 0.0250, 0.0672), (0.028, 0.0500, 0.0600), (0.028, 0.0506, -0.0600), (0.028, 0.0250, -0.0672)], 0.0200, 6, 12, False, True, 0.03, (0, 0, 1))
    label(m, "KAIN\nBERSIH", (0.028, 0.0512, 0.0), 0.0360, 0.0400, 0.0085, "kertas", "tinta", DATAR)


@benda(B, T, "V3 barang", 0.002, kaya=True)
def k3_antiseptik(m):
    # botol kaca cokelat berisi antiseptik, 0,065 x 0,155, tutup ulir putih
    bb(m, "k3P:coklat", (0, 0, 0), [(0.0270, 0.0), (0.0310, 0.0030), (0.0315, 0.0080), (0.0315, 0.0960), (0.0290, 0.1060), (0.0200, 0.1160), (0.0140, 0.1210), (0.0135, 0.1290)], 18, 64, sudut=60)
    bb(m, "k3p:putih", (0, 0.1255, 0), [(0.0160, 0.0), (0.0165, 0.0010), (0.0165, 0.0240), (0.0150, 0.0260), (0.0005, 0.0262)], 14, 48)
    with m.halus():
        for i in range(28):
            a = math.tau * i / 28
            kt(m, "k3p:putih", (math.cos(a) * 0.0165, 0.1385, math.sin(a) * 0.0165), (0.0012, 0.0200, 0.0014), 0.0003, (0, -math.degrees(a), 0))
        cincin(m, "k3p:putih", (0, 0.1245, 0), 0.0148, 0.0012, "y")
    label_lengkung(m, "ANTISEPTIK\nLUAR TUBUH\n250 ml", 0.0315, 0.0520, 0.0660, 0.0072, "k3p:putih", "tinta", 200, "k3p:hijau", 1.6)


@benda(B, T, "V3 barang", 0.002, kaya=True, bobot="muka")
def k3_p3k(m):
    # kotak P3K logam merah 0,25 x 0,17 x 0,085, berdiri, pegangan lipat dan dua kait
    pr(m, "k3c:merah", oval(0.2500, 0.1650, 0.0180, 3 if m.ringan else 8), 0.0420, "z", (0, 0.0845, -0.0215), 0.0030, lo=True)
    pr(m, "k3c:merah", oval(0.2500, 0.1650, 0.0180, 3 if m.ringan else 8), 0.0400, "z", (0, 0.0845, 0.0215), 0.0030, lo=True)
    pr(m, "karet", oval(0.2440, 0.1590, 0.0160, 3 if m.ringan else 8), 0.0060, "z", (0, 0.0845, 0), 0)
    pr(m, "k3p:putih", lingkar(0.0520, 20 if m.ringan else 64), 0.0016, "z", (0, 0.0800, 0.0420), 0.0004)
    silang(m, "k3c:merah", (0, 0.0800, 0.0432), 0.0720, t=0.0014)
    for x in (-0.0750, 0.0750):
        kt(m, "k3l:krom", (x, 0.1690, 0.0030), (0.0240, 0.0050, 0.0260), 0.0010)
        kt(m, "k3l:krom", (x, 0.1640, 0.0440), (0.0200, 0.0220, 0.0030), 0.0010)
        for y in (0.0030,):
            kt(m, "karet", (x, y, 0), (0.0320, 0.0060, 0.0600), 0.0015)
    for x in (-0.0420, 0.0420):
        kt(m, "k3l:gelap", (x, 0.1700, -0.0140), (0.0160, 0.0080, 0.0140), 0.0012)
    tb(m, "k3p:hitam", halus_jalur([(-0.0420, 0.1715, -0.0140), (-0.0400, 0.1860, -0.0140), (-0.0250, 0.1910, -0.0140), (0.0250, 0.1910, -0.0140), (0.0400, 0.1860, -0.0140), (0.0420, 0.1715, -0.0140)], 2 if m.ringan else 6), 0.0055, 6, 16)
    with m.halus():
        ukir(m, "P3K", (-0.0900, 0.1400, 0.0419), 0.0220, tinta="tinta:putih")
        ukir(m, "KLINIK H06", (0.0750, 0.0190, 0.0419), 0.0130, tinta="tinta:putih")


# ------------------------------------------------------------------ peningkatan
@benda(B, T, "V3 barang", 0.003, kaya=True, bobot="muka-atas")
def k3_kantong(m):
    # kantong pinggang ganda dari kanvas olive, bersandar tegak, 0,24 x 0,14 x 0,08
    K = "k3k:kanvas"
    kt(m, "k3k:sarung2", (0, 0.1080, -0.0330), (0.2600, 0.0420, 0.0060), 0.0020, lo=True)
    for s in (-1, 1):
        x = s * 0.0590
        pr(m, K, oval(0.1080, 0.0620, 0.0150, 3 if m.ringan else 7), 0.1140, "y", (x, 0.0570, 0), 0.0040, lo=True)
        # penutup menekuk ke depan
        pr(m, K, [(-0.0330, 0.1060), (-0.0330, 0.1200), (0.0180, 0.1220), (0.0345, 0.1130), (0.0375, 0.0950), (0.0375, 0.0600), (0.0335, 0.0600), (0.0335, 0.0900), (0.0250, 0.1080)], 0.1120, "x", (x, 0, 0), 0.0016, lo=True)
        kt(m, "k3k:sarung2", (x, 0.0800, 0.0390), (0.0240, 0.0560, 0.0022), 0.0006)
        kt(m, "k3p:hitam", (x, 0.0560, 0.0405), (0.0310, 0.0220, 0.0060), 0.0018, lo=True)
        kt(m, "k3k:sarung2", (x, 0.0300, 0.0320), (0.0240, 0.0340, 0.0022), 0.0006)
        with m.halus():
            for sx in (-1, 1):
                for i in range(20):
                    kt(m, "k3k:tali", (x + sx * 0.0520, 0.0640 + i * 0.0024, 0.0377), (0.0006, 0.0015, 0.0005), 0)
            for i in range(38):
                kt(m, "k3k:tali", (x - 0.0500 + i * 0.0027, 0.0632, 0.0377), (0.0017, 0.0006, 0.0005), 0)
            for i in range(3):
                kt(m, "karet", (x - 0.0070 + i * 0.0070, 0.0560, 0.0436), (0.0022, 0.0120, 0.0006), 0)
    for s in (-1, 1):
        kt(m, "k3l:gelap", (s * 0.1280, 0.1080, -0.0330), (0.0120, 0.0500, 0.0090), 0.0020)
    label(m, "NDR", (-0.0590, 0.0990, 0.0370), 0.0360, 0.0120, 0.0085, "k3k:sarung2", "tinta:putih", (-10, 0, 0))


@benda(B, T, "V3 barang", 0.002, kaya=True, bobot="atas")
def k3_magasin(m):
    # magasin panjang P-9 (15 butir), rebah sepanjang X: 0,155 x 0,04 x 0,0225 tebal; mulut di -X
    with m.grup((0, 0.0114, 0), (0, 0, 90)):   # rancang tegak (Y = panjang, Z = tebal depan-belakang), lalu direbahkan
        pr(m, "k3l:gelap", oval(0.0220, 0.0385, 0.0050, 2 if m.ringan else 6), 0.1350, "y", (0, 0, 0), 0.0005)
        pr(m, "k3p:hitam", oval(0.0228, 0.0530, 0.0060, 2 if m.ringan else 6), 0.0100, "y", (0, -0.0710, -0.0010), 0.0018, lo=True)
        pr(m, "k3p:hitam", oval(0.0227, 0.0440, 0.0055, 2 if m.ringan else 6), 0.0280, "y", (0, -0.0530, -0.0008), 0.0014, lo=True)
        for s in (-1, 1):
            kt(m, "k3l:gelap", (s * 0.0085, 0.0700, 0.0030), (0.0040, 0.0080, 0.0290), 0.0008)
        kt(m, "k3p:merah", (0, 0.0660, 0.0020), (0.0130, 0.0040, 0.0300), 0.0006)
        peluru9(m, (0.0012, 0.0710, 0.0140), (-90, 0, 0), 28)
        with m.halus():
            for s in (-1, 1):
                for i in range(7):
                    sl(m, "karet", (s * 0.0110, 0.0480 - i * 0.0130, -0.0090), 0.0022, 0.0006, "x", 0, 8, 24)
                    sl(m, "k3l:kuningan", (s * 0.01105, 0.0480 - i * 0.0130, -0.0090), 0.0015, 0.0006, "x", 0, 8, 24)
                ukir(m, "15", (s * 0.0112, -0.0360, 0.0060), 0.0080, (0, 90 * s, -90 * s))
                ukir(m, "P-9  9 mm", (s * 0.0112, 0.0150, 0.0070), 0.0060, (0, 90 * s, -90 * s))


def popor_tegak(m):
    """popor SG-4 pada rangka senjata: asal di pelat sambungan, memanjang ke +Z"""
    P, S = "k3p:hitam", "k3l:gelap"
    kt(m, S, (0, 0, 0.0060), (0.0260, 0.0340, 0.0120), 0.0015, lo=True)
    pr(m, P, [(0.0100, 0.0150), (0.0700, 0.0170), (0.1900, 0.0150), (0.2350, 0.0180), (0.2350, -0.1050), (0.2150, -0.1060), (0.1800, -0.0560), (0.1100, -0.0220), (0.0600, -0.0170), (0.0100, -0.0170)], 0.0300, "x", (0, 0, 0), 0.0060, lo=True)
    pr(m, "k3b:arang", [(0.0850, 0.0160), (0.1800, 0.0140), (0.1800, 0.0260), (0.0950, 0.0260)], 0.0340, "x", (0, 0, 0), 0.0050, lo=True)
    pr(m, "karet", oval(0.0360, 0.1300, 0.0120, 2 if m.ringan else 7), 0.0200, "z", (0, -0.0435, 0.2440), 0.0035, lo=True)
    with m.halus():
        for i in range(9):
            kt(m, "karet", (0, -0.0950 + i * 0.0128, 0.2541), (0.0300, 0.0030, 0.0014), 0.0004)
        for s in (-1, 1):
            pr(m, "karet", [(0.1750, -0.0120), (0.2150, -0.0120), (0.2150, -0.0700)], 0.0010, "x", (s * 0.0150, 0, 0), 0)
            ukir(m, "SG-4", (s * 0.0152, -0.0010, 0.1200), 0.0140, (0, 90 * s, 0))
    for s in (-1, 1):
        sl(m, "k3l:krom", (s * 0.0135, 0, 0.0070), 0.0044, 0.0030, "x", 0.0006, 6, 6)
    cincin(m, S, (0, -0.0660, 0.1960), 0.0100, 0.0020, "x", (10, 4), (32, 8))


@benda(B, T, "V3 barang", 0.003, kaya=True, bobot="atas")
def k3_popor(m):
    # popor rebah di sisi kanannya, tulisan sisi kiri terbaca dari atas: sepanjang X; pelat sambungan di -X
    with m.grup((-0.1270, 0.0190, -0.0435), (0, 90, 0)):
        with m.grup((0, 0, 0), (0, 0, -90)):
            popor_tegak(m)


@benda(B, T, "V3 barang", 0.002, bobot="atas")
def k3_pegas(m):
    # pegas TB-1 cadangan rebah sepanjang X, 0,17 m, berkerah baja dan label gantung
    pegas(m, "k3l:kuningan", (-0.0740, 0.0170, 0), (0.0740, 0.0170, 0), 0.0135, 0.0024, 10, (10, 4), (36, 12))
    for s in (-1, 1):
        bb(m, "k3l:gelap", (s * 0.0720, 0.0170, 0), [(0.0085, 0.0), (0.0165, 0.0), (0.0170, 0.0010), (0.0170, 0.0100), (0.0155, 0.0115), (0.0085, 0.0115), (0.0080, 0.0105)] if s > 0 else
           [(0.0080, -0.0105), (0.0085, -0.0115), (0.0155, -0.0115), (0.0170, -0.0100), (0.0170, -0.0010), (0.0165, 0.0), (0.0085, 0.0)], 14, 48, "x")
    sl(m, "k3l:krom", (0, 0.0170, 0), 0.0048, 0.1480, "x", 0.0005, 8, 24)
    tb(m, "k3k:tali", halus_jalur([(0.0600, 0.0300, 0.0040), (0.0560, 0.0260, 0.0200), (0.0480, 0.0040, 0.0300), (0.0440, 0.0022, 0.0360)], 2 if m.ringan else 6), 0.0009, 4, 6)
    with m.grup((0.0300, 0.0012, 0.0420), (0, 14, 0)):
        kt(m, "kertas", (0, 0, 0), (0.0420, 0.0014, 0.0230), 0.0002)
        label(m, "PEGAS TB-1\nISI CEPAT", (-0.001, 0.0008, 0), 0.0360, 0.0190, 0.0054, "kertas", "tinta", DATAR)


# ------------------------------------------------------------------ barang kunci
def sekering(m):
    """sekering keramik tegak sepanjang Y; asal di tengah; muka +Z"""
    bb(m, "k3p:putih", (0, 0, 0), [(0.0215, -0.0430), (0.0235, -0.0410), (0.0235, 0.0410), (0.0215, 0.0430)], 16, 56)
    for s in (-1, 1):
        bb(m, "k3l:kuningan", (0, s * 0.0510, 0), [(0.0240, -0.0100), (0.0255, -0.0085), (0.0255, 0.0085), (0.0240, 0.0100)], 16, 56)
        pr(m, "k3l:krom", [(-0.0110, 0), (0.0110, 0), (0.0110, s * 0.0230), (0.0070, s * 0.0280), (-0.0070, s * 0.0280), (-0.0110, s * 0.0230)], 0.0050, "z", (0, s * 0.0600, 0), 0.0008, lo=True)
        with m.halus():
            sl(m, "karet", (0, s * 0.0770, 0.0023), 0.0036, 0.0010, "z", 0, 12, 28)
    label_lengkung(m, "*KONSOL\n63 A   500 V\nA04", 0.0235, 0, 0.0560, 0.0068, "kertas", "tinta", 170, "k3c:merah", 1.6)


@benda(B, T, "V3 barang", 0.002, kaya=True)
def k3_sekering(m):
    # sekering konsol rebah sepanjang X (label ke atas), 0,176 m
    with m.grup((0, 0.0255, 0), (0, 0, 0)):
        with m.grup((0, 0, 0), (-90, 0, 0)), m.grup((0, 0, 0), (0, 0, 0)):
            with m.grup((0, 0, 0), (0, 0, 90)):
                sekering(m)


@benda(B, T, "V3 barang", 0.003, bobot="atas")
def k3_sabuk(m):
    # sabuk V turbin tergulung dua lilitan, rebah: 0,36 x 0,24 x 0,06; gigi di sisi dalam
    def lilit(y, w, d, r, putar):
        n = 9 if m.ringan else 48
        P = [(x, y, z) for x, z in oval(w, d, r, 3 if m.ringan else 14)]
        with m.grup((0, 0, 0), (0, putar, 0)):
            tb(m, "karet", P, 0.0118, 4, 4, False, True, 1.0, (0, 1, 0), None, 30)
            tb(m, "k3p:arang", P, 0.0060, 4, 6, False, True, 1.72, (0, 1, 0), None, 30)
            with m.halus():
                Q = halus_jalur([(x * 0.945, y, z * 0.92) for x, _, z in P], 2)
                pj = sum((Q[i + 1] - Q[i]).length for i in range(len(Q) - 1))
                for i in range(len(Q) - 1):
                    q = Q[i].lerp(Q[i + 1], 0.5)
                    a = math.degrees(math.atan2((Q[i + 1] - Q[i]).x, (Q[i + 1] - Q[i]).z))
                    kt(m, "karet", tuple(q), (0.0050, 0.0150, 0.0040), 0.0008, (0, a, 0))
    lilit(0.0085, 0.3300, 0.2100, 0.0950, 0)
    lilit(0.0255, 0.3180, 0.1980, 0.0900, 5)
    lilit(0.0425, 0.3260, 0.2040, 0.0920, -3)
    for x, z, a in ((-0.0200, 0.1020, 0), (0.0300, -0.1010, 0)):      # pengikat
        tb(m, "k3k:kanvas", [(x, 0.0005, z - 0.0150), (x, 0.0005, z + 0.0150), (x, 0.0260, z + 0.0170), (x, 0.0530, z + 0.0140), (x, 0.0530, z - 0.0140), (x, 0.0260, z - 0.0170)], 0.0130, 6, 10, False, True, 0.10, (0, 0, 1))
    kt(m, "kertas", (0.0420, 0.0535, 0.1010), (0.0620, 0.0012, 0.0300), 0.0002, (4, -4, 0))
    label(m, "SABUK TURBIN\nM02   V-120", (0.0420, 0.0543, 0.1010), 0.0560, 0.0250, 0.0068, "kertas", "tinta", (-86, -4, 0))


@benda(B, T, "V3 barang", 0.002, kaya=True, bobot="dua")
def k3_pelumas(m):
    # kaleng oli bengkel 0,12 x 0,24 dengan corong ulir dan tutup merah
    kw = lambda y0, h, w, d, spec, bev: pr(m, spec, oval(w, d, 0.0160, 3 if m.ringan else 8), h, "y", (0, y0 + h / 2, 0), bev, lo=True)
    kw(0.0, 0.0060, 0.1180, 0.0700, "k3l:gelap", 0.0015)
    kw(0.0045, 0.1500, 0.1140, 0.0660, "k3c:kuning", 0.0010)
    kw(0.1530, 0.0060, 0.1180, 0.0700, "k3l:gelap", 0.0015)
    bb(m, "k3l:baja", (0.0300, 0.1580, 0), [(0.0200, 0.0), (0.0190, 0.0080), (0.0130, 0.0120), (0.0130, 0.0200)], 12, 40)
    bb(m, "k3c:merah", (0.0300, 0.1740, 0), [(0.0155, 0.0), (0.0160, 0.0140), (0.0110, 0.0180), (0.0062, 0.0520), (0.0044, 0.0640), (0.0005, 0.0650)], 12, 40)
    tb(m, "k3l:gelap", halus_jalur([(-0.0420, 0.1570, 0), (-0.0430, 0.1800, 0), (-0.0300, 0.1880, 0), (-0.0080, 0.1840, 0), (-0.0020, 0.1570, 0)], 2 if m.ringan else 6), 0.0045, 6, 14, True, False, 1.0, (0, 0, 1))
    label(m, "PELUMAS", (0, 0.1080, 0.0330), 0.0980, 0.0300, 0.0175, "k3c:merah", "tinta:putih")
    label(m, "POROS TURBIN\nSUHU TINGGI\n1 LITER", (0, 0.0560, 0.0330), 0.0800, 0.0480, 0.0088, "kertas", "tinta")
    label(m, "PELUMAS", (0, 0.0800, -0.0330), 0.0980, 0.0300, 0.0175, "k3c:merah", "tinta:putih", (0, 180, 0))


@benda(B, T, "V3 barang", 0.003, kaya=True, bobot="muka")
def k3_pelarut(m):
    # jeriken kimia putih 4 liter, 0,18 x 0,27 x 0,11, tutup biru dan label bahaya
    P = "k3p:putih"
    # badan dengan lubang pegangan: dibentuk dari tiga blok menyatu
    pr(m, P, oval(0.1800, 0.1100, 0.0260, 3 if m.ringan else 9), 0.1700, "y", (0, 0.0850, 0), 0.0080, lo=True)
    pr(m, P, [(-0.0885, 0.1500), (0.0885, 0.1500), (0.0885, 0.1750), (0.0780, 0.2050), (0.0500, 0.2320), (0.0060, 0.2320), (0.0060, 0.2000), (-0.0300, 0.1900), (-0.0550, 0.1900), (-0.0560, 0.2050), (-0.0880, 0.2050), (-0.0885, 0.1750)],
       0.0720, "z", (0, 0, 0), 0.0070, lo=True)
    tb(m, P, halus_jalur([(-0.0720, 0.1950, 0), (-0.0700, 0.2250, 0), (-0.0480, 0.2360, 0), (0.0150, 0.2250, 0)], 2 if m.ringan else 8), 0.0145, 8, 24, True, False, 0.85, (0, 0, 1))
    bb(m, "k3p:biru", (0.0290, 0.2290, 0), [(0.0215, 0.0), (0.0225, 0.0015), (0.0225, 0.0250), (0.0205, 0.0275), (0.0005, 0.0278)], 16, 56)
    with m.halus():
        for i in range(32):
            a = math.tau * i / 32
            kt(m, "k3p:biru", (0.0290 + math.cos(a) * 0.0225, 0.2420, math.sin(a) * 0.0225), (0.0014, 0.0200, 0.0018), 0.0004, (0, -math.degrees(a), 0))
    label(m, "PELARUT\nKARANG", (0, 0.1050, 0.0550), 0.1200, 0.0560, 0.0200, "k3p:biru", "tinta:putih")
    label(m, "4 LITER\nJANGAN KENA KULIT", (0.0160, 0.0480, 0.0550), 0.0860, 0.0320, 0.0085, "kertas", "tinta")
    with m.grup((-0.0480, 0.0480, 0.0550), (0, 0, 45)), m.halus():
        kt(m, "k3c:merah", (0, 0, 0.0003), (0.0270, 0.0270, 0.0006), 0)
        kt(m, "k3p:putih", (0, 0, 0.0005), (0.0225, 0.0225, 0.0006), 0)
        with m.grup((0, 0, 0.0009), (0, 0, -45)):
            ukir(m, "!", (0, 0, 0), 0.0220, tinta="tinta")


@benda(B, T, "V3 barang", 0.002, kaya=True, bobot="atas")
def k3_pita(m):
    # pita awak: kaset suara 0,102 x 0,064 x 0,012 bersandar pada kotaknya
    with m.grup((0, 0.0058, 0)):
        kaset(m)
    with m.grup((0.0130, 0.0, -0.0560), (0, 0, 0)):      # kotak plastik di belakangnya, terbuka
        kt(m, "k3P:arang", (0, 0.0030, 0), (0.1080, 0.0050, 0.0400), 0.0010, lo=True)
        kt(m, "k3P:arang", (0, 0.0240, -0.0190), (0.1080, 0.0420, 0.0030), 0.0008, (-10, 0, 0))
        label(m, "PITA AWAK", (0, 0.0056, 0.0), 0.0800, 0.0220, 0.0110, "kertas", "tinta", DATAR)


def kaset(m):
    P = "k3p:krem"
    pr(m, P, oval(0.1020, 0.0640, 0.0030, 2 if m.ringan else 5), 0.0090, "y", (0, 0, 0), 0.0008, lo=True)
    pr(m, P, [(-0.0340, 0.0310), (0.0340, 0.0310), (0.0300, 0.0140), (-0.0300, 0.0140)], 0.0118, "y", (0, 0, 0), 0.0008)
    label(m, "", (0, 0.0045, -0.0060), 0.0880, 0.0400, 0.0060, "kertas", "tinta", DATAR)
    kt(m, "k3P:hitam", (0, 0.0050, 0.0010), (0.0480, 0.0016, 0.0130), 0.0005)
    for s in (-1, 1):
        sl(m, "k3p:putih", (s * 0.0210, 0.0052, 0.0010), 0.0056, 0.0030, "y", 0.0004, 10, 32)
        with m.halus():
            sl(m, "karet", (s * 0.0210, 0.0064, 0.0010), 0.0038, 0.0010, "y", 0, 10, 28)
            for i in range(6):
                a = math.tau * i / 6
                kt(m, "k3p:putih", (s * 0.0210 + math.cos(a) * 0.0032, 0.0066, 0.0010 + math.sin(a) * 0.0032), (0.0016, 0.0008, 0.0010), 0, (0, -math.degrees(a), 0))
            for z in (-0.0280, 0.0280):
                sl(m, "k3l:krom", (s * 0.0470, 0.0046, z), 0.0018, 0.0006, "y", 0.0002, 8, 24)
            sl(m, "karet", (s * 0.0220, 0.0060, 0.0230), 0.0022, 0.0006, "y", 0, 8, 24)
    with m.halus():
        kt(m, "k3c:merah", (0, 0.0051, -0.0225), (0.0860, 0.0003, 0.0042), 0)
        ukir(m, "PITA AWAK  -  NADIR", (0, 0.0053, -0.0148), 0.0068, DATAR, "tinta")
        ukir(m, "JANGAN DIHAPUS", (0, 0.0053, 0.0112), 0.0042, DATAR, "tinta:merah")


# ------------------------------------------------------------------ kunci dan gantungannya
def cincin_kunci(m, pos, R=0.0110):
    cincin(m, "k3l:krom", pos, R, 0.0011, "y", (12, 4), (48, 8))
    cincin(m, "k3l:krom", (pos[0], pos[1] + 0.0016, pos[2]), R, 0.0009, "y", (10, 4), (48, 8))


def kunci_tuas(m, spec, L=0.075, r=0.0032, kepala=0.0130, gigi=(0.012, 0.016, 0.009)):
    """kunci tuas kuno rebah sepanjang +X dari cincin di x=0; bergigi ke +Z"""
    y = 0.0040
    cincin(m, spec, (kepala, y, 0), kepala - 0.0026, 0.0028, "y", (14, 6), (48, 12))
    bb(m, spec, (2 * kepala - 0.0020, y, 0), [(0.0040, 0.0), (0.0052, 0.0020), (0.0052, 0.0050), (r, 0.0075), (r, L - 2 * kepala)], 8, 28, "x")
    for i, g in enumerate(gigi):
        kt(m, spec, (L - 0.0075 - i * 0.0062, y, g / 2 + 0.0005), (0.0044, 0.0034, g), 0.0006)
    kt(m, spec, (L - 0.0137, y, 0.0045), (0.0165, 0.0028, 0.0060), 0.0004)


def kunci_pipih(m, spec, L=0.060, w=0.0230, kepala="bulat", gigi=6, benih=1, t=0.0024):
    """kunci silinder pipih sepanjang +X"""
    import random
    rng = random.Random(benih)
    y = t / 2 + 0.0006
    if kepala == "bulat":
        P = [(w / 2 + a, b) for a, b in lingkar(w / 2, 12 if m.ringan else 40)]
    else:
        P = [(w / 2 + a, b) for a, b in oval(w, w * 1.05, w * (0.28 if kepala == "kotak" else 0.12), 3 if m.ringan else 7)]
    pr(m, spec, P[::-1], t, "y", (0, y, 0), 0.0005)
    x0, x1, a = w - 0.0030, L, 0.0042
    pts = [(x0, -a), (x1 - 0.0040, -a), (x1, -0.0005), (x1 - 0.0030, a * 0.55)]
    for i in range(gigi):
        x = x1 - 0.0050 - (x1 - x0 - 0.0140) * i / gigi
        pts += [(x, a * rng.uniform(0.05, 0.35)), (x - 0.0022, a * rng.uniform(0.75, 1.0))]
    pts += [(x0 + 0.0050, a), (x0, a)]
    pr(m, spec, pts, t, "y", (0, y, 0), 0.0003)
    with m.halus():
        kt(m, "k3l:gelap", ((x0 + x1) / 2, y + t / 2, -0.0012), (x1 - x0 - 0.0060, 0.0003, 0.0012), 0)
        cincin(m, spec, (w / 2, y + t / 2, 0), w / 2 - 0.0028, 0.0004, "y") if kepala == "bulat" else None


def rangkai(m, x, gantungan, sudut=0):
    """cincin di asal, gantungan ke -X"""
    cincin_kunci(m, (x, 0.0040, 0))
    with m.grup((x - 0.0100, 0, 0), (0, sudut, 0)):
        gantungan()


@benda(B, T, "V3 kunci", 0.0012, kaya=True, bobot="atas")
def k3_kunci_dapur(m):
    # kunci tuas kuningan dengan gantungan kayu bertulisan DAPUR
    with m.grup((0.0180, 0, 0), (0, -10, 0)):
        with m.grup((-0.0060, 0, 0)):
            kunci_tuas(m, "k3l:kuningan", 0.0760)

    def g():
        with m.grup((-0.0330, 0.0060, 0), (0, 0, 0)):
            pr(m, "kayu", oval(0.0700, 0.0300, 0.0060, 3 if m.ringan else 8), 0.0100, "y", (0, 0, 0), 0.0016, lo=True)
            sl(m, "k3l:kuningan", (0.0290, 0, 0), 0.0034, 0.0106, "y", 0.0004, 10, 32)
            with m.halus():
                ukir(m, "DAPUR", (-0.0040, 0.0051, 0), 0.0140, DATAR, "tinta")
                ukir(m, "H04", (-0.0040, 0.0051, 0.0105), 0.0050, DATAR, "tinta")
    rangkai(m, 0.0060, g, 14)


@benda(B, T, "V3 kunci", 0.0012, kaya=True, bobot="atas")
def k3_kunci_senjata(m):
    # kunci baja berkarat bekas terendam; gantungan segitiga merah
    with m.grup((0.0120, 0, 0), (0, -8, 0)):
        kunci_tuas(m, "k3t:timah", 0.0820, 0.0036, 0.0135, (0.015, 0.009, 0.015))

    def g():
        with m.grup((-0.0200, 0.0030, 0)):
            pr(m, "k3c:merah", [(0.0230, 0.0050), (0.0230, -0.0050), (-0.0300, -0.0290), (-0.0350, -0.0250), (-0.0350, 0.0250), (-0.0300, 0.0290)], 0.0036, "y", (0, 0, 0), 0.0008, lo=True)
            sl(m, "k3l:krom", (0.0165, 0, 0), 0.0036, 0.0040, "y", 0.0004, 10, 32)
            with m.halus():
                ukir(m, "R06", (-0.0190, 0.0019, -0.0030), 0.0135, DATAR)
                ukir(m, "SENJATA", (-0.0215, 0.0019, 0.0090), 0.0052, DATAR)
    rangkai(m, 0.0060, g, 10)


@benda(B, T, "V3 kunci", 0.0012, kaya=True, bobot="atas")
def k3_kunci_ratih(m):
    # kunci kamar pipih kuningan, keping enamel biru bundar H07, pita kain
    with m.grup((0.0110, 0, 0), (0, -14, 0)):
        kunci_pipih(m, "k3l:kuningan", 0.0600, 0.0240, "bulat", 6, 3)

    def g():
        with m.grup((-0.0200, 0.0026, 0)):
            pr(m, "k3l:kuningan", lingkar(0.0205, 20 if m.ringan else 64), 0.0030, "y", (0, 0, 0), 0.0008)
            pr(m, "k3P:biru", lingkar(0.0180, 20 if m.ringan else 64), 0.0012, "y", (0, 0.0017, 0), 0.0003)
            with m.halus():
                ukir(m, "H07", (0, 0.0024, -0.0020), 0.0130, DATAR)
                ukir(m, "R. ANINDYA", (0, 0.0024, 0.0085), 0.0042, DATAR)
    rangkai(m, 0.0060, g, 8)
    tb(m, "k3k:seragam", halus_jalur([(0.0060, 0.0045, 0.0110), (0.0020, 0.0030, 0.0220), (0.0120, 0.0016, 0.0330), (0.0080, 0.0015, 0.0460)], 3 if m.ringan else 8), 0.0055, 4, 8, True, False, 0.16, (0, 1, 0))


@benda(B, T, "V3 kunci", 0.0012, kaya=True, bobot="atas")
def k3_kunci_lift(m):
    # kunci lift: batang berlubang tiga sirip, pegangan kotak hitam, label kuning panjang
    with m.grup((0.0110, 0.0060, 0), (0, -10, 0)):
        pr(m, "k3p:hitam", oval(0.0300, 0.0260, 0.0050, 3 if m.ringan else 7), 0.0110, "y", (0.0150, 0, 0), 0.0020, lo=True)
        bb(m, "k3l:krom", (0.0290, 0, 0), [(0.0062, 0.0), (0.0062, 0.0040), (0.0050, 0.0050), (0.0050, 0.0400), (0.0040, 0.0410), (0.0030, 0.0400), (0.0030, 0.0300)], 10, 36, "x")
        for a in (0, 120, 240):
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            kt(m, "k3l:krom", (0.0620, c * 0.0058, s * 0.0058), (0.0120, 0.0030, 0.0022), 0.0004, (a, 0, 0))
        with m.halus():
            ukir(m, "LIFT", (0.0165, 0.0056, 0), 0.0090, DATAR)

    def g():
        with m.grup((-0.0340, 0.0022, 0)):
            pr(m, "k3c:kuning", oval(0.0700, 0.0260, 0.0040, 3 if m.ringan else 7), 0.0030, "y", (0, 0, 0), 0.0007, lo=True)
            sl(m, "k3l:krom", (0.0290, 0, 0), 0.0034, 0.0034, "y", 0.0003, 10, 32)
            with m.halus():
                ukir(m, "LIFT MESIN", (-0.0050, 0.0016, -0.0025), 0.0088, DATAR, "tinta")
                ukir(m, "KEPALA PENELITI", (-0.0050, 0.0016, 0.0070), 0.0048, DATAR, "tinta")
    rangkai(m, 0.0060, g, 12)


@benda(B, T, "V3 kunci", 0.0012, kaya=True, bobot="atas")
def k3_kunci_aki(m):
    # kunci besar pintu berat M06: gagang T, batang tebal, gantungan segi enam oranye
    with m.grup((0.0120, 0.0065, 0), (0, -8, 0)):
        cincin(m, "k3l:gelap", (0.0070, 0, 0), 0.0070, 0.0024, "y", (10, 4), (36, 10))
        sl(m, "k3l:gelap", (0.0200, 0, 0), 0.0062, 0.0560, "z", 0.0014, 10, 32)
        bb(m, "k3l:gelap", (0.0200, 0, 0), [(0.0080, 0.0), (0.0080, 0.0100), (0.0056, 0.0140), (0.0056, 0.0820), (0.0045, 0.0840)], 10, 36, "x")
        for z in (-1, 1):
            for x, g in ((0.0900, 0.0130), (0.0790, 0.0090)):
                kt(m, "k3l:gelap", (x, 0, z * g / 2), (0.0070, 0.0056, g + 0.0060), 0.0008)

    def g():
        with m.grup((-0.0250, 0.0032, 0)):
            pr(m, "k3c:oranye", lingkar(0.0270, 6), 0.0040, "y", (0, 0, 0), 0.0010, lo=True)
            sl(m, "k3l:krom", (0.0205, 0, 0), 0.0034, 0.0044, "y", 0.0004, 10, 32)
            with m.halus():
                ukir(m, "M06", (-0.0030, 0.0021, -0.0035), 0.0140, DATAR, "tinta")
                ukir(m, "AKUMULATOR", (-0.0030, 0.0021, 0.0085), 0.0050, DATAR, "tinta")
    rangkai(m, 0.0060, g, 10)


@benda(B, T, "V3 kunci", 0.0012, kaya=True, bobot="atas")
def k3_kunci_kecil(m):
    # kunci loker kecil dengan keping aluminium bundar bernomor dan tali
    with m.grup((0.0070, 0, 0), (0, -16, 0)):
        kunci_pipih(m, "k3l:krom", 0.0420, 0.0165, "kotak", 5, 8, 0.0020)
    cincin_kunci(m, (0.0040, 0.0036, 0), 0.0085)
    with m.grup((-0.0180, 0.0020, 0.0020)):
        pr(m, "k3l:baja", lingkar(0.0145, 18 if m.ringan else 56), 0.0020, "y", (0, 0, 0), 0.0005)
        with m.halus():
            cincin(m, "k3l:baja", (0, 0.0010, 0), 0.0125, 0.0005, "y")
            ukir(m, "LOKER", (0, 0.0012, 0), 0.0072, DATAR, "tinta")
    tb(m, "k3k:tali", halus_jalur([(0.0040, 0.0040, -0.0080), (-0.0040, 0.0020, -0.0200), (0.0080, 0.0012, -0.0280), (0.0240, 0.0012, -0.0240)], 3 if m.ringan else 8), 0.0009, 4, 6)


# ------------------------------------------------------------------ segel koper: lempeng 9 cm, tebal 8 mm
PERISAI = [(0, 0.0450), (0.0200, 0.0390), (0.0390, 0.0360), (0.0390, 0.0020), (0.0320, -0.0200), (0.0170, -0.0370), (0, -0.0450),
           (-0.0170, -0.0370), (-0.0320, -0.0200), (-0.0390, 0.0020), (-0.0390, 0.0360), (-0.0200, 0.0390)]


def roda_gigi(R, r, n):
    P = []
    for i in range(n):
        a = math.tau * i / n
        for d, q in ((-0.30, r), (-0.18, R), (0.18, R), (0.30, r)):
            b = a + d * math.tau / n
            P.append((math.sin(b) * q, math.cos(b) * q))
    return P[::-1]


def skala(P, k):
    return [(x * k, y * k) for x, y in P]


def segel(m, jenis):
    """lempeng tegak menghadap +Z, asal di pusat muka belakang"""
    if jenis == "aman":
        pr(m, "k3l:gelap", PERISAI[::-1], 0.0060, "z", (0, 0, 0.0030), 0.0012, lo=True)
        pr(m, "k3c:biru", skala(PERISAI, 0.86)[::-1], 0.0014, "z", (0, 0, 0.0064), 0.0004)
        bint = []
        for i in range(10):
            a, q = math.tau * i / 10, 0.0200 if i % 2 == 0 else 0.0085
            bint.append((-math.sin(a) * q, math.cos(a) * q + 0.0030))
        pr(m, "k3l:kuningan", bint, 0.0024, "z", (0, 0, 0.0080), 0.0006)
        with m.halus():
            ukir(m, "KEAMANAN", (0, 0.0275, 0.0073), 0.0072)
            ukir(m, "I", (0, -0.0270, 0.0073), 0.0110)
    elif jenis == "ratih":
        n = 28 if m.ringan else 72
        pr(m, "k3l:kuningan", lingkar(0.0450, n), 0.0060, "z", (0, 0, 0.0030), 0.0012, lo=True)
        pr(m, "k3c:toska", lingkar(0.0385, n), 0.0014, "z", (0, 0, 0.0064), 0.0004)
        for k, (y, amp) in enumerate(((0.0100, 0.0055), (0.0, 0.0075), (-0.0100, 0.0055))):
            q = 12 if m.ringan else 48
            tb(m, "k3l:kuningan", [(-0.0270 + 0.0540 * i / q, y + math.sin(i / q * math.tau * 1.5) * amp * math.sin(math.pi * i / q), 0.0075) for i in range(q + 1)], 0.0016, 4, 10)
        with m.halus():
            ukir(m, "PENELITI", (0, 0.0265, 0.0073), 0.0068)
            ukir(m, "II", (0, -0.0265, 0.0073), 0.0100)
    else:
        pr(m, "k3l:tembaga", roda_gigi(0.0450, 0.0375, 12), 0.0060, "z", (0, 0, 0.0030), 0.0008)
        n = 24 if m.ringan else 64
        pr(m, "k3c:arang", lingkar(0.0325, n), 0.0014, "z", (0, 0, 0.0064), 0.0004)
        pr(m, "k3l:tembaga", roda_gigi(0.0165, 0.0125, 8), 0.0022, "z", (0, 0.0010, 0.0078), 0.0005)
        sl(m, "karet", (0, 0.0010, 0.0089), 0.0055, 0.0006, "z", 0, 10, 28)
        with m.halus():
            ukir(m, "TEKNIK", (0, 0.0225, 0.0073), 0.0066)
            ukir(m, "III", (0, -0.0225, 0.0073), 0.0090)


def _segel_rebah(m, jenis):
    with m.grup((0, 0, 0), DATAR):
        segel(m, jenis)


@benda(B, T, "V3 kunci", 0.002, kaya=True, bobot="atas")
def k3_segel_aman(m):
    # perisai baja biru dengan bintang; rebah, muka ke atas
    _segel_rebah(m, "aman")


@benda(B, T, "V3 kunci", 0.002, kaya=True, bobot="atas")
def k3_segel_ratih(m):
    # cakram kuningan dengan tiga gelombang
    _segel_rebah(m, "ratih")


@benda(B, T, "V3 kunci", 0.002, kaya=True, bobot="atas")
def k3_segel_teknik(m):
    # roda gigi tembaga
    _segel_rebah(m, "teknik")


# ------------------------------------------------------------------ dokumen: map arsip bersegel logam, 21 x 28 cm, tebal 2,6 cm
def dokumen(m, jenis, map_, garis, judul, isi):
    """rebah, sampul ke atas; kertas mengintip di tiga sisi, dua gelang elastis, segel di tengah sampul"""
    P, L = 0.210, 0.280
    kt(m, map_, (0, 0.0014, 0), (P, 0.0028, L), 0.0009, lo=True)
    kt(m, map_, (-P / 2 + 0.0012, 0.0110, 0), (0.0030, 0.0200, L), 0.0009, lo=True)
    lembar = [(0.0010, 0.0040, 0.002, 1.2), (-0.0020, 0.0078, -0.003, -1.6), (0.0030, 0.0116, 0.001, 0.8), (0.0, 0.0154, 0.002, -0.6)]
    for x, y, z, a in lembar:        # empat ikat kertas, agak miring satu sama lain
        kt(m, "kertas", (x + 0.0020, y, z), (P - 0.0120, 0.0036, L - 0.0140), 0.0004, (0, a, 0))
    if not m.ringan:
        with m.halus():
            for i in range(14):
                kt(m, "kertas", (0.0025 + 0.0012 * math.sin(i * 2.3), 0.0030 + i * 0.0010, 0.0010 * math.sin(i * 1.7)), (P - 0.0105, 0.00035, L - 0.0125), 0, (0, 0.7 * math.sin(i * 3.1), 0))
    kt(m, map_, (0, 0.0192, 0), (P, 0.0028, L), 0.0009, lo=True)
    y = 0.0208
    for s in (-1, 1):                # sudut logam
        for q in (-1, 1):
            kt(m, "k3l:kuningan", (s * (P / 2 - 0.0085), y - 0.0004, q * (L / 2 - 0.0085)), (0.0180, 0.0016, 0.0180), 0.0005)
    for z in (-0.0930, 0.1020):      # gelang elastis melingkar
        kt(m, garis, (0, y + 0.0006, z), (P + 0.0030, 0.0012, 0.0085), 0.0004)
        kt(m, garis, (0, -0.0002, z), (P + 0.0030, 0.0010, 0.0085), 0.0003)
        for s in (-1, 1):
            kt(m, garis, (s * (P / 2 + 0.0012), y / 2, z), (0.0012, y, 0.0085), 0.0003)
    label(m, judul, (0, y + 0.0002, -0.0680), 0.1560, 0.0320, 0.0150, "kertas", "tinta", DATAR, 0.0015, garis)
    label(m, isi, (0, y + 0.0002, 0.0780), 0.1300, 0.0260, 0.0072, "kertas", "tinta", DATAR, 0.0015)
    with m.halus():
        ukir(m, "RAHASIA", (0, y + 0.0004, 0.1230), 0.0130, DATAR, "tinta:merah")
        ukir(m, "NEREID  -  STASIUN NADIR", (0, y + 0.0004, -0.1180), 0.0072, DATAR, "tinta:putih")
    with m.grup((0, y - 0.0010, 0.0060), DATAR):
        segel(m, jenis)


@benda(2200, 1024, "V3 kunci", 0.002, kaya=True, bobot="atas")
def k3_dokumen_aman(m):
    dokumen(m, "aman", "k3k:sarung2", "k3c:biru", "KEAMANAN", "LAPORAN PENJAGAAN\nHUNIAN DAN KARANTINA")


@benda(2200, 1024, "V3 kunci", 0.002, kaya=True, bobot="atas")
def k3_dokumen_ratih(m):
    dokumen(m, "ratih", "k3c:hijau", "k3c:toska", "PENELITIAN", "CATATAN KOLONI KARANG\nDAN PERILAKU MAKHLUK")


@benda(2200, 1024, "V3 kunci", 0.002, kaya=True, bobot="atas")
def k3_dokumen_teknik(m):
    dokumen(m, "teknik", "k3c:coklat", "k3c:oranye", "TEKNIK", "AKUMULATOR KAPAL SELAM\nDAN TURBIN DEK MESIN")
