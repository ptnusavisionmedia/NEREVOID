"""Stasiun, panel teka-teki, pintu, dan penghalang V3. Ditulis menghadap +Z (diputar ke -Z saat dibangun).
Benda dinding: asal di tengah muka belakang (z = 0 menempel dinding). Benda lantai: asal di alas tengah."""
import math, random
from mathutils import Matrix, Vector
import k3_alat
from k3_alat import benda, bg, kt, pr, sl, bb, tb, cincin, pegas, oval, lingkar, ukir, halus_jalur, jadi, daging, POROS
from k3_b import segel, PERISAI, roda_gigi, skala, silang, DATAR

P5, S5 = 5000, 1024
PANEL = dict(ulur=0.004, renggang=(0.0012, 0.0018))
BESAR = dict(ulur=0.006, renggang=(0.0024, 0.0030))


def titik(nama, *pos):
    """letak benda lain pada benda ini (dicatat bersama poros)"""
    POROS[k3_alat._nama[0]]["@" + nama] = [[round(-p[0], 4), round(p[1], 4), round(-p[2], 4)] for p in pos]


def baut(m, pos, r=0.009, spec="k3l:baja"):
    x, y, z = pos
    sl(m, spec, (x, y, z), r * 1.5, r * 0.35, "z", r * 0.08, 8, 28)
    sl(m, spec, (x, y, z + r * 0.55), r, r * 0.85, "z", r * 0.15, 6, 6)


def plat(m, isi, pos, w, h, tinggi, latar="k3c:hitam", tinta="tinta:putih", rot=(0, 0, 0)):
    """pelat nama kecil bersekrup (dipanggang)"""
    with m.grup(pos, rot), m.halus():
        pr(m, latar, oval(w, h, 0.003, 5), 0.0016, "z", (0, 0, 0.0006), 0.0004)
        for s in (-1, 1):
            if w > 0.09:
                sl(m, "k3l:krom", (s * (w / 2 - 0.007), 0, 0.0016), 0.0028, 0.0010, "z", 0.0003, 8, 20)
        ukir(m, isi, (0, 0, 0.0016), tinggi, (0, 0, 0), tinta)


def rumah(m, w, h, d, warna="k3C:abu", bingkai="k3C:gelap", baut_=True, r=0.016):
    """rumah panel: badan, pelat muka menjorok, baut sudut. Mengembalikan z muka"""
    pr(m, bingkai, oval(w, h, r, 2 if m.ringan else 6), d - 0.010, "z", (0, 0, (d - 0.010) / 2), 0.004, lo=True)
    pr(m, warna, oval(w - 0.030, h - 0.030, r * 0.7, 2 if m.ringan else 6), 0.012, "z", (0, 0, d - 0.006), 0.0025, lo=True)
    if baut_:
        for sx in (-1, 1):
            for sy in (-1, 1):
                baut(m, (sx * (w / 2 - 0.032), sy * (h / 2 - 0.032), d), 0.0075)
    return d


def selang(m, x, y0, y1, r=0.014, z=0.05, spec="k3l:gelap"):
    """pipa kabel keluar dari tepi rumah lalu masuk dinding"""
    s = 1 if y1 > y0 else -1
    sl(m, "k3l:baja", (x, y0 + s * 0.006, z), r * 1.5, 0.018, "y", 0.002, 8, 6)
    tb(m, spec, [(x, y0 - s * 0.004, z), (x, y1 - s * 0.045, z), (x, y1 - s * 0.018, z - 0.008), (x, y1 - s * 0.004, z - 0.030), (x, y1, 0.0)], r, 8, 20)
    sl(m, "k3l:baja", (x, y1, 0.004), r * 1.9, 0.008, "z", 0.001, 10, 28)


def jam(m, pos, r, angka, a0, a1, hijau=None, merah=None, judul="", kecil=0, tinggi=None):
    """muka jam penunjuk; angka tersebar rata dari sudut a0 ke a1 (derajat, searah jarum jam dari atas)"""
    x, y, z = pos
    with m.grup(pos):
        bb(m, "k3l:gelap", (0, 0, 0), [(r * 1.16, 0.0), (r * 1.16, 0.010), (r * 1.10, 0.016), (r * 1.0, 0.016), (r * 0.98, 0.006)], 22, 72, "z")
        sl(m, "k3p:putih", (0, 0, 0.0035), r * 1.01, 0.007, "z", 0, 22, 72)
        P = lambda a, q: (math.sin(math.radians(a)) * q, math.cos(math.radians(a)) * q)
        with m.halus():
            def pita(spec, b0, b1, q0, q1, zz):
                n = max(4, int(abs(b1 - b0) / 3))
                L = [P(b0 + (b1 - b0) * i / n, q1) for i in range(n + 1)] + [P(b1 + (b0 - b1) * i / n, q0) for i in range(n + 1)]
                pr(m, spec, L[::-1], 0.0004, "z", (0, 0, zz), 0)
            pita("tinta", a0, a1, r * 0.86, r * 0.88, 0.0073)
            if hijau:
                pita("k3P:hijau", hijau[0], hijau[1], r * 0.70, r * 0.86, 0.0072)
            if merah:
                pita("k3P:merah", merah[0], merah[1], r * 0.70, r * 0.86, 0.0072)
            n = len(angka)
            for i, t in enumerate(angka):
                a = a0 + (a1 - a0) * i / (n - 1)
                px, py = P(a, r * 0.84)
                kt(m, "tinta", (px, py, 0.0075), (r * 0.030, r * 0.18, 0.0006), 0, (0, 0, -a))
                px, py = P(a, r * 0.58)
                ukir(m, str(t), (px, py, 0.0074), tinggi or r * 0.24, tinta="tinta")
                if i < n - 1:
                    for k in range(1, kecil + 1):
                        b = a + (a1 - a0) / (n - 1) * k / (kecil + 1)
                        px, py = P(b, r * 0.85)
                        kt(m, "tinta", (px, py, 0.0074), (r * 0.014, r * 0.09, 0.0005), 0, (0, 0, -b))
            if judul:
                ukir(m, judul, (0, -r * 0.52, 0.0074), r * 0.20, tinta="tinta")
        sl(m, "k3l:gelap", (0, 0, 0.0085), r * 0.07, 0.005, "z", 0.0006, 8, 24)


def jarum(m, r):
    """jarum tegak ke atas; asal di poros, sedikit di depan muka jam"""
    pr(m, "k3c:merah", [(-r * 0.045, -r * 0.20), (r * 0.045, -r * 0.20), (r * 0.030, r * 0.30), (r * 0.010, r * 0.80), (-r * 0.010, r * 0.80), (-r * 0.030, r * 0.30)], 0.0016, "z", (0, 0, 0), 0.0003)
    sl(m, "k3l:krom", (0, 0, 0.001), r * 0.10, 0.0040, "z", 0.0008, 12, 32)


def lampu(m, r=0.008, spec="led:g"):
    m.silinder(spec, (0, 0, 0.0025), r, 0.005, "z", 0.0015, 14)


def tempat_lampu(m, pos, r=0.008):
    x, y, z = pos
    bb(m, "k3l:krom", (x, y, z), [(r * 1.55, 0.0), (r * 1.5, 0.003), (r * 1.05, 0.0042), (r * 0.95, 0.0015)], 12, 36, "z")
    sl(m, "k3P:arang", (x, y, z + 0.0010), r, 0.0020, "z", 0, 10, 28)


# ------------------------------------------------------------------ panel teka-teki
@benda(P5, S5, "V3 panel", bobot="muka", **PANEL)
def k3_beban(m):
    # panel beban dapur 0,74 x 0,62 x 0,13: amperemeter 0..50, lima sakelar
    z = rumah(m, 0.74, 0.62, 0.110)
    selang(m, -0.25, 0.31, 0.46)
    selang(m, 0.25, 0.31, 0.46)
    jam(m, (-0.195, 0.125, z), 0.098, (0, 10, 20, 30, 40, 50), -60, 60, (18.1, 25.1), (62, 78), "AMPERE", 1, 0.022)
    plat(m, "PANEL BEBAN DAPUR", (0.135, 0.225, z), 0.34, 0.052, 0.027, "k3c:kuning", "tinta")
    plat(m, "PEMUTUS KLINIK H06\nMENUTUP PADA 34 A TEPAT", (0.135, 0.150, z), 0.34, 0.062, 0.0170, "kertas", "tinta")
    m.garis_bahaya((0.135, 0.085, z), 0.34, 0.030, 14)
    kt(m, "k3c:hitam", (0, -0.120, z + 0.002), (0.660, 0.215, 0.006), 0.002)
    xs = [-0.264 + 0.132 * i for i in range(5)]
    for x, nm, a in zip(xs, ("KOMPOR", "PENDINGIN", "KLINIK", "PENERANGAN", "VENTILASI"), (4, 6, 9, 12, 15)):
        kt(m, "k3l:gelap", (x, -0.095, z + 0.009), (0.052, 0.092, 0.010), 0.002, lo=True)
        kt(m, "karet", (x, -0.095, z + 0.0142), (0.016, 0.062, 0.0015), 0)
        for s in (-1, 1):
            kt(m, "k3l:baja", (x + s * 0.013, -0.095, z + 0.018), (0.004, 0.026, 0.012), 0.001)
        tempat_lampu(m, (x, -0.034, z + 0.005), 0.0085)
        with m.halus():
            ukir(m, "I", (x + 0.036, -0.065, z + 0.0052), 0.014)
            ukir(m, "O", (x + 0.036, -0.125, z + 0.0052), 0.014)
        plat(m, "%s\n%d A" % (nm, a), (x, -0.186, z + 0.005), 0.120, 0.052, 0.0160, "kertas", "tinta")
    with bg(m, "sakelar", *[(x, -0.095, z + 0.018) for x in xs]):
        # tuas menonjol tegak lurus panel; hidup = miring ke atas
        sl(m, "k3l:baja", (0, 0, 0), 0.0065, 0.020, "x", 0.001, 10, 28)
        bb(m, "k3l:krom", (0, 0, 0), [(0.0050, 0.0), (0.0050, 0.026), (0.0060, 0.028)], 10, 28, "z")
        bb(m, "k3p:merah", (0, 0, 0.024), [(0.0075, 0.0), (0.0090, 0.004), (0.0110, 0.024), (0.0105, 0.030), (0.0060, 0.034), (0.0005, 0.035)], 12, 40, "z", sudut=60)
    with bg(m, "jarum", (-0.195, 0.125, z + 0.0125)):
        jarum(m, 0.098)
    with bg(m, "lampu", *[(x, -0.034, z + 0.007) for x in xs]):
        lampu(m, 0.0083)


@benda(P5, S5, "V3 panel", bobot="muka", **PANEL)
def k3_tekanan(m):
    # regulator tekanan 0,92 x 0,66: empat jarum 0..5 dengan pita hijau di garis 3, empat tuas
    z = rumah(m, 0.92, 0.66, 0.110, "k3C:toska")
    xs = [-0.315 + 0.210 * i for i in range(4)]
    plat(m, "REGULATOR TEKANAN  M05", (0, 0.280, z), 0.50, 0.046, 0.026, "k3c:hitam")
    for i, x in enumerate(xs):
        jam(m, (x, 0.140, z), 0.080, (0, 1, 2, 3, 4, 5), -75, 75, (5, 25), None, "BAR", 0, 0.024)
        # pipa kecil dari jam ke tuas
        sl(m, "k3l:tembaga", (x, 0.022, z + 0.010), 0.0065, 0.060, "y", 0.0006, 8, 24)
        for y in (0.045, 0.000):
            sl(m, "k3l:kuningan", (x, y, z + 0.010), 0.0110, 0.013, "y", 0.001, 6, 6)
        plat(m, str(i + 1), (x - 0.075, 0.020, z), 0.036, 0.036, 0.028, "k3c:kuning", "tinta")
        # rumah tuas
        kt(m, "k3l:gelap", (x, -0.130, z + 0.005), (0.092, 0.225, 0.012), 0.003, lo=True)
        kt(m, "karet", (x, -0.120, z + 0.0115), (0.020, 0.170, 0.0020), 0)
        for s in (-1, 1):
            pr(m, "k3l:baja", [(z + 0.008, -0.235), (z + 0.008, -0.180), (z + 0.026, -0.188), (z + 0.034, -0.205), (z + 0.026, -0.225)], 0.008, "x", (x + s * 0.017, 0, 0), 0.0015)
        with m.halus():
            for y, t in ((-0.040, "TUTUP"), (-0.262, "TARIK")):
                ukir(m, t, (x, y - (0 if t == "TUTUP" else 0.008), z + (0.0115 if t == "TUTUP" else 0.0005)), 0.013)
    for i in range(3):       # panah pengaruh ke jarum di kanan
        x = (xs[i] + xs[i + 1]) / 2
        with m.halus():
            kt(m, "k3c:kuning", (x - 0.008, -0.030, z + 0.0005), (0.034, 0.007, 0.001), 0)
            pr(m, "k3c:kuning", [(0.024, 0), (0.006, 0.013), (0.006, -0.013)], 0.001, "z", (x, -0.030, z + 0.0005), 0)
    selang(m, -0.36, 0.33, 0.47, 0.016)
    selang(m, 0.36, 0.33, 0.47, 0.016)
    with bg(m, "tuas", *[(x, -0.205, z + 0.024) for x in xs]):
        # asal di poros bawah; tegak ke atas, ditarik ke arah pemain
        sl(m, "k3l:gelap", (0, 0, 0), 0.0100, 0.050, "x", 0.001, 12, 32)
        kt(m, "k3l:krom", (0, 0.062, 0.002), (0.014, 0.128, 0.008), 0.002, lo=True)
        sl(m, "k3p:merah", (0, 0.140, 0.004), 0.0140, 0.074, "x", 0.004, 14, 40, lob=True)
    with bg(m, "jarum", *[(x, 0.140, z + 0.0125) for x in xs]):
        jarum(m, 0.080)


@benda(P5, S5, "V3 panel", bobot="muka", **PANEL)
def k3_ketukan(m):
    # kunci ketukan 0,44 x 0,58: cakram perunggu yang dipukul palu, lima jendela pola, peti kecil terkunci di bawah
    z = rumah(m, 0.44, 0.58, 0.090, "k3C:gelap", "k3C:hitam")
    plat(m, "KUNCI KETUKAN", (0, 0.238, z), 0.27, 0.044, 0.025, "kertas", "tinta")
    bb(m, "k3l:kuningan", (0, 0.105, z), [(0.100, 0.0), (0.100, 0.006), (0.094, 0.011), (0.070, 0.011), (0.064, 0.007), (0.042, 0.007), (0.034, 0.014), (0.0005, 0.018)], 28, 80, "z")
    with m.halus():
        for k in range(3):
            cincin(m, "k3l:kuningan", (0, 0.105, z + 0.0112), 0.074 + k * 0.007, 0.0012, "z")
        for i in range(12):
            a = math.tau * i / 12
            sl(m, "k3l:gelap", (math.cos(a) * 0.053, 0.105 + math.sin(a) * 0.053, z + 0.0070), 0.0035, 0.0010, "z", 0, 8, 24)
    xs = [-0.112 + 0.056 * i for i in range(5)]
    kt(m, "k3l:gelap", (0, -0.092, z + 0.003), (0.310, 0.050, 0.008), 0.002)
    for x in xs:
        tempat_lampu(m, (x, -0.092, z + 0.007), 0.0110)
    # peti kecil berisi segel: pintu tertutup dengan engsel dan lubang kunci tanpa anak kunci
    kt(m, "k3C:abu", (0, -0.195, z + 0.008), (0.300, 0.110, 0.022), 0.004, lo=True)
    for s in (-1, 1):
        sl(m, "k3l:gelap", (-0.153, -0.195 + s * 0.030, z + 0.012), 0.0070, 0.030, "y", 0.001, 8, 24)
    plat(m, "TERBUKA HANYA\nOLEH POLA", (0.010, -0.195, z + 0.019), 0.170, 0.052, 0.0165, "kertas", "tinta")
    # dudukan palu
    for s in (-1, 1):
        kt(m, "k3l:gelap", (s * 0.017, -0.040, z + 0.022), (0.008, 0.034, 0.044), 0.002)
    selang(m, 0.12, 0.29, 0.42)
    with bg(m, "palu", (0, -0.040, z + 0.034)):
        # asal di poros bawah; tegak = menyentuh cakram
        sl(m, "k3l:baja", (0, 0, 0), 0.0070, 0.052, "x", 0.001, 10, 28)
        sl(m, "kayu", (0, 0.070, 0.002), 0.0068, 0.140, "y", 0.001, 10, 28)
        sl(m, "k3l:gelap", (0, 0.145, 0.002), 0.0165, 0.040, "z", 0.004, 14, 40, lob=True)
        bb(m, "k3l:krom", (0, 0.145, -0.012), [(0.0005, -0.0045), (0.0080, -0.0035), (0.0125, 0.0)], 14, 40, "z", tutup=True)
        kt(m, "karet", (0, 0.032, 0.002), (0.018, 0.044, 0.018), 0.004)
    with bg(m, "lampu", *[(x, -0.092, z + 0.009) for x in xs]):
        lampu(m, 0.0108, "led:a")


@benda(P5, S5, "V3 panel", bobot="muka", **PANEL)
def k3_turbin_panel(m):
    # panel hidup turbin 0,86 x 0,86: 1 puli dan sabuk, 2 corong pelumas, 3 tombol nyala; laci segel di bawah
    z = rumah(m, 0.86, 0.86, 0.130, "k3C:abu")
    plat(m, "PENGGERAK TURBIN  M02", (0, 0.375, z), 0.54, 0.052, 0.030, "k3c:hitam")
    # 1: ceruk puli
    kt(m, "k3c:hitam", (-0.215, 0.115, z + 0.001), (0.370, 0.370, 0.006), 0.002)
    for x, y, w, h in ((-0.215, 0.306, 0.400, 0.022), (-0.215, -0.076, 0.400, 0.022), (-0.411, 0.115, 0.022, 0.360), (-0.019, 0.115, 0.022, 0.360)):
        kt(m, "k3c:kuning", (x, y, z + 0.012), (w, h, 0.030), 0.004, lo=True)
    PU = ((-0.300, 0.175, 0.082), (-0.120, 0.050, 0.056))
    for x, y, r in PU:
        bb(m, "k3l:baja", (x, y, z), [(0.020, 0.0), (0.020, 0.012), (r, 0.012), (r, 0.016), (r - 0.010, 0.026), (r, 0.036), (r, 0.040), (r - 0.012, 0.040), (r - 0.014, 0.034), (0.026, 0.034), (0.024, 0.046), (0.0005, 0.047)], 22, 64, "z")
        with m.halus():
            for i in range(5):
                a = math.tau * i / 5
                sl(m, "karet", (x + math.cos(a) * r * 0.56, y + math.sin(a) * r * 0.56, z + 0.0342), r * 0.14, 0.001, "z", 0, 12, 32)
    plat(m, "1  SABUK", (-0.300, -0.120, z), 0.160, 0.038, 0.022, "kertas", "tinta")
    # 2: corong pelumas dengan kaca duga
    x = 0.130
    bb(m, "k3l:kuningan", (x, 0.190, z + 0.040), [(0.012, -0.090), (0.012, -0.030), (0.034, 0.012), (0.038, 0.030), (0.038, 0.036), (0.034, 0.036), (0.030, 0.014), (0.008, -0.024)], 16, 48, tutup=False)
    sl(m, "karet", (x, 0.200, z + 0.040), 0.030, 0.003, "y", 0, 14, 32)
    kt(m, "k3l:gelap", (x, 0.165, z + 0.014), (0.036, 0.030, 0.032), 0.003)
    kt(m, "k3l:gelap", (x, 0.080, z + 0.022), (0.056, 0.070, 0.044), 0.004, lo=True)
    kt(m, "k3P:coklat", (x, 0.080, z + 0.0445), (0.014, 0.048, 0.003), 0.001)
    plat(m, "2  PELUMAS", (x, 0.012, z), 0.170, 0.038, 0.022, "kertas", "tinta")
    # penunjuk putaran
    jam(m, (0.320, 0.170, z), 0.080, (0, 1, 2, 3, 4), -70, 70, (17.5, 52.5), (52.5, 72), "x1000", 1, 0.022)
    # 3: tombol nyala dan henti
    kt(m, "k3l:gelap", (0.225, -0.100, z + 0.006), (0.330, 0.120, 0.014), 0.003, lo=True)
    for bx, sp, t in ((0.150, "k3P:hijau", "NYALA"), (0.295, "k3P:merah", "HENTI")):
        cincin(m, "k3l:krom", (bx, -0.090, z + 0.014), 0.031, 0.0050, "z", (18, 5), (56, 12))
        bb(m, sp, (bx, -0.090, z + 0.012), [(0.026, 0.0), (0.026, 0.014), (0.022, 0.018), (0.0005, 0.020)], 16, 56, "z")
        with m.halus():
            ukir(m, t, (bx, -0.144, z + 0.0132), 0.018)
    plat(m, "3  NYALAKAN", (0.225, -0.182, z), 0.200, 0.038, 0.022, "kertas", "tinta")
    m.garis_bahaya((-0.215, -0.165, z), 0.36, 0.040, 13)
    # ceruk laci segel
    kt(m, "karet", (0, -0.310, z + 0.0005), (0.330, 0.130, 0.004), 0)
    for s in (-1, 1):
        kt(m, "k3C:gelap", (0, -0.310 + s * 0.072, z + 0.006), (0.370, 0.016, 0.018), 0.003)
        kt(m, "k3C:gelap", (s * 0.177, -0.310, z + 0.006), (0.016, 0.130, 0.018), 0.003)
    for s in (-1, 1):
        selang(m, s * 0.30, 0.43, 0.57, 0.018, 0.06)
    with bg(m, "sabuk", (-0.210, 0.1125, z + 0.026)):
        # sabuk terpasang mengelilingi dua puli
        (x1, y1, r1), (x2, y2, r2) = PU
        r1, r2 = r1 - 0.006, r2 - 0.006
        d = Vector((x2 - x1, y2 - y1))
        th, al = math.atan2(d.y, d.x), math.acos((r1 - r2) / d.length)
        n = 8 if m.ringan else 30
        P = []
        for i in range(n + 1):
            a = th + al + (math.tau - 2 * al) * i / n
            P.append((x1 + 0.210 + math.cos(a) * r1, y1 - 0.1125 + math.sin(a) * r1, 0))
        for i in range(n + 1):
            a = th - al + 2 * al * i / n
            P.append((x2 + 0.210 + math.cos(a) * r2, y2 - 0.1125 + math.sin(a) * r2, 0))
        tb(m, "karet", P, 0.0088, 4, 8, False, True, 1.0, (0, 0, 1), None, 40)
    with bg(m, "jarum", (0.320, 0.170, z + 0.0125)):
        jarum(m, 0.080)
    with bg(m, "laci", (0, -0.310, z)):
        # laci: muka di asal, badan di belakang (masuk ke rumah); ditarik ke arah pemain 0,10
        kt(m, "k3C:abu", (0, 0, 0.010), (0.318, 0.118, 0.012), 0.003, lo=True)
        tb(m, "k3l:krom", [(-0.055, 0.034, 0.014), (-0.055, 0.034, 0.034), (0.055, 0.034, 0.034), (0.055, 0.034, 0.014)], 0.0055, 8, 20)
        plat(m, "DOKUMEN TEKNIK", (0, -0.026, 0.016), 0.170, 0.034, 0.020, "k3l:tembaga", "tinta")
        kt(m, "k3l:gelap", (0, -0.050, -0.052), (0.296, 0.006, 0.112), 0.001)
        for s in (-1, 1):
            kt(m, "k3l:gelap", (s * 0.146, -0.022, -0.052), (0.005, 0.058, 0.112), 0.001)
        kt(m, "k3l:gelap", (0, -0.022, -0.106), (0.292, 0.058, 0.005), 0.001)
        kt(m, "k3k:sarung2", (0, -0.044, -0.050), (0.280, 0.006, 0.100), 0.001)
    titik("segel_teknik", (0, -0.350, z - 0.050))


@benda(P5, S5, "V3 panel", bobot="muka", **PANEL)
def k3_lift_panel(m):
    # panel lift barang 0,32 x 0,52 x 0,08: tiga tombol tujuan, lubang kunci untuk Dek Mesin
    z = rumah(m, 0.32, 0.52, 0.070, "k3C:muda", "k3C:gelap")
    plat(m, "LIFT BARANG", (0, 0.205, z), 0.230, 0.044, 0.026, "k3c:kuning", "tinta")
    xs, tuj = -0.072, (("HUNIAN", 0.110), ("KARANTINA", 0.010), ("MESIN", -0.090))
    for t, y in tuj:
        kt(m, "k3l:gelap", (0, y, z + 0.002), (0.256, 0.084, 0.008), 0.002, lo=True)
        cincin(m, "k3l:krom", (xs, y, z + 0.007), 0.0270, 0.0040, "z", (18, 5), (52, 12))
        bb(m, "k3p:putih", (xs, y, z + 0.004), [(0.0235, 0.0), (0.0235, 0.010), (0.0205, 0.0130), (0.0005, 0.0135)], 16, 52, "z")
        with m.halus():
            pr(m, "tinta", [(0, 0.009), (-0.009, -0.007), (0.009, -0.007)], 0.0006, "z", (xs, y, z + 0.0176), 0)
            ukir(m, t, (0.032, y + (0.0 if t != "MESIN" else 0.018), z + 0.0062), 0.0190)
        tempat_lampu(m, (0.107, y + 0.022, z + 0.006), 0.0070)
    sl(m, "k3l:kuningan", (0.030, -0.110, z + 0.007), 0.0165, 0.007, "z", 0.001, 16, 48)
    sl(m, "karet", (0.030, -0.110, z + 0.0108), 0.0068, 0.001, "z", 0, 12, 32)
    with m.halus():
        for a in (0, 120, 240):
            c, s = math.sin(math.radians(a)), math.cos(math.radians(a))
            kt(m, "karet", (0.030 + c * 0.0070, -0.110 + s * 0.0070, z + 0.0108), (0.0030, 0.0070, 0.001), 0, (0, 0, -a))
        ukir(m, "KUNCI", (0.082, -0.112, z + 0.0062), 0.0110)
    m.garis_bahaya((0, -0.165, z), 0.250, 0.026, 12)
    plat(m, "BEBAN MAKS 1200 kg", (0, -0.205, z), 0.200, 0.030, 0.0150, "kertas", "tinta")
    selang(m, 0, 0.26, 0.40)
    with bg(m, "lampu", *[(0.107, y + 0.022, z + 0.008) for _, y in tuj]):
        lampu(m, 0.0068)
    titik("kunci_lift", (0.030, -0.110, z + 0.011))


@benda(P5, S5, "V3 panel", bobot="muka", **PANEL)
def k3_segel_soket(m):
    # dudukan tiga segel 0,56 x 0,30 x 0,08; tiap ceruk berbentuk sama dengan lempengnya
    z = rumah(m, 0.56, 0.30, 0.070, "k3C:hijau", "k3C:gelap")
    plat(m, "DOKUMEN NEREID", (0, 0.112, z), 0.310, 0.036, 0.021, "k3c:hitam")
    n = 28 if m.ringan else 72
    bentuk = (("I", -0.165, PERISAI), ("II", 0.0, lingkar(0.045, n)[::-1]), ("III", 0.165, roda_gigi(0.045, 0.0375, 12)[::-1]))
    for t, x, B in bentuk:
        luar, dalam = skala(B, 1.20), skala(B, 1.045)
        k = len(B)       # bibir ceruk
        import bmesh
        bm = bmesh.new()
        R = [[bm.verts.new((px, py, zz)) for px, py in L] for L, zz in ((luar, 0.0), (luar, 0.0085), (dalam, 0.0085), (dalam, 0.0))]
        for a, b in zip(R, R[1:] + R[:1]):
            for i in range(k):
                j = (i + 1) % k
                bm.faces.new((a[i], a[j], b[j], b[i]))
        with m.grup((x, 0.012, z)):
            jadi(m, "k3l:baja", bm, Matrix(), 0, 40)
        pr(m, "karet", dalam[::-1], 0.0012, "z", (x, 0.012, z + 0.0008), 0)
        with m.halus():
            ukir(m, t, (x, 0.012, z + 0.0016), 0.026)
        for s in (-1, 1):       # penjepit
            kt(m, "k3l:kuningan", (x + s * 0.060, 0.012, z + 0.006), (0.012, 0.020, 0.012), 0.002)
        tempat_lampu(m, (x, -0.072, z), 0.0080)
    for (nm, x) in (("KEAMANAN", -0.165), ("PENELITI", 0.0), ("TEKNIK", 0.165)):
        plat(m, nm, (x, -0.112, z), 0.130, 0.026, 0.0160, "kertas", "tinta")
    selang(m, 0.20, -0.15, -0.28)
    selang(m, -0.20, -0.15, -0.28)
    with bg(m, "lampu", *[(x, -0.072, z + 0.002) for _, x, _ in bentuk]):
        lampu(m, 0.0078)
    for nm, (_, x, _) in zip(("segel_aman", "segel_ratih", "segel_teknik"), bentuk):
        titik(nm, (x, 0.012, z + 0.0020))


@benda(P5, S5, "V3 panel", bobot="muka", **PANEL)
def k3_sekering_soket(m):
    # kotak sekering konsol 0,26 x 0,38 x 0,08: dua penjepit tembaga di alas isolator, pintu terbuka ke kiri
    d = 0.050
    pr(m, "k3C:gelap", oval(0.260, 0.380, 0.012, 2 if m.ringan else 6), d, "z", (0, 0, d / 2), 0.003, lo=True)
    for s in (-1, 1):
        kt(m, "k3C:gelap", (s * 0.124, 0, d + 0.020), (0.012, 0.380, 0.044), 0.002, lo=True)
        kt(m, "k3C:gelap", (0, s * 0.184, d + 0.020), (0.240, 0.012, 0.044), 0.002, lo=True)
    kt(m, "k3p:krem", (0, 0, d + 0.004), (0.110, 0.250, 0.012), 0.003, lo=True)
    zz = d + 0.010
    for s in (-1, 1):
        kt(m, "k3l:tembaga", (0, s * 0.092, zz + 0.002), (0.050, 0.044, 0.006), 0.001)
        for q in (-1, 1):     # rahang penjepit menjepit bilah sekering dari depan dan belakang
            kt(m, "k3l:tembaga", (0, s * 0.082, zz + 0.0255 + q * 0.0058), (0.030, 0.024, 0.0030), 0.0008)
        kt(m, "k3l:tembaga", (0, s * 0.0975, zz + 0.0165), (0.030, 0.007, 0.030), 0.0010)
        for q in (-1, 1):
            baut(m, (q * 0.018, s * 0.100, zz + 0.005), 0.0045)
        tb(m, "karet", [(0, s * 0.110, zz + 0.004), (0, s * 0.140, zz + 0.012), (s * 0.060, s * 0.150, zz + 0.012), (s * 0.085, s * 0.165, zz + 0.006), (s * 0.085, s * 0.182, zz + 0.004)], 0.0060, 6, 16)
    plat(m, "63 A", (0.080, 0.060, d), 0.046, 0.030, 0.0160, "kertas", "tinta")
    plat(m, "KONSOL\nA04", (-0.080, 0.060, d), 0.052, 0.046, 0.0130, "kertas", "tinta")
    tempat_lampu(m, (0.085, -0.050, d), 0.0090)
    # pintu terbuka 105 derajat berengsel di kiri
    for y in (-0.120, 0.120):
        sl(m, "k3l:gelap", (-0.132, y, d + 0.038), 0.0065, 0.044, "y", 0.001, 8, 24)
    with m.grup((-0.134, 0, d + 0.042), (0, -105, 0)):
        kt(m, "k3C:gelap", (0.128, 0, 0), (0.250, 0.376, 0.008), 0.003, lo=True)
        m.garis_bahaya((0.128, -0.140, -0.0045), 0.200, 0.032, 8, (0, 180, 0))
        plat(m, "SEKERING KONSOL\nLIFT  -  KOMUNIKASI", (0.128, 0.080, -0.0040), 0.200, 0.066, 0.0190, "k3c:kuning", "tinta", (0, 180, 0))
        plat(m, "MATIKAN DAYA\nSEBELUM MENGGANTI", (0.128, 0.050, 0.0040), 0.180, 0.056, 0.0165, "kertas", "tinta")
        kt(m, "k3l:krom", (0.236, 0, -0.008), (0.018, 0.050, 0.012), 0.002)
    selang(m, 0.07, 0.19, 0.32)
    with bg(m, "lampu", (0.085, -0.050, d + 0.002)):
        lampu(m, 0.0088)
    titik("sekering", (0, 0, zz + 0.0255))


GELAS = ((8, -0.205, 0.095, 0.282), (5, 0.005, 0.085, 0.220), (3, 0.190, 0.072, 0.184))


@benda(P5, S5, "V3 panel", **PANEL)
def k3_takaran(m):
    # baki tiga gelas tanpa garis ukur, volume benar 8, 5, 3 liter; cairan per gelas terpisah (skala Y = isi/kapasitas)
    kt(m, "k3l:baja", (0, 0.012, 0), (0.660, 0.012, 0.260), 0.003, lo=True)
    for s in (-1, 1):
        kt(m, "k3l:baja", (0, 0.022, s * 0.127), (0.660, 0.026, 0.006), 0.002, lo=True)
        kt(m, "k3l:baja", (s * 0.327, 0.022, 0), (0.006, 0.026, 0.260), 0.002, lo=True)
        tb(m, "k3l:gelap", [(s * 0.328, 0.024, -0.055), (s * 0.352, 0.030, -0.050), (s * 0.352, 0.030, 0.050), (s * 0.328, 0.024, 0.055)], 0.0050, 6, 16)
        for z in (-0.10, 0.10):
            sl(m, "karet", (s * 0.29, 0.003, z), 0.014, 0.006, "y", 0.001, 10, 28)
    for v, x, r, h in GELAS:
        bb(m, "k3p:arang", (x, 0.018, 0), [(r + 0.010, 0.0), (r + 0.010, 0.010), (r + 0.004, 0.016), (0.0005, 0.016)], 22, 64)
        y0 = 0.036
        n = 22 if m.ringan else 64
        bb(m, "kaca", (x, y0 - 0.003, 0), [(r + 0.0040, 0.0), (r + 0.0040, h + 0.024), (r + 0.0080, h + 0.031)], n, n, tutup=False)
        cincin(m, "k3l:krom", (x, y0 + h + 0.028, 0), r + 0.0076, 0.0026, "y", (22, 5), (72, 10))
        # rangka pegangan baja: gelang dan gagang di belakang-kanan
        for y in (y0 + h * 0.86, y0 + h * 0.18):
            cincin(m, "k3l:krom", (x, y, 0), r + 0.0066, 0.0022, "y", (22, 4), (72, 10))
        with m.grup((x, 0, 0), (0, -62, 0)):
            R = r + 0.0066
            tb(m, "k3p:hitam", halus_jalur([(0, y0 + h * 0.86, -R), (0, y0 + h * 0.84, -R - 0.030), (0, y0 + h * 0.52, -R - 0.040), (0, y0 + h * 0.20, -R - 0.030), (0, y0 + h * 0.18, -R)], 2 if m.ringan else 7), 0.0070, 6, 18, True, False, 1.0, (1, 0, 0))
        # keping angka di gelang atas dan di baki
        with m.grup((x, y0 + h * 0.86, r + 0.0090)):
            pr(m, "k3c:kuning", oval(0.062, 0.040, 0.006, 2 if m.ringan else 6), 0.0024, "z", (0, 0, 0), 0.0006)
            with m.halus():
                ukir(m, "%d L" % v, (0, 0, 0.0014), 0.0290, tinta="tinta")
        with bg(m, "cairan%d" % v, (x, y0, 0)):
            m2 = [(0.0005, 0.0), (r + 0.0010, 0.0), (r + 0.0010, h), (0.0005, h)]
            bb(m, "cairan", (0, 0, 0), m2, n, n, tutup=False)


def _katup(m, warna, nama):
    """katup dinding 0,42 x 0,72: pipa tegak masuk dinding, badan katup bergelang, roda di muka"""
    T = "k3C:" + warna
    tb(m, "k3t:baja", halus_jalur([(0, 0.330, -0.002), (0, 0.330, 0.050), (0, 0.300, 0.092), (0, 0.230, 0.100)], 2 if m.ringan else 8), 0.040, 12, 36, True, False, 1.0, (1, 0, 0))
    tb(m, "k3t:baja", halus_jalur([(0, -0.330, -0.002), (0, -0.330, 0.050), (0, -0.300, 0.092), (0, -0.230, 0.100)], 2 if m.ringan else 8), 0.040, 12, 36, True, False, 1.0, (1, 0, 0))
    for s in (-1, 1):
        sl(m, "k3C:gelap", (0, s * 0.330, 0.007), 0.072, 0.014, "z", 0.002, 16, 48)
        for i in range(6):
            a = math.tau * i / 6
            baut(m, (math.cos(a) * 0.056, s * 0.330 + math.sin(a) * 0.056, 0.014), 0.0060)
        sl(m, "k3t:baja", (0, s * 0.200, 0.100), 0.040, 0.100, "y", 0.001, 14, 40)
        for y in (0.122, 0.146):
            sl(m, "k3C:gelap", (0, s * y, 0.100), 0.070, 0.020, "y", 0.002, 16, 48)
        for i in range(6):
            a = math.tau * (i + 0.5) / 6
            sl(m, "k3l:baja", (math.cos(a) * 0.056, s * 0.134, 0.100 + math.sin(a) * 0.056), 0.0070, 0.064, "y", 0.001, 6, 6)
        tb(m, T, [(0, s * 0.245, 0.100), (0, s * 0.262, 0.100)], 0.0425, 14, 40)
    # badan katup membulat, kap, batang ulir
    bb(m, T, (0, 0, 0.100), [(0.046, -0.116), (0.050, -0.085), (0.068, -0.045), (0.074, 0.0), (0.068, 0.045), (0.050, 0.085), (0.046, 0.116)], 16, 56, sudut=60)
    bb(m, T, (0, 0, 0.100), [(0.058, 0.0), (0.058, 0.070), (0.064, 0.072), (0.064, 0.086), (0.038, 0.090), (0.030, 0.120), (0.020, 0.124)], 16, 56, "z")
    for i in range(6):
        a = math.tau * i / 6
        baut(m, (math.cos(a) * 0.052, math.sin(a) * 0.052, 0.186), 0.0055)
    sl(m, "k3l:krom", (0, 0, 0.245), 0.0100, 0.070, "z", 0.001, 10, 32)
    # pelat nama dan pelat dinding
    for s in (-1, 1):
        kt(m, "k3C:gelap", (s * 0.095, -0.036, 0.100), (0.090, 0.014, 0.008), 0.001)
    with m.grup((0.150, -0.036, 0.107), (0, 0, 0)):
        kt(m, "k3c:hitam", (0, 0, 0), (0.110, 0.062, 0.006), 0.002)
        with m.halus():
            ukir(m, nama, (0, 0.010, 0.0032), 0.0230)
            ukir(m, "KOLAM R04", (0, -0.016, 0.0032), 0.0125)
    with m.grup((-0.150, -0.036, 0.107)):
        pr(m, T, lingkar(0.034, 20 if m.ringan else 56), 0.006, "z", (0, 0, 0), 0.0015)
        with m.halus():
            tb(m, "tinta:putih", [(math.cos(a) * 0.021, math.sin(a) * 0.021, 0.0033) for a in [math.radians(210 - 240 * i / 24) for i in range(25)]], 0.0022, 4, 8)
            pr(m, "tinta:putih", [(0.0105, -0.0105), (0.0290, -0.0085), (0.0170, -0.0230)], 0.0008, "z", (0, 0, 0.0033), 0)
    with bg(m, "roda", (0, 0, 0.262)):
        cincin(m, T, (0, 0, 0), 0.150, 0.0130, "z", (28, 6), (88, 16))
        with m.halus():
            for i in range(28):
                a = math.tau * i / 28
                sl(m, T, (math.cos(a) * 0.150, math.sin(a) * 0.150, 0.0115), 0.0060, 0.006, "z", 0.002, 8, 20)
        bb(m, "k3l:baja", (0, 0, 0), [(0.030, -0.014), (0.032, 0.006), (0.022, 0.014), (0.0005, 0.015)], 14, 44, "z")
        sl(m, "k3l:krom", (0, 0, 0.018), 0.0110, 0.012, "z", 0.001, 6, 6)
        for i in range(5):
            a = math.tau * i / 5 + math.pi / 2
            c, s = math.cos(a), math.sin(a)
            tb(m, T, [(c * 0.024, s * 0.024, 0.0), (c * 0.085, s * 0.085, 0.006), (c * 0.146, s * 0.146, 0.0)], [0.0125, 0.0095, 0.0110], 6, 18, True, False, 0.7, (0, 0, 1))


@benda(P5, S5, "V3 panel", **PANEL)
def k3_katup_merah(m):
    _katup(m, "merah", "MERAH")


@benda(P5, S5, "V3 panel", **PANEL)
def k3_katup_biru(m):
    _katup(m, "biru", "BIRU")


@benda(P5, S5, "V3 panel", **PANEL)
def k3_katup_kuning(m):
    _katup(m, "kuning", "KUNING")


# ------------------------------------------------------------------ stasiun ruang aman dan penyimpanan
def _cangkang(m, spec, w, d, y0, y1, t, dalam="k3p:arang", bev=0.006):
    """bak terbuka ke atas"""
    h = y1 - y0
    for s in (-1, 1):
        kt(m, spec, (0, y0 + h / 2, s * (d / 2 - t / 2)), (w, h, t), bev, lo=True)
        kt(m, spec, (s * (w / 2 - t / 2), y0 + h / 2, 0), (t, h, d - 2 * t + 0.002), bev * 0.3)
    kt(m, dalam, (0, y0 + t / 2, 0), (w - t, t, d - t), 0)


@benda(P5, S5, "V3 stasiun", bobot="muka-atas", **BESAR)
def k3_peti(m):
    # peti barang ruang aman 1,00 x 0,55 x 0,60; tutup berengsel di belakang
    O, G = "k3C:olive", "k3C:gelap"
    _cangkang(m, O, 0.960, 0.510, 0.040, 0.455, 0.022)
    for s in (-1, 1):
        kt(m, G, (0, 0.022, s * 0.190), (0.900, 0.044, 0.060), 0.006, lo=True)
        for q in (-1, 1):       # pelindung sudut
            kt(m, G, (s * 0.472, 0.250, q * 0.247), (0.052, 0.420, 0.052), 0.008, lo=True)
        # pegangan sisi
        kt(m, G, (s * 0.484, 0.300, 0), (0.010, 0.080, 0.200), 0.003)
        tb(m, "k3l:baja", [(s * 0.486, 0.312, -0.075), (s * 0.500, 0.290, -0.070), (s * 0.500, 0.270, -0.055), (s * 0.500, 0.270, 0.055), (s * 0.500, 0.290, 0.070), (s * 0.486, 0.312, 0.075)], 0.0080, 6, 18)
    for y in (0.052, 0.443):     # bingkai atas-bawah
        kt(m, G, (0, y, 0.258), (0.900, 0.026, 0.012), 0.003)
        kt(m, G, (0, y, -0.258), (0.900, 0.026, 0.012), 0.003)
        for s in (-1, 1):
            kt(m, G, (s * 0.483, y, 0), (0.012, 0.026, 0.450), 0.003)
    for x in (-0.235, 0.235):    # rusuk dan pangkal kait
        kt(m, O, (x, 0.250, 0.259), (0.040, 0.360, 0.012), 0.004, lo=True)
        kt(m, "k3l:baja", (x, 0.395, 0.270), (0.046, 0.070, 0.014), 0.003, lo=True)
        sl(m, "k3l:krom", (x, 0.412, 0.280), 0.0070, 0.052, "x", 0.001, 8, 28)
        tb(m, "k3l:krom", [(x - 0.016, 0.412, 0.284), (x - 0.016, 0.352, 0.282), (x + 0.016, 0.352, 0.282), (x + 0.016, 0.412, 0.284)], 0.0036, 6, 14)
    plat(m, "BARANG AWAK", (0, 0.300, 0.255), 0.340, 0.078, 0.046, "k3c:hitam")
    with m.halus():
        ukir(m, "JALUR KIRIM  H02 - R05 - M03", (0, 0.200, 0.2556), 0.0230)
        ukir(m, "NDR", (0, 0.120, 0.2556), 0.0600)
        for i in range(12):
            for y in (0.052, 0.443):
                sl(m, "k3l:baja", (-0.420 + i * 0.0764, y, 0.265), 0.0060, 0.004, "z", 0.001, 8, 20)
    with bg(m, "tutup", (0, 0.460, -0.255)):
        # asal di engsel belakang; badan memanjang ke +Z
        kt(m, O, (0, 0.066, 0.255), (0.980, 0.105, 0.530), 0.014, lo=True)
        kt(m, G, (0, 0.012, 0.255), (0.990, 0.020, 0.540), 0.004, lo=True)
        for x in (-0.400, 0.0, 0.400):
            kt(m, O, (x, 0.124, 0.255), (0.060, 0.016, 0.480), 0.005, lo=True)
        for s in (-1, 1):
            for q in (0, 1):
                kt(m, G, (s * 0.470, 0.068, 0.010 + q * 0.490), (0.056, 0.114, 0.056), 0.008, lo=True)
        for x in (-0.235, 0.235):
            kt(m, "k3l:baja", (x, 0.040, 0.524), (0.046, 0.052, 0.014), 0.003, lo=True)
            sl(m, "k3l:krom", (x, 0.034, 0.534), 0.0060, 0.040, "x", 0.001, 8, 28)
        for x in (-0.300, 0.300):
            sl(m, "k3l:gelap", (x, 0.004, -0.008), 0.0110, 0.120, "x", 0.001, 10, 32)
        with m.halus():
            ukir(m, "PETI", (-0.200, 0.1190, 0.280), 0.090, DATAR)
            ukir(m, "NDR", (0.200, 0.1190, 0.280), 0.090, DATAR)


@benda(P5, S5, "V3 stasiun", bobot="muka", **PANEL)
def k3_log(m):
    # perekam log gulungan ganda 0,46 x 0,46 x 0,26, asal di alas tengah; rol berputar pada sumbu Z
    pr(m, "k3C:gelap", [(-0.120, 0.012), (0.120, 0.012), (0.130, 0.030), (0.130, 0.120), (0.092, 0.170), (0.092, 0.445), (0.082, 0.455), (-0.110, 0.455), (-0.120, 0.445)], 0.440, "x", (0, 0, 0), 0.006, lo=True)
    for s in (-1, 1):
        kt(m, "kayu:tua", (s * 0.224, 0.236, -0.013), (0.012, 0.446, 0.226), 0.004, lo=True)
        for z in (-0.085, 0.085):
            sl(m, "karet", (s * 0.180, 0.006, z), 0.016, 0.014, "y", 0.002, 10, 28)
    kt(m, "k3l:baja", (0, 0.315, 0.0925), (0.412, 0.252, 0.005), 0.002)
    xs = ((-0.104, 0.336), (0.104, 0.336))
    for x, y in xs:
        sl(m, "k3l:gelap", (x, y, 0.098), 0.034, 0.010, "z", 0.002, 16, 48)
        sl(m, "k3l:krom", (x, y, 0.112), 0.0060, 0.036, "z", 0.001, 8, 24)
    # kepala baca dan jalur pita
    kt(m, "k3p:hitam", (0, 0.222, 0.106), (0.092, 0.048, 0.024), 0.004, lo=True)
    with m.halus():
        ukir(m, "NADIR", (0, 0.222, 0.1182), 0.015)
    for s in (-1, 1):
        sl(m, "k3l:krom", (s * 0.074, 0.232, 0.108), 0.0085, 0.028, "z", 0.001, 12, 32)
        kt(m, "k3P:coklat", (s * 0.123, 0.268, 0.110), (0.0012, 0.120, 0.010), 0, (0, 0, -s * 49.8))
        kt(m, "k3P:coklat", (s * 0.058, 0.2255, 0.110), (0.030, 0.0012, 0.010), 0)
    # layar kecil dan tombol pada bidang miring/tegak bawah
    kt(m, "k3p:hitam", (-0.125, 0.074, 0.131), (0.134, 0.062, 0.006), 0.002, lo=True)
    m.kotak("layar:hijau", (-0.125, 0.074, 0.1345), (0.116, 0.046, 0.002), 0.0005)
    for i, sp in enumerate(("k3p:putih", "k3p:putih", "k3p:putih", "k3p:merah")):
        kt(m, sp, (0.010 + i * 0.040, 0.068, 0.138), (0.032, 0.026, 0.018), 0.003, lo=True)
    with m.halus():
        for i, t in enumerate(("MUNDUR", "PUTAR", "MAJU", "REKAM")):
            ukir(m, t, (0.010 + i * 0.040, 0.092, 0.1304), 0.0080)
        for i in range(9):
            kt(m, "karet", (0.180, 0.050 + i * 0.006, 0.1300), (0.036, 0.0028, 0.0012), 0)
    plat(m, "PEREKAM LOG", (0, 0.146, 0.1115), 0.220, 0.034, 0.0215, "k3c:kuning", "tinta", (-37, 0, 0))
    # mikrofon bertangkai di sisi kanan
    tb(m, "k3l:gelap", halus_jalur([(0.195, 0.112, 0.120), (0.198, 0.150, 0.160), (0.196, 0.200, 0.180), (0.190, 0.232, 0.180)], 2 if m.ringan else 6), 0.0042, 6, 16)
    bb(m, "k3p:hitam", (0.190, 0.226, 0.180), [(0.0070, 0.0), (0.0110, 0.006), (0.0125, 0.026), (0.0100, 0.036), (0.0005, 0.040)], 10, 36, sudut=60)
    tb(m, "k3p:hitam", halus_jalur([(-0.090, 0.445, -0.045), (-0.086, 0.480, -0.045), (0.086, 0.480, -0.045), (0.090, 0.445, -0.045)], 2 if m.ringan else 6), 0.0075, 6, 18, True, False, 1.0, (0, 0, 1))
    with bg(m, "rol", *[(x, y, 0.110) for x, y in xs]):
        # rol pita: dua piringan berlubang tiga, gulungan cokelat, hub
        n = 26 if m.ringan else 88
        for z in (-0.0072, 0.0072):
            sl(m, "k3l:baja", (0, 0, z), 0.0940, 0.0020, "z", 0.0004, n, n)
        sl(m, "k3P:coklat", (0, 0, 0), 0.0700, 0.0120, "z", 0, n, n)
        with m.halus():
            for i in range(3):
                a = math.radians(90 + 120 * i)
                L = [(math.cos(a + math.radians(t)) * 0.0840, math.sin(a + math.radians(t)) * 0.0840) for t in range(-40, 41, 5)]
                L += [(math.cos(a + math.radians(t)) * 0.0340, math.sin(a + math.radians(t)) * 0.0340) for t in range(28, -29, -8)]
                pr(m, "k3P:coklat", L[::-1], 0.0006, "z", (0, 0, 0.0083), 0)
        bb(m, "k3p:arang", (0, 0, 0.0070), [(0.0230, 0.0), (0.0220, 0.0060), (0.0120, 0.0080), (0.0110, 0.0040), (0.0005, 0.0040)], 14, 44, "z")
        for i in range(3):
            a = math.radians(30 + 120 * i)
            kt(m, "k3l:krom", (math.cos(a) * 0.0150, math.sin(a) * 0.0150, 0.0145), (0.0120, 0.0040, 0.0030), 0.0008, (0, 0, 30 + 120 * i))


def _lemari(m, w, h, d, t, spec, bingkai, y0=0.0, rak=()):
    """kotak bermuka terbuka ke +Z; asal alas, punggung di z=0"""
    kt(m, spec, (0, y0 + h / 2, t / 2 + 0.001), (w - 0.006, h - 0.006, t), 0.002)
    for s in (-1, 1):
        kt(m, spec, (s * (w / 2 - t / 2), y0 + h / 2, d / 2), (t, h, d), 0.004, lo=True)
        kt(m, spec, (0, y0 + (h - t / 2 if s > 0 else t / 2), d / 2), (w - 2 * t + 0.002, t, d), 0.002)
    for y in rak:
        kt(m, bingkai, (0, y0 + y, (d - 0.03) / 2 + t / 2), (w - 2 * t + 0.002, 0.006, d - 0.03 - t), 0.001)


@benda(P5, S5, "V3 stasiun", bobot="muka", **PANEL)
def k3_brankas(m):
    # brankas klinik 0,50 x 0,60 x 0,44; asal di alas, punggung menempel dinding; engsel daun di kiri pemain
    B = "k3C:abu"
    d = 0.400
    _lemari(m, 0.500, 0.570, d, 0.045, B, "k3l:baja", 0.030, (0.300,))
    for s in (-1, 1):
        kt(m, "k3C:gelap", (s * 0.195, 0.016, 0.200), (0.070, 0.032, 0.340), 0.004, lo=True)
        # lapisan dalam dan lubang baut
        kt(m, "k3p:arang", (s * 0.2035, 0.315, 0.215), (0.004, 0.470, 0.330), 0)
    kt(m, "k3p:arang", (0, 0.315, 0.047), (0.405, 0.470, 0.004), 0)
    for y in (0.180, 0.315, 0.450):
        sl(m, "karet", (0.2010, y, 0.360), 0.0130, 0.003, "x", 0, 12, 32)
    for y in (0.130, 0.500):
        sl(m, "k3l:gelap", (-0.243, y, d + 0.012), 0.0150, 0.090, "y", 0.002, 12, 36)
    with bg(m, "daun", (-0.243, 0.315, d + 0.012)):
        # asal di engsel; daun memanjang ke +X (kanan pemain)
        cx = 0.243
        kt(m, B, (cx, 0, 0.016), (0.470, 0.540, 0.040), 0.006, lo=True)
        kt(m, "k3l:baja", (cx + 0.004, 0, -0.022), (0.390, 0.460, 0.038), 0.004, lo=True)
        for y in (-0.135, 0, 0.135):
            sl(m, "k3l:krom", (cx + 0.196, y, -0.028), 0.0110, 0.030, "x", 0.002, 12, 32)
        for y in (-0.185, 0.185):
            kt(m, "k3l:gelap", (0.030, y, 0.018), (0.060, 0.070, 0.046), 0.004, lo=True)
        pr(m, "k3C:gelap", oval(0.380, 0.450, 0.020, 2 if m.ringan else 6), 0.006, "z", (cx, 0, 0.038), 0.002)
        # gelang piringan kode dan petunjuk nol
        bb(m, "k3l:gelap", (cx, 0.115, 0.040), [(0.074, 0.0), (0.074, 0.006), (0.068, 0.010), (0.060, 0.010), (0.058, 0.002)], 24, 72, "z")
        pr(m, "k3c:merah", [(0, -0.008), (-0.007, 0.007), (0.007, 0.007)], 0.004, "z", (cx, 0.193, 0.042), 0.0006)
        # jendela empat angka dan gagang putar
        kt(m, "k3l:gelap", (cx, 0.005, 0.043), (0.150, 0.040, 0.008), 0.002, lo=True)
        with m.halus():
            for i in range(4):
                kt(m, "k3p:putih", (cx - 0.051 + i * 0.034, 0.005, 0.0475), (0.026, 0.028, 0.001), 0.0002)
                kt(m, "tinta", (cx - 0.051 + i * 0.034, 0.005, 0.0483), (0.014, 0.003, 0.0006), 0)
        sl(m, "k3l:gelap", (cx, -0.100, 0.046), 0.034, 0.014, "z", 0.002, 18, 52)
        sl(m, "k3l:krom", (cx, -0.100, 0.064), 0.0140, 0.030, "z", 0.002, 12, 36)
        for i in range(3):
            a = math.radians(90 + 120 * i)
            c, s_ = math.cos(a), math.sin(a)
            sl(m, "k3l:krom", (cx + c * 0.030, -0.100 + s_ * 0.030, 0.070), 0.0062, 0.052, "x", 0.001, 8, 24, None, (0, 0, math.degrees(a)))
            sl(m, "k3p:hitam", (cx + c * 0.062, -0.100 + s_ * 0.062, 0.070), 0.0110, 0.022, "x", 0.004, 10, 32, None, (0, 0, math.degrees(a)))
        plat(m, "BRANKAS OBAT\nTANGGAL LALU BULAN", (cx, -0.193, 0.041), 0.230, 0.042, 0.0150, "kertas", "tinta")
        plat(m, "KLINIK H06", (cx, 0.2475, 0.036), 0.150, 0.026, 0.0180, "k3c:hitam")
    with bg(m, "putar", (0.0, 0.430, d + 0.012 + 0.043)):
        # piringan kode 0..90, berputar pada sumbu Z
        n = 30 if m.ringan else 96
        bb(m, "k3p:hitam", (0, 0, 0), [(0.057, 0.0), (0.057, 0.007), (0.052, 0.010), (0.030, 0.010), (0.027, 0.028), (0.024, 0.031), (0.0005, 0.031)], n, 96, "z")
        with m.halus():
            for i in range(50):
                a = math.tau * i / 50
                p = 0.0085 if i % 5 == 0 else 0.0045
                kt(m, "tinta:putih", (math.sin(a) * (0.0515 - p / 2), math.cos(a) * (0.0515 - p / 2), 0.0102), (0.0011, p, 0.0006), 0, (0, 0, -math.degrees(a)))
            for i in range(10):
                a = math.tau * i / 10
                ukir(m, str(i * 10), (math.sin(a) * 0.0370, math.cos(a) * 0.0370, 0.0102), 0.0095, (0, 0, -math.degrees(a)))
            for i in range(28):
                a = math.tau * i / 28
                kt(m, "k3p:hitam", (math.cos(a) * 0.0285, math.sin(a) * 0.0285, 0.0200), (0.0030, 0.0026, 0.0160), 0.0008, (0, 0, math.degrees(a)))
    titik("isi_atas", (0, 0.335, 0.200))
    titik("isi_bawah", (0, 0.076, 0.200))


@benda(P5, S5, "V3 stasiun", bobot="muka", **PANEL)
def k3_loker(m):
    # loker kecil 0,35 x 0,45 x 0,30; asal di alas, punggung menempel dinding; engsel di kiri pemain
    B = "k3C:biru"
    d = 0.282
    _lemari(m, 0.350, 0.450, d, 0.012, B, "k3l:gelap", 0.0, (0.225,))
    for y in (0.090, 0.360):
        sl(m, "k3l:gelap", (-0.169, y, d + 0.006), 0.0065, 0.060, "y", 0.001, 8, 28)
    kt(m, "k3l:gelap", (0.155, 0.225, d - 0.020), (0.012, 0.050, 0.010), 0.001)
    with bg(m, "daun", (-0.169, 0.225, d + 0.006)):
        cx = 0.169
        kt(m, B, (cx, 0, 0.002), (0.336, 0.440, 0.012), 0.003, lo=True)
        kt(m, B, (cx, 0, -0.008), (0.300, 0.404, 0.010), 0.002)
        pr(m, B, oval(0.270, 0.300, 0.012, 2 if m.ringan else 6), 0.004, "z", (cx, -0.040, 0.0095), 0.002)
        for i in range(4):          # sirip udara
            kt(m, "karet", (cx, 0.190 - i * 0.014, 0.0083), (0.150, 0.005, 0.0012), 0)
            kt(m, B, (cx, 0.1935 - i * 0.014, 0.0110), (0.154, 0.004, 0.008), 0.0010, (28, 0, 0))
        kt(m, "k3l:krom", (cx + 0.128, -0.005, 0.0125), (0.034, 0.078, 0.010), 0.002, lo=True)
        sl(m, "k3l:kuningan", (cx + 0.128, -0.022, 0.0190), 0.0105, 0.006, "z", 0.001, 14, 40)
        kt(m, "karet", (cx + 0.128, -0.022, 0.0224), (0.0020, 0.0095, 0.0010), 0)
        kt(m, "k3l:gelap", (cx + 0.128, 0.016, 0.0240), (0.012, 0.030, 0.016), 0.003)
        plat(m, "LOKER AWAK", (cx - 0.020, 0.060, 0.0115), 0.170, 0.034, 0.0200, "kertas", "tinta")
        with m.halus():
            ukir(m, "NDR", (cx - 0.020, -0.090, 0.0117), 0.060)
    titik("isi_atas", (0, 0.230, 0.140))
    titik("isi_bawah", (0, 0.014, 0.140))


@benda(P5, S5, "V3 stasiun", bobot="muka", **BESAR)
def k3_akumulator(m):
    # akumulator tekanan 1,20 x 0,90 x 1,80: tiga tabung biru, pipa penghubung, panel depan bertuas
    G, K = "k3C:gelap", "k3C:kuning"
    for z in (-0.390, 0.390):
        kt(m, G, (0, 0.050, z), (1.200, 0.100, 0.110), 0.010, lo=True)
    for x in (-0.540, 0, 0.540):
        kt(m, G, (x, 0.080, 0), (0.110, 0.060, 0.700), 0.006)
    kt(m, G, (0, 0.118, 0), (1.160, 0.016, 0.860), 0.003)
    for x in (-0.555, 0.555):
        for z in (-0.390, 0.340):
            kt(m, K, (x, 0.860, z), (0.060, 1.480, 0.060), 0.008, lo=True)
        kt(m, K, (x, 1.580, -0.025), (0.060, 0.060, 0.680), 0.008)
        kt(m, K, (x, 0.700, -0.025), (0.050, 0.050, 0.680), 0.006)
    for z in (-0.390, 0.340):
        kt(m, K, (0, 1.580, z), (1.060, 0.060, 0.060), 0.008, lo=True)
    for x in (-0.345, 0.0, 0.345):
        bb(m, "k3C:biru", (x, 0.124, -0.090), [(0.110, 0.0), (0.118, 0.030), (0.150, 0.050), (0.158, 0.090), (0.158, 1.180), (0.145, 1.250), (0.105, 1.305), (0.060, 1.330), (0.045, 1.335)], 20, 64, sudut=45)
        for y in (0.420, 1.080):
            sl(m, "k3l:baja", (x, y, -0.090), 0.1640, 0.040, "y", 0.002, 20, 64)
            kt(m, "k3l:baja", (x, y, -0.300), (0.070, 0.036, 0.120), 0.003)
        bb(m, "k3l:baja", (x, 1.450, -0.090), [(0.046, 0.0), (0.046, 0.040), (0.066, 0.042), (0.066, 0.062), (0.040, 0.064), (0.040, 0.200)], 14, 44)
        for i in range(6):
            a = math.tau * i / 6
            sl(m, "k3l:gelap", (x + math.cos(a) * 0.054, 1.516, -0.090 + math.sin(a) * 0.054), 0.0080, 0.014, "y", 0.001, 6, 6)
        with m.halus():
            m.garis_bahaya((x, 0.300, 0.0690), 0.09, 0.05, 3)
    kt(m, "k3C:gelap", (0, 0.700, -0.395), (1.060, 0.050, 0.040), 0.006)
    for y in (0.420, 1.080):
        kt(m, "k3C:gelap", (0, y, -0.372), (1.080, 0.060, 0.040), 0.006)
    # pipa pengumpul di atas
    sl(m, "k3t:baja", (0, 1.690, -0.090), 0.0480, 1.020, "x", 0.002, 14, 44)
    for x in (-0.510, 0.510):
        sl(m, "k3C:gelap", (x, 1.690, -0.090), 0.0780, 0.030, "x", 0.003, 16, 48)
    for x in (-0.345, 0, 0.345):
        sl(m, "k3C:gelap", (x, 1.690, -0.090), 0.0560, 0.120, "x", 0.004, 14, 44)
    tb(m, "k3t:baja", halus_jalur([(0.170, 1.690, -0.060), (0.170, 1.690, 0.140), (0.170, 1.620, 0.225), (0.170, 1.450, 0.235), (0.170, 1.300, 0.235)], 2 if m.ringan else 7), 0.0270, 8, 28, True, False, 1.0, (1, 0, 0))
    # panel depan
    kt(m, "k3C:abu", (0, 1.000, 0.290), (0.780, 0.640, 0.110), 0.010, lo=True)
    for s in (-1, 1):
        kt(m, G, (s * 0.455, 1.200, 0.305), (0.150, 0.050, 0.030), 0.004)
        kt(m, G, (s * 0.455, 0.800, 0.305), (0.150, 0.050, 0.030), 0.004)
        for y in (0.710, 1.290):
            baut(m, (s * 0.360, y, 0.345), 0.012)
    plat(m, "AKUMULATOR REL HANGGAR", (0, 1.265, 0.345), 0.600, 0.070, 0.0400, "k3c:hitam")
    for x, t in ((-0.240, "TEKANAN"), (0.0, "ALIRAN")):
        jam(m, (x, 1.110, 0.345), 0.090, (0, 1, 2, 3, 4), -70, 70, (0, 40), (40, 72), t, 1, 0.026)
        with m.grup((x, 1.110, 0.3585), (0, 0, 62)):
            jarum(m, 0.090)
    m.garis_bahaya((-0.120, 0.735, 0.345), 0.440, 0.050, 12)
    plat(m, "1  BUKA TIGA KATUP UAP\n2  TARIK TUAS", (-0.120, 0.880, 0.345), 0.420, 0.100, 0.0330, "kertas", "tinta")
    # rumah tuas di kanan pemain
    kt(m, "k3l:gelap", (0.245, 0.940, 0.352), (0.170, 0.420, 0.020), 0.005, lo=True)
    kt(m, "karet", (0.245, 0.970, 0.3630), (0.034, 0.300, 0.004), 0)
    for s in (-1, 1):
        kt(m, "k3l:baja", (0.245 + s * 0.034, 0.810, 0.380), (0.016, 0.070, 0.050), 0.004, lo=True)
    with m.halus():
        ukir(m, "ISI", (0.310, 0.900, 0.3622), 0.026)
        ukir(m, "MATI", (0.245, 1.135, 0.3622), 0.020)
    with bg(m, "tuas", (0.245, 0.810, 0.388)):
        # asal di poros bawah; tegak = mati, ditarik ke arah pemain dan turun = hidup
        sl(m, "k3l:gelap", (0, 0, 0), 0.0190, 0.110, "x", 0.002, 14, 40)
        bb(m, "k3l:krom", (0, 0, 0), [(0.0150, 0.0), (0.0130, 0.060), (0.0120, 0.270)], 12, 36)
        sl(m, "k3p:merah", (0, 0.290, 0), 0.0215, 0.150, "x", 0.006, 14, 44, lob=True)


# ------------------------------------------------------------------ pintu dan penghalang
def _roda_pintu(m, x, y, z, s, R, spec="k3l:baja"):
    cincin(m, spec, (x, y, z), R, 0.0125, "z", (24, 6), (80, 14))
    for i in range(3):
        a = math.radians(90 + 120 * i)
        tb(m, spec, [(x, y, z - s * 0.01), (x + math.cos(a) * R, y + math.sin(a) * R, z)], 0.0090, 6, 18)
    sl(m, spec, (x, y, z - s * 0.030), 0.0240, 0.070, "z", 0.003, 14, 40)


@benda(P5, S5, "V3 pintu", bobot="dua", **BESAR)
def k3_pintu(m):
    # daun pintu sayap 1,80 x 2,60 x 0,08 (roda dan rusuk menonjol sampai 0,17); dua muka, asal di tengah bawah
    with bg(m, "daun", (0, 0, 0)):
        kt(m, "k3C:abu", (0, 1.300, 0), (1.796, 2.596, 0.060), 0.006, lo=True)
        for s in (-1, 1):
            z = s * 0.034
            for x in (-0.855, 0.855):
                kt(m, "k3C:gelap", (x, 1.300, z), (0.090, 2.596, 0.012), 0.003)
            for y in (0.050, 1.300, 2.550):
                kt(m, "k3C:gelap", (0, y, z), (1.624, 0.096, 0.012), 0.003)
            for y, h in ((0.675, 1.090), (1.925, 1.090)):       # bidang cekung bertepi
                pr(m, "k3C:toska", oval(1.500, h, 0.060, 2 if m.ringan else 8), 0.012, "z", (0, y, s * 0.031), 0.005, lo=True)
            for x in (-0.420, 0.420):
                kt(m, "k3C:gelap", (x, 0.675, s * 0.044), (0.070, 1.060, 0.020), 0.006, lo=True)
            _roda_pintu(m, 0.0, 1.300, s * 0.076, s, 0.125)
            kt(m, "k3C:gelap", (0, 1.300, s * 0.046), (0.230, 0.180, 0.016), 0.006, lo=True)
            for q in (-1, 1):                                   # batang pengunci mendatar
                sl(m, "k3l:baja", (q * 0.480, 1.300, s * 0.050), 0.0160, 0.740, "x", 0.002, 10, 32)
                for x in (0.300, 0.700):
                    kt(m, "k3C:gelap", (q * x, 1.300, s * 0.050), (0.050, 0.070, 0.036), 0.005)
            yaw = 0 if s > 0 else 180
            m.garis_bahaya((0, 0.050, s * 0.0405), 1.600, 0.070, 22, (0, yaw, 0))
            plat(m, "PINTU KEDAP\nTUTUP KEMBALI", (0, 2.080, s * 0.0375), 0.520, 0.170, 0.0560, "k3c:kuning", "tinta", (0, yaw, 0))
            with m.halus():
                for x in (-0.855, 0.855):
                    for i in range(12):
                        baut(m, (x, 0.130 + i * 0.213, z + 0.006), 0.012) if s > 0 else sl(m, "k3l:baja", (x, 0.130 + i * 0.213, z - 0.010), 0.012, 0.010, "z", 0.002, 6, 6)
                ukir(m, "NDR", (0, 1.740, s * 0.0375), 0.150, (0, yaw, 0))


@benda(P5, S5, "V3 pintu", bobot="dua", **BESAR)
def k3_pintu_berat(m):
    # daun pintu berat sarang 3,00 x 3,00 x 0,14 (rusuk dan roda menonjol sampai 0,26); dua muka, asal di tengah bawah
    with bg(m, "daun", (0, 0, 0)):
        kt(m, "k3C:gelap", (0, 1.500, 0), (2.996, 2.996, 0.100), 0.010, lo=True)
        for s in (-1, 1):
            for x in (-1.420, 1.420):
                kt(m, "k3C:abu", (x, 1.500, s * 0.058), (0.156, 2.996, 0.024), 0.006, lo=True)
            for y in (0.080, 2.920):
                kt(m, "k3C:abu", (0, y, s * 0.058), (2.684, 0.156, 0.024), 0.006, lo=True)
            for x in (-0.760, 0.760):
                kt(m, "k3C:oranye", (x, 1.500, s * 0.070), (0.180, 2.684, 0.050), 0.014, lo=True)
            for y in (0.720, 2.280):
                kt(m, "k3C:abu", (0, y, s * 0.062), (2.684, 0.120, 0.036), 0.010, lo=True)
            sl(m, "k3C:abu", (0, 1.500, s * 0.064), 0.430, 0.050, "z", 0.010, 28, 88, lob=True)
            _roda_pintu(m, 0, 1.500, s * 0.150, s, 0.260)
            for i in range(8):                       # baji pengunci di sekeliling
                a = math.tau * i / 8
                c, q = math.cos(a), math.sin(a)
                kt(m, "k3l:baja", (c * 0.350, 1.500 + q * 0.350, s * 0.096), (0.110, 0.050, 0.030), 0.006, (0, 0, math.degrees(a)))
            for q in (-1, 1):
                sl(m, "k3l:baja", (q * 0.980, 1.500, s * 0.084), 0.0380, 0.860, "x", 0.004, 12, 40)
                kt(m, "k3C:gelap", (q * 1.180, 1.500, s * 0.084), (0.120, 0.150, 0.064), 0.008, lo=True)
            yaw = 0 if s > 0 else 180
            for y in (0.080, 2.920):
                m.garis_bahaya((0, y, s * 0.0705), 2.640, 0.110, 24, (0, yaw, 0))
            plat(m, "M06  AKUMULATOR", (0, 2.560, s * 0.0505), 1.160, 0.240, 0.125, "k3c:kuning", "tinta", (0, yaw, 0))
            plat(m, "JANGAN MEMBALAS KETUKAN", (0, 0.440, s * 0.0505), 1.160, 0.150, 0.066, "k3c:hitam", "tinta:putih", (0, yaw, 0))
            with m.halus():
                for x in (-1.420, 1.420):
                    for i in range(14):
                        sl(m, "k3l:baja", (x, 0.110 + i * 0.2140, s * 0.074), 0.020, 0.014, "z", 0.003, 6, 6)
                for x in (-0.760, 0.760):
                    for i in range(12):
                        for q in (-1, 1):
                            sl(m, "k3l:baja", (x + q * 0.060, 0.250 + i * 0.2270, s * 0.097), 0.013, 0.010, "z", 0.002, 6, 6)


@benda(1500, 512, "V3 pintu", bobot="muka", **BESAR)
def k3_palang(m):
    # palang melintang 1,80 x 0,30 x 0,13; punggung di z = 0 menempel daun, asal di tengah
    kt(m, "k3C:oranye", (0, 0, 0.078), (1.800, 0.120, 0.060), 0.008, lo=True)
    for s in (-1, 1):
        m.garis_bahaya((s * 0.380, 0, 0.108), 0.420, 0.100, 6)
        x = s * 0.700
        kt(m, "k3C:gelap", (x, 0, 0.007), (0.160, 0.300, 0.014), 0.004, lo=True)      # pelat dan rahang U
        kt(m, "k3C:gelap", (x, -0.074, 0.066), (0.110, 0.024, 0.118), 0.004, lo=True)
        kt(m, "k3C:gelap", (x, 0.074, 0.030), (0.110, 0.024, 0.046), 0.004)
        kt(m, "k3C:gelap", (x, -0.036, 0.118), (0.110, 0.098, 0.018), 0.004, lo=True)
        for y in (-0.125, 0.125):
            for q in (-1, 1):
                baut(m, (x + q * 0.052, y, 0.014), 0.012)
        kt(m, "k3C:gelap", (s * 0.892, 0, 0.078), (0.022, 0.132, 0.072), 0.004)
    tb(m, "k3l:baja", [(-0.070, 0.0, 0.106), (-0.070, 0.0, 0.146), (0.070, 0.0, 0.146), (0.070, 0.0, 0.106)], 0.0110, 8, 22)
    with m.halus():
        ukir(m, "ANGKAT", (0, -0.038, 0.1085), 0.034, tinta="tinta:putih")


@benda(5000, S5, "V3 pintu", ulur=0.045)
def k3_karang(m):
    # pertumbuhan karang menutup bukaan 1,90 x 2,60, tebal sekitar 0,5; asal di lantai tengah, kedua sisi tertutup
    rng = random.Random(41)
    W, H = 0.95, 2.60
    kap = []
    jepit = lambda p, r: Vector((max(-W + r, min(W - r, p[0])), max(r * 0.8, min(H - r, p[1])), max(-0.27, min(0.27, p[2]))))
    # lembar jaringan: rusuk mendatar rapat dan bergelombang sehingga bukaan tertutup penuh
    for j in range(20):
        y = 0.07 + (H - 0.14) * j / 19
        P = [jepit((-W + 2 * W * i / 7, y + rng.uniform(-0.08, 0.08), 0.05 * math.sin(i * 1.3 + j * 0.45) + rng.uniform(-0.03, 0.03)), 0.09) for i in range(8)]
        q = [rng.uniform(0.095, 0.135) for _ in P]
        for i in range(7):
            kap.append((tuple(P[i]), q[i], tuple(P[i + 1]), q[i + 1]))
    # gumpalan berbagai ukuran, padat di tepi bukaan dan jarang di tengah
    for k in range(64):
        s = 1 if k % 2 else -1
        r = 0.05 + 0.13 * rng.random() ** 2
        x = rng.choice((-1, 1)) * W * (1 - rng.random() ** 1.8)
        p = jepit((x, rng.uniform(0, H), s * rng.uniform(0.04, 0.12)), r)
        q = jepit((p.x + rng.uniform(-0.12, 0.12), p.y + rng.uniform(-0.16, 0.16), p.z), r)
        kap.append((tuple(p), r, tuple(q), r * rng.uniform(0.6, 0.95)))
    # sulur tebal merambat dari lantai dan sisi, berakhir meruncing
    for k in range(22):
        s = 1 if k % 2 else -1
        if k < 12:
            p, a = Vector((rng.uniform(-0.85, 0.85), 0.05, s * 0.15)), Vector((rng.uniform(-0.4, 0.4), 1, 0))
        else:
            q = rng.choice((-1, 1))
            p, a = Vector((q * 0.88, rng.uniform(0.6, 2.4), s * 0.13)), Vector((-q, rng.uniform(-0.3, 0.7), 0))
        r, n = rng.uniform(0.040, 0.075), rng.randint(9, 17)
        for i in range(n):
            a = (a + Vector((rng.uniform(-0.45, 0.45), rng.uniform(-0.25, 0.35), 0))).normalized()
            t = jepit(p + a * 0.105 + Vector((0, 0, s * rng.uniform(-0.02, 0.025))), r)
            t.z = s * max(0.11, abs(t.z))
            r2 = r * 0.93
            kap.append((tuple(p), r, tuple(t), r2))
            if rng.random() < 0.28:
                b = (a + Vector((rng.uniform(-1, 1), rng.uniform(-0.2, 1), s * 0.9))).normalized()
                u = jepit(t + b * 0.12, r2 * 0.6)
                kap.append((tuple(t), r2 * 0.75, tuple(u), r2 * 0.55))
                kap.append((tuple(u), r2 * 0.55, tuple(jepit(u + b * 0.08 + Vector((0, 0.05, 0)), r2 * 0.4)), r2 * 0.38))
            p, r = t, r2
    daging(m, "k3karang:", kap, 0.022 if m.ringan else 0.011, 2450, 0.022)
    # karang rak pucat bertumpuk dan tabung daging, bergerombol
    for g in range(7):
        s = 1 if g % 2 else -1
        gx, gy = rng.uniform(-0.70, 0.70), 0.30 + 2.0 * ((g * 0.37) % 1.0)
        for k in range(2):
            r = rng.uniform(0.095, 0.175) * (1 - 0.2 * k)
            with m.grup((gx + rng.uniform(-0.08, 0.08), gy + k * 0.085, s * (0.145 + rng.uniform(0, 0.03))), (rng.uniform(-10, 14) * s, rng.uniform(0, 90), rng.uniform(-10, 10))):
                q = [(r * 0.20, -0.055), (r * 0.76, -0.018), (r, 0.006), (r * 0.90, 0.014), (r * 0.30, 0.002)]
                _rak(m, q, rng.uniform(0, 9))
    for g in range(4):
        s = 1 if g % 2 else -1
        gx, gy = rng.uniform(-0.75, 0.75), 0.25 + 2.1 * ((g * 0.41 + 0.2) % 1.0)
        for k in range(3):
            r = rng.uniform(0.022, 0.044)
            with m.grup((gx + rng.uniform(-0.09, 0.09), gy + rng.uniform(-0.09, 0.09), s * 0.150), (s * 90 + rng.uniform(-25, 25), 0, rng.uniform(-25, 25))):
                bb(m, "k3karang:daging", (0, 0, 0), [(r * 1.4, -0.03), (r, 0.030), (r * 0.8, 0.070), (r * 1.1, 0.088), (r * 0.65, 0.086), (r * 0.3, 0.040)], 7, 28, sudut=70)


def _rak(m, q, fasa):
    """piringan karang bertepi berombak"""
    import bmesh
    n = 11 if m.ringan else 55
    bm = bmesh.new()
    R = []
    for r, h in q:
        L = []
        for i in range(n):
            a = math.tau * i / n
            g = 1 + 0.16 * math.sin(3 * a + fasa) + 0.08 * math.sin(5 * a + 2 * fasa)
            L.append(bm.verts.new((r * g * math.cos(a), h + r * 0.12 * math.sin(4 * a + fasa), r * g * math.sin(a))))
        R.append(L)
    for a, b in zip(R, R[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(R[0])
    bm.faces.new(R[-1])
    jadi(m, "k3karang:pucat", bm, Matrix(), 0, 70)


@benda(3600, 1024, "V3 sarang", ulur=0.045, balik=False)
def k3_sarang(m):
    # sarang karang di lantai, garis tengah sekitar 1,3 tinggi 1,0: gundukan daging dengan mulut terbuka dan kantung telur menyala
    rng = random.Random(7)
    kap = []
    for i in range(9):       # gundukan
        a = math.tau * i / 9
        r = rng.uniform(0.15, 0.21)
        p = (0.27 * math.cos(a), 0.10, 0.27 * math.sin(a))
        q = (0.19 * math.cos(a + 0.3), rng.uniform(0.40, 0.56), 0.19 * math.sin(a + 0.3))
        kap.append((p, r, q, r * 0.55))
        # bibir mulut menjulur ke luar
        u = (0.33 * math.cos(a + 0.4), q[1] + rng.uniform(0.16, 0.34), 0.33 * math.sin(a + 0.4))
        kap.append((q, r * 0.50, u, 0.028))
    kap.append(((0, 0.05, 0), 0.26, (0, 0.24, 0), 0.20))
    for i in range(13):      # sulur merambat di lantai
        a = math.tau * i / 13 + rng.uniform(-0.2, 0.2)
        p, r, d = Vector((0.30 * math.cos(a), 0.05, 0.30 * math.sin(a))), rng.uniform(0.055, 0.080), Vector((math.cos(a), 0, math.sin(a)))
        for k in range(rng.randint(3, 5)):
            d = (d + Vector((rng.uniform(-0.5, 0.5), 0, rng.uniform(-0.5, 0.5)))).normalized()
            t = p + d * 0.10
            t.y = max(0.012, 0.045 - 0.010 * k)
            kap.append((tuple(p), r, tuple(t), r * 0.76))
            p, r = t, r * 0.76
    daging(m, "k3karang:daging", kap, 0.020 if m.ringan else 0.010, 2300, 0.020)
    for g in range(6):       # karang pucat di lereng
        a = math.tau * g / 6 + 0.25
        with m.grup((0.36 * math.cos(a), 0.22 + 0.05 * (g % 3), 0.36 * math.sin(a)), (rng.uniform(-22, 22), -math.degrees(a), -28)):
            r = rng.uniform(0.09, 0.14)
            _rak(m, [(r * 0.20, -0.055), (r * 0.76, -0.018), (r, 0.006), (r * 0.90, 0.014), (r * 0.30, 0.002)], rng.uniform(0, 9))
    with bg(m, "telur", (0, 0, 0)):      # kantung telur menyala di dalam mulut dan di lereng
        titik_ = [(0.0, 0.50, 0.0, 0.110), (0.105, 0.44, 0.045, 0.075), (-0.095, 0.45, 0.065, 0.070), (0.01, 0.43, -0.115, 0.078)]
        titik_ += [(0.40 * math.cos(a), 0.26, 0.40 * math.sin(a), 0.055) for a in (0.9, 2.6, 4.1, 5.5)]
        for x, y, z, r in titik_:
            bb(m, "led:a", (x, y, z), [(r * math.sin(math.pi * i / 6) + 0.0004, -r * 1.15 * math.cos(math.pi * i / 6)) for i in range(7)], 10, 20, sudut=80)
