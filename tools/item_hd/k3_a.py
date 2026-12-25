"""Senjata V3 dan tangan pemain. Asal = pusat gagang, laras ke -Z, Y ke atas (langsung koordinat Godot, tanpa diputar).
Gagang P-9, SG-4, dan TB-1 sama ukuran dan miringnya sehingga satu tangan kanan menggenggam ketiganya tanpa digeser."""
import math
from mathutils import Matrix, Vector
from k3_alat import benda, bg, kt, pr, sl, bb, tb, cincin, pegas, oval, lingkar, ukir, genggam, lengan, halus_jalur

MIRING = -14.0          # bawah gagang condong ke belakang
GA, GB = 0.015, 0.025   # setengah lebar dan setengah tebal gagang
KIRI = (0, -90, 0)      # teks di sisi kiri (-X)
KANAN = (0, 90, 0)
BELAKANG = (0, 0, 0)
TAMAN = dict(kaya=True, ulur=0.0025, balik=False, renggang=(0.00085, 0.0010))


def gagang(m, bodi, panel, bawah=-0.052, atas=0.042):
    """gagang polimer bersudut bulat dengan panel berbintik dan alur jari"""
    with m.grup((0, 0, 0), (MIRING, 0, 0)):
        t = (atas + bawah) / 2
        pr(m, bodi, oval(GA * 2, GB * 2, 0.0095, 2 if m.ringan else 7), atas - bawah, "y", (0, t, 0), 0.0012)
        for s in (-1, 1):
            pr(m, panel, oval(0.036, atas - bawah - 0.022, 0.008, 2 if m.ringan else 5), 0.0012, "x", (s * (GA + 0.0002), t - 0.002, 0.001), 0.0005)
            with m.halus():
                sl(m, "k3l:krom", (s * (GA + 0.0012), t - 0.002, 0.004), 0.0036, 0.001, "x", 0.0003, 8, 28)
                kt(m, "karet", (s * (GA + 0.0018), t - 0.002, 0.004), (0.0004, 0.0009, 0.006), 0, (20, 0, 0))
        with m.halus():
            for i in range(9):
                y = bawah + 0.014 + i * 0.0078
                for z in (-GB, GB):
                    kt(m, bodi, (0, y, z), (0.014, 0.0022, 0.0012), 0.0005)


def pelindung_picu(m, spec, z0=-0.024, z1=-0.080, atas=0.036, bawah=0.0015, w=0.0085):
    P = [(0, atas, z0 + 0.002), (0, 0.014, z0), (0, bawah + 0.004, z0 - 0.006), (0, bawah, z0 - 0.016), (0, bawah, z1 + 0.018), (0, bawah + 0.005, z1 + 0.004),
         (0, 0.018, z1), (0, atas, z1 + 0.001)]
    tb(m, spec, halus_jalur(P, 2 if m.ringan else 6), w / 2, 6, 14, True, False, 0.42, (0, 0, 1))


def picu(m, spec="k3l:gelap", z=-0.043, y=0.034):
    pr(m, spec, [(z + 0.004, y + 0.003), (z - 0.003, y + 0.003), (z - 0.0045, y - 0.006), (z - 0.004, y - 0.013), (z - 0.008, y - 0.021), (z - 0.006, y - 0.0225),
                 (z - 0.0005, y - 0.015), (z - 0.0005, y - 0.006)], 0.0065, "x", (0, 0, 0), 0.0008)


@benda(5200, 1024, "V3 senjata", **TAMAN)
def k3_p9(m):
    # pistol dinas P-9: panjang 0,20, tinggi 0,14; slide terpisah (tarik +Z sejauh 0,036)
    R, S = "k3l:parker", "k3l:gelap"
    P = "k3p:hitam"
    gagang(m, P, "k3b:arang")
    # rangka
    pr(m, P, [(-0.137, 0.0505), (0.030, 0.0505), (0.041, 0.0475), (0.0465, 0.0415), (0.044, 0.0375), (0.034, 0.036), (0.026, 0.028), (-0.020, 0.030), (-0.026, 0.0345),
              (-0.080, 0.0345), (-0.084, 0.0375), (-0.137, 0.0385)], 0.0245, "x", (0, 0, 0), 0.0022, lo=True)
    for i in range(3):       # rel aksesori
        kt(m, P, (0, 0.0368, -0.098 - i * 0.0125), (0.0205, 0.0036, 0.0065), 0.0006)
    pelindung_picu(m, P)
    picu(m)
    # magasin dan alasnya
    with m.grup((0, 0, 0), (MIRING, 0, 0)):
        pr(m, R, oval(0.0225, 0.040, 0.005, 2 if m.ringan else 5), 0.012, "y", (0, -0.0545, -0.001), 0.0004)
        pr(m, P, oval(0.0305, 0.053, 0.008, 2 if m.ringan else 6), 0.0095, "y", (0, -0.0635, -0.002), 0.0022, lo=True)
        with m.halus():
            ukir(m, "P-9", (0, -0.0635, 0.0246), 0.0055)
    # laras (terlihat di moncong dan lubang buang)
    bb(m, "k3l:baja", (0, 0.0655, -0.1535), [(0.0046, 0.004), (0.0046, 0.0), (0.0066, 0.0), (0.0074, 0.0009), (0.0074, 0.125)], 16, 40, "z")
    sl(m, "karet", (0, 0.0655, -0.1508), 0.0047, 0.003, "z", 0, 12, 32)
    kt(m, "k3l:baja", (0, 0.0672, -0.0245), (0.0175, 0.0175, 0.043), 0.0012, lo=True)
    sl(m, S, (0, 0.0545, -0.138), 0.0042, 0.012, "z", 0.0008, 10, 28)
    # tuas dan pena di sisi rangka
    for s in (-1, 1):
        with m.halus():
            for z, y in ((-0.018, 0.0405), (0.022, 0.042), (-0.066, 0.0415)):
                sl(m, S, (s * 0.0123, y, z), 0.0024, 0.0012, "x", 0.0003, 8, 24)
    pr(m, S, [(-0.040, 0.0445), (-0.016, 0.0475), (-0.010, 0.0475), (-0.010, 0.0425), (-0.022, 0.0415), (-0.040, 0.0415)], 0.0022, "x", (-0.0131, 0, 0), 0.0006)
    pr(m, S, [(0.010, 0.0485), (0.026, 0.0485), (0.030, 0.045), (0.026, 0.0415), (0.014, 0.0425)], 0.0028, "x", (-0.0133, 0, 0), 0.0007)
    sl(m, S, (-0.0148, 0.0272, -0.0195), 0.0044, 0.0044, "x", 0.0008, 10, 28)
    # pelatuk
    pr(m, S, [(0.036, 0.0505), (0.0435, 0.0505), (0.0475, 0.0625), (0.0525, 0.069), (0.0505, 0.0735), (0.0445, 0.0725), (0.0395, 0.062)], 0.0075, "x", (0, 0, 0), 0.001)
    with m.halus():
        for i in range(4):
            kt(m, "karet", (0, 0.0695 + i * 0.0011, 0.0518 - i * 0.0004), (0.007, 0.0004, 0.002), 0)
        ukir(m, "P-9  9 mm", (-0.01226, 0.0430, -0.103), 0.0052, KIRI)
        ukir(m, "NDR 0417", (0.01226, 0.0430, -0.103), 0.0048, KANAN)
    with bg(m, "slide", (0, 0, 0)):
        w, yb, yt = 0.0262, 0.0512, 0.0805

        def penampang(ka=1.0):
            h = w / 2
            return [(-h, yb), (h, yb), (h, yt - 0.0065), (h - 0.0055, yt), (-h + 0.0055, yt), (-h, yt - 0.0065)]
        pr(m, R, penampang(), 0.1035, "z", (0, 0, -0.09825), 0.0011, lo=True)          # depan
        pr(m, R, penampang(), 0.0425, "z", (0, 0, 0.01975), 0.0011, lo=True)            # belakang
        h = w / 2                                                                        # tengah: sisi kanan-atas terbuka
        pr(m, R, [(-h, yb), (-h + 0.0035, yb), (-h + 0.0035, yt - 0.0075), (-h + 0.0070, yt - 0.0045), (-h + 0.0070, yt), (-h + 0.0055, yt), (-h, yt - 0.0065)], 0.0475, "z", (0, 0, -0.0230), 0.0005)
        pr(m, R, [(h - 0.0035, yb), (h, yb), (h, 0.0605), (h - 0.0035, 0.0605)], 0.0475, "z", (0, 0, -0.0230), 0.0005)
        kt(m, S, (h - 0.0002, 0.0655, 0.0065), (0.0022, 0.0052, 0.017), 0.0006)         # pengait selongsong
        for s in (-1, 1):
            for i in range(8):                                                           # alur tarik
                kt(m, R, (s * (h + 0.0001), 0.0635, 0.0145 + i * 0.0033), (0.0014, 0.0195, 0.0017), 0.0005, (8, 0, 0))
            with m.halus():
                for i in range(6):
                    kt(m, R, (s * (h + 0.0001), 0.0635, -0.131 + i * 0.0033), (0.0014, 0.0185, 0.0017), 0.0005, (8, 0, 0))
                kt(m, "karet", (s * h, 0.0545, -0.098), (0.0006, 0.0012, 0.084), 0)
        kt(m, "k3l:gelap", (0, 0.0660, 0.0412), (0.0135, 0.0175, 0.0016), 0.0005)        # pelat belakang
        # bidikan: pejera dan pisir bertitik
        pr(m, S, [(-0.142, yt - 0.0005), (-0.142, yt + 0.0052), (-0.137, yt + 0.0062), (-0.131, yt - 0.0005)], 0.0042, "x", (0, 0, 0), 0.0004)
        for s in (-1, 1):
            pr(m, S, [(0.0245, yt - 0.0005), (0.0275, yt + 0.0068), (0.0365, yt + 0.0068), (0.0365, yt - 0.0005)], 0.0078, "x", (s * 0.0066, 0, 0), 0.0006)
            sl(m, "tinta:putih", (s * 0.0066, yt + 0.0040, 0.0367), 0.0014, 0.0005, "z", 0, 8, 24)
        kt(m, S, (0, yt + 0.0012, 0.0305), (0.0205, 0.0034, 0.0120), 0.0004)
        sl(m, "tinta:putih", (0, yt + 0.0038, -0.1329), 0.0013, 0.0006, "z", 0, 8, 24, None, (-38, 0, 0))
        with m.halus():
            ukir(m, "NEREID ARSENAL  P-9", (-h - 0.0002, 0.0655, -0.082), 0.0066, KIRI)
            ukir(m, "KAL. 9 mm", (h + 0.0002, 0.0665, -0.092), 0.0058, KANAN)
            for i in range(14):
                kt(m, R, (0, yt, -0.12 + i * 0.0088), (0.0085, 0.0007, 0.0012), 0)


def cincin_ulir(m, spec, pos, r, h, n=20):
    sl(m, spec, pos, r, h, "z", 0.001, 14, 48)
    with m.halus():
        for i in range(n):
            a = math.tau * i / n
            kt(m, spec, (pos[0] + math.cos(a) * r, pos[1] + math.sin(a) * r, pos[2]), (0.0016, 0.0016, h * 0.8), 0.0005, (0, 0, math.degrees(a)))


@benda(6000, 1024, "V3 senjata", **TAMAN)
def k3_sg4(m):
    # senapan pompa SG-4 bergagang pistol: 0,70 m; pompa terpisah (tarik +Z sejauh 0,09); buntut siap dipasangi popor
    R, S, P = "k3l:parker", "k3l:gelap", "k3p:hitam"
    gagang(m, P, "k3b:arang", -0.056, 0.040)
    # rumah mekanik
    pr(m, R, [(-0.205, 0.036), (-0.020, 0.036), (0.012, 0.0335), (0.034, 0.0365), (0.044, 0.046), (0.046, 0.066), (0.038, 0.083), (0.022, 0.0905), (-0.205, 0.0905)],
       0.0375, "x", (0, 0, 0), 0.0045, lo=True)
    pr(m, P, [(-0.026, 0.037), (0.026, 0.036), (0.020, 0.022), (-0.012, 0.024)], 0.029, "x", (0, 0, 0), 0.003, lo=True)
    # lubang buang di kanan dengan baut krom
    kt(m, "karet", (0.0183, 0.0715, -0.112), (0.0016, 0.0215, 0.076), 0.0004)
    kt(m, "k3l:krom", (0.0186, 0.0715, -0.098), (0.0024, 0.0165, 0.046), 0.0010)
    kt(m, "k3l:gelap", (0.0200, 0.0780, -0.082), (0.0020, 0.0030, 0.018), 0.0005)
    kt(m, "karet", (0, 0.0358, -0.115), (0.0215, 0.0016, 0.072), 0.0004)                # lubang isi bawah
    pr(m, S, [(-0.146, 0.0350), (-0.082, 0.0350), (-0.082, 0.0380), (-0.146, 0.0400)], 0.0190, "x", (0, 0, 0), 0.0006)
    pelindung_picu(m, S, -0.026, -0.084, 0.038, -0.0005)
    picu(m, "k3l:krom", -0.045, 0.036)
    sl(m, "k3c:merah", (-0.0095, 0.026, -0.0185), 0.0036, 0.022, "x", 0.0006, 8, 24)     # kunci silang
    for s in (-1, 1):
        for z, y in ((-0.165, 0.050), (-0.034, 0.048), (0.020, 0.052)):
            sl(m, S, (s * 0.0188, y, z), 0.0042, 0.0022, "x", 0.0005, 8, 28)
    # laras, tabung magasin, pelindung panas berlubang
    bb(m, R, (0, 0.0765, -0.600), [(0.0093, 0.012), (0.0093, 0.0), (0.0112, 0.0), (0.0122, 0.0012), (0.0122, 0.020), (0.0113, 0.022), (0.0113, 0.396)], 16, 48, "z")
    sl(m, "karet", (0, 0.0765, -0.5905), 0.0094, 0.004, "z", 0, 12, 32)
    sl(m, R, (0, 0.0475, -0.345), 0.0125, 0.290, "z", 0.001, 16, 48)
    bb(m, S, (0, 0.0475, -0.520), [(0.006, 0.0), (0.0115, 0.002), (0.0142, 0.006), (0.0142, 0.030), (0.0128, 0.032)], 16, 48, "z")
    with m.halus():
        for i in range(24):
            a = math.tau * i / 24
            kt(m, S, (math.cos(a) * 0.0142, 0.0475 + math.sin(a) * 0.0142, -0.502), (0.0014, 0.0014, 0.018), 0.0004, (0, 0, math.degrees(a)))
    n = 7 if m.ringan else 20                                                            # pelindung panas: setengah tabung
    lu, da = [], []
    for i in range(n + 1):
        a = math.radians(-12 + 204 * i / n)
        lu.append((math.cos(a) * 0.0188, math.sin(a) * 0.0188))
        da.append((math.cos(a) * 0.0165, math.sin(a) * 0.0165))
    pr(m, R, lu + da[::-1], 0.270, "z", (0, 0.0765, -0.345), 0.0004)
    for i in range(9):
        for a in (35, 90, 145):
            z = -0.232 - i * 0.0285 - (0.012 if a == 90 else 0)
            if z < -0.472:
                continue
            c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
            with m.halus():
                with m.grup((c * 0.0189, 0.0765 + s_ * 0.0189, z), (0, 0, a - 90)):
                    pr(m, "karet", oval(0.0088, 0.0180, 0.0042, 6), 0.0007, "y", (0, 0, 0), 0)
                    tb(m, R, [(x, 0.0003, zz) for x, zz in oval(0.0098, 0.0190, 0.0047, 6)], 0.0007, 4, 8, False, True)
    for z in (-0.470, -0.528):                                                           # klem laras-tabung
        kt(m, S, (0, 0.062, z), (0.0150, 0.0340, 0.0130), 0.002, lo=True)
        cincin(m, S, (0, 0.0765, z), 0.0128, 0.0026, "z", (12, 4), (40, 10))
        sl(m, "k3l:krom", (-0.0082, 0.062, z), 0.0036, 0.003, "x", 0.0006, 6, 6)
    # bidikan: pejera bertitik dan pisir cincin
    pr(m, S, [(-0.590, 0.0875), (-0.590, 0.0985), (-0.584, 0.1010), (-0.570, 0.0875)], 0.0050, "x", (0, 0, 0), 0.0007)
    sl(m, "k3c:oranye", (0, 0.0972, -0.5790), 0.0019, 0.0016, "z", 0, 8, 24, None, (-35, 0, 0))
    kt(m, S, (0, 0.0925, -0.040), (0.0240, 0.0060, 0.0420), 0.0010, lo=True)
    cincin(m, S, (0, 0.1035, -0.030), 0.0078, 0.0021, "z", (14, 5), (40, 12))
    for s in (-1, 1):
        pr(m, S, [(-0.040, 0.094), (-0.034, 0.111), (-0.024, 0.111), (-0.020, 0.094)], 0.0026, "x", (s * 0.0118, 0, 0), 0.0006)
    # rel atas di belakang laras
    for i in range(8):
        kt(m, S, (0, 0.0918, -0.0750 - i * 0.0150), (0.0190, 0.0040, 0.0080), 0.0008)
    # buntut: pelat sambungan popor dan cincin tali
    kt(m, S, (0, 0.0610, 0.0465), (0.0240, 0.0300, 0.0060), 0.0012, lo=True)
    sl(m, "k3l:krom", (0, 0.0610, 0.0500), 0.0060, 0.0030, "z", 0.0006, 8, 6)
    cincin(m, S, (0, 0.0400, 0.0480), 0.0095, 0.0018, "x", (10, 4), (32, 10))
    with m.halus():
        ukir(m, "SG-4   KALIBER 12", (-0.0190, 0.0700, -0.128), 0.0105, KIRI)
        ukir(m, "GUDANG R06  No. 04", (-0.0190, 0.0560, -0.118), 0.0066, KIRI)
        ukir(m, "SG-4", (0.0190, 0.0520, -0.060), 0.0085, KANAN)
        kt(m, "k3c:kuning", (-0.0190, 0.0630, -0.196), (0.0004, 0.0500, 0.0060), 0)
        kt(m, "k3c:kuning", (0.0190, 0.0630, -0.196), (0.0004, 0.0500, 0.0060), 0)
    with bg(m, "pompa", (0, 0.0475, -0.335)):
        # pegangan pompa: badan segi delapan melengkung, 11 rusuk, batang geser ke rumah mekanik
        pr(m, P, oval(0.0430, 0.0400, 0.0120, 2 if m.ringan else 6), 0.1500, "z", (0, -0.0030, 0), 0.0030, lo=True)
        for i in range(9):
            pr(m, "k3b:arang", oval(0.0468, 0.0434, 0.0135, 2 if m.ringan else 6), 0.0075, "z", (0, -0.0034, -0.0560 + i * 0.0140), 0.0014)
        for z in (-0.0775, 0.0775):
            sl(m, S, (0, 0, z), 0.0180, 0.0070, "z", 0.0010, 14, 40)
        for s in (-1, 1):
            kt(m, S, (s * 0.0150, 0.0060, 0.1050), (0.0030, 0.0090, 0.0600), 0.0008)


@benda(6000, 1024, "V3 senjata", **TAMAN)
def k3_tb1(m):
    # pelontar tombak TB-1: badan tabung aluminium, pegas terlihat, gulungan tali, gagang depan; tombak terpisah (asal di pangkalnya)
    A, S, P, K = "k3l:baja", "k3l:gelap", "k3p:hitam", "k3c:kuning"
    gagang(m, P, "k3b:arang", -0.056, 0.040)
    pr(m, P, [(-0.120, 0.034), (0.020, 0.034), (0.052, 0.040), (0.058, 0.052), (0.050, 0.074), (0.030, 0.082), (-0.120, 0.082)], 0.0340, "x", (0, 0, 0), 0.0045, lo=True)
    pelindung_picu(m, S, -0.026, -0.084, 0.036, -0.0005)
    picu(m, "k3l:krom", -0.045, 0.036)
    sl(m, "k3c:merah", (-0.0180, 0.046, -0.010), 0.0062, 0.0050, "x", 0.0010, 10, 28)
    kt(m, "k3c:merah", (-0.0200, 0.0500, -0.0100), (0.0030, 0.0130, 0.0040), 0.0008)
    # rumah pegas terbuka: dua pelat ujung, empat batang, pegas ulir di sekeliling batang dorong
    y = 0.058
    for z, h in ((-0.128, 0.018), (-0.302, 0.016)):
        sl(m, S, (0, y, z), 0.0235, h, "z", 0.0012, 16, 48)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        sl(m, A, (math.cos(a) * 0.0185, y + math.sin(a) * 0.0185, -0.215), 0.0028, 0.170, "z", 0.0003, 6, 20)
    sl(m, "k3l:krom", (0, y, -0.215), 0.0055, 0.170, "z", 0.0003, 8, 24)
    pegas(m, "k3l:kuningan", (0, y, -0.137), (0, y, -0.294), 0.0128, 0.0017, 11, (8, 4), (30, 10))
    # tabung depan bergaris kuning dan kepala moncong
    sl(m, A, (0, y, -0.418), 0.0190, 0.220, "z", 0.0010, 16, 48)
    for z in (-0.320, -0.505):
        sl(m, K, (0, y, z), 0.0197, 0.0140, "z", 0.0006, 16, 48)
    bb(m, S, (0, y, -0.560), [(0.0080, 0.004), (0.0120, 0.0), (0.0205, 0.004), (0.0225, 0.010), (0.0225, 0.030), (0.0195, 0.035)], 16, 48, "z")
    with m.halus():
        for i in range(20):
            a = math.tau * i / 20
            kt(m, S, (math.cos(a) * 0.0226, y + math.sin(a) * 0.0226, -0.540), (0.0014, 0.0022, 0.016), 0.0004, (0, 0, math.degrees(a)))
    # rel tombak di atas: alur U dan empat pemandu
    yr = 0.0930
    kt(m, S, (0, 0.0845, -0.235), (0.0140, 0.0085, 0.570), 0.0010)
    for z in (-0.080, -0.300, -0.520):
        for s in (-1, 1):
            kt(m, S, (s * 0.0072, yr + 0.0010, z), (0.0034, 0.0130, 0.0200), 0.0009)
        kt(m, S, (0, y + 0.0215, z), (0.0170, 0.0130, 0.0190), 0.0010)
    kt(m, S, (0, yr - 0.0005, 0.0360), (0.0190, 0.0170, 0.0200), 0.0020, lo=True)          # penahan pangkal
    # pisir dan pejera
    for s in (-1, 1):
        kt(m, S, (s * 0.0070, yr + 0.0125, 0.0360), (0.0045, 0.0110, 0.0060), 0.0008)
        sl(m, "k3c:oranye", (s * 0.0070, yr + 0.0140, 0.0393), 0.0014, 0.0008, "z", 0, 8, 20)
    # gulungan tali di bawah
    for s in (-1, 1):
        sl(m, "k3C:oranye", (s * 0.0125, 0.0150, -0.1300), 0.0285, 0.0030, "x", 0.0008, 18, 48)
    sl(m, "k3k:tali", (0, 0.0150, -0.1300), 0.0225, 0.0225, "x", 0.0030, 14, 40)
    with m.halus():
        for i in range(8):
            cincin(m, "k3k:tali", (-0.0088 + i * 0.0025, 0.0150, -0.1300), 0.0226, 0.0013, "x", (12, 4), (48, 8))
    sl(m, S, (0, 0.0150, -0.1300), 0.0055, 0.0340, "x", 0.0010, 8, 24)
    pr(m, S, [(-0.1200, 0.0360), (-0.1400, 0.0360), (-0.1350, 0.0100), (-0.1250, 0.0100)], 0.0040, "x", (0.0165, 0, 0), 0.0010)
    pr(m, S, [(-0.1200, 0.0360), (-0.1400, 0.0360), (-0.1350, 0.0100), (-0.1250, 0.0100)], 0.0040, "x", (-0.0165, 0, 0), 0.0010)
    tb(m, "k3k:tali", halus_jalur([(0, 0.0370, -0.135), (0.004, 0.0355, -0.200), (0.014, 0.0385, -0.295), (0.0215, 0.0480, -0.350), (0.0235, 0.060, -0.470), (0.0205, 0.0720, -0.548)], 2 if m.ringan else 8), 0.0013, 4, 8)
    # gagang depan (genggaman kiri, sama ukuran dengan pompa SG-4)
    pr(m, P, oval(0.0430, 0.0400, 0.0120, 2 if m.ringan else 6), 0.1300, "z", (0, 0.0445, -0.400), 0.0030, lo=True)
    for i in range(7):
        pr(m, "k3b:arang", oval(0.0466, 0.0432, 0.0135, 2 if m.ringan else 6), 0.0080, "z", (0, 0.0441, -0.4480 + i * 0.0160), 0.0014)
    with m.halus():
        ukir(m, "TB-1", (-0.0172, 0.0660, -0.0480), 0.0140, KIRI, "k3c:kuning")
        ukir(m, "ALAT KERJA SELAM\nJANGAN ARAHKAN KE ORANG", (-0.0172, 0.0520, -0.0620), 0.0048, KIRI)
        for s in (-1, 1):
            for z, yy in ((0.030, 0.050), (0.012, 0.072), (-0.108, 0.072), (-0.108, 0.044)):
                sl(m, "k3l:krom", (s * 0.0172, yy, z), 0.0034, 0.0014, "x", 0.0004, 6, 6)
    with bg(m, "tombak", (0, 0.0930, 0.0260)):
        tombak(m)


def tombak(m, L=0.660):
    """tombak baja; asal di pangkal, ujung ke -Z"""
    B = "k3l:krom"
    sl(m, B, (0, 0, -L / 2 + 0.02), 0.0040, L - 0.04, "z", 0.0004, 8, 24)
    bb(m, "k3l:gelap", (0, 0, -0.030), [(0.0040, 0.0), (0.0058, 0.002), (0.0058, 0.028), (0.0045, 0.030)], 8, 28, "z")
    bb(m, "k3c:merah", (0, 0, -0.092), [(0.0040, 0.0), (0.0052, 0.001), (0.0052, 0.034), (0.0040, 0.035)], 8, 28, "z")
    # kepala: kerucut bersisi tiga dan dua kait lipat
    bb(m, "k3l:gelap", (0, 0, -L + 0.052), [(0.0062, 0.0), (0.0068, 0.004), (0.0068, 0.024), (0.0042, 0.030)], 10, 32, "z")
    sl(m, "k3l:krom", (0, 0, -L + 0.026), 0.0062, 0.054, "z", 0.0002, 6, 6, 0.0005, (180, 0, 0))
    for s in (-1, 1):
        pr(m, "k3l:gelap", [(s * 0.0050, -0.004), (s * 0.0065, -0.008), (s * 0.0165, 0.036), (s * 0.0140, 0.036)], 0.0032, "y", (0, 0, -L + 0.050), 0.0005)


@benda(3600, 1024, "V3 senjata", **TAMAN)
def k3_pisau(m):
    # pisau selam: 0,30 m; gagang karet oranye-hitam sepanjang Z, bilah ke -Z, mata ke bawah, gerigi di punggung
    K, O, B = "k3b:hitam", "k3p:oranye", "k3l:baja"
    pr(m, K, oval(0.0235, 0.0300, 0.0100, 3 if m.ringan else 8), 0.1200, "z", (0, 0, 0.0020), 0.0015)
    for i in range(6):
        pr(m, K, oval(0.0262, 0.0330, 0.0112, 3 if m.ringan else 8), 0.0085, "z", (0, 0, -0.0440 + i * 0.0168), 0.0018)
    for s in (-1, 1):                                                                     # sisipan oranye
        pr(m, O, oval(0.0980, 0.0110, 0.0050, 2 if m.ringan else 6), 0.0030, "x", (s * 0.0122, 0.0015, 0.0010), 0.0008)
    kt(m, "k3l:gelap", (0, -0.0010, -0.0630), (0.0290, 0.0530, 0.0090), 0.0025, lo=True)     # pelindung silang
    for s in (-1, 1):
        sl(m, "k3l:gelap", (0, -0.0010 + s * 0.0265, -0.0630), 0.0070, 0.0260, "x", 0.0020, 10, 32)
    # pangkal palu dan lubang tali
    pr(m, "k3l:gelap", oval(0.0270, 0.0330, 0.0080, 2 if m.ringan else 6), 0.0170, "z", (0, 0, 0.0690), 0.0022, lo=True)
    sl(m, "k3l:krom", (0, 0, 0.0800), 0.0085, 0.0070, "z", 0.0010, 10, 32)
    cincin(m, "k3l:krom", (0, -0.0190, 0.0700), 0.0060, 0.0014, "x", (10, 4), (32, 8))
    # bilah: punggung lurus bergerigi, perut melengkung, ujung turun; tebal 5 mm menipis ke mata
    t0, t1 = 0.0026, 0.0003
    atas = [(-0.066, 0.0150), (-0.090, 0.0150), (-0.120, 0.0150), (-0.150, 0.0140), (-0.180, 0.0105), (-0.205, 0.0050), (-0.222, -0.0010)]
    tengah = [(-0.066, -0.0020), (-0.090, -0.0020), (-0.120, -0.0015), (-0.150, -0.0005), (-0.180, 0.0005), (-0.205, 0.0010), (-0.222, -0.0010)]
    bawah = [(-0.066, -0.0150), (-0.090, -0.0165), (-0.120, -0.0170), (-0.150, -0.0160), (-0.180, -0.0125), (-0.205, -0.0070), (-0.222, -0.0010)]
    bilah(m, B, atas, tengah, bawah, t0, t1)
    for i in range(8):                                                                    # gerigi
        z = -0.074 - i * 0.0072
        pr(m, B, [(z + 0.0036, 0.0140), (z + 0.0030, 0.0150), (z - 0.0016, 0.0188), (z - 0.0036, 0.0150), (z - 0.0036, 0.0140)], 0.0036, "x", (0, 0, 0), 0.0003)
    with m.halus():
        for s in (-1, 1):
            pr(m, "k3l:gelap", oval(0.0700, 0.0035, 0.0016, 6), 0.0004, "x", (s * 0.0026, 0.0060, -0.1180), 0)
            ukir(m, "NEREID  316", (s * 0.00262, 0.0005, -0.1000), 0.0055, KIRI if s < 0 else KANAN, "k3l:gelap")


def bilah(m, spec, atas, tengah, bawah, t0, t1):
    import bmesh
    from k3_alat import jadi
    bm = bmesh.new()
    n = len(atas)
    def titik(p, x):
        return bm.verts.new((x, p[1], p[0]))
    ki, ka = [], []
    for i in range(n):
        f = 1 - 0.75 * (i / (n - 1)) ** 2
        for sisi, s in ((ki, -1), (ka, 1)):
            sisi.append([titik(atas[i], s * t0 * f), titik(tengah[i], s * t0 * f), titik(bawah[i], s * t1)])
    for i in range(n - 1):
        for sisi in (ki, ka):
            for k in range(2):
                bm.faces.new((sisi[i][k], sisi[i + 1][k], sisi[i + 1][k + 1], sisi[i][k + 1]))
        bm.faces.new((ki[i][0], ka[i][0], ka[i + 1][0], ki[i + 1][0]))
        bm.faces.new((ki[i][2], ki[i + 1][2], ka[i + 1][2], ka[i][2]))
    for i in (0, n - 1):
        bm.faces.new(ki[i] + ka[i][::-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.00005)
    jadi(m, spec, bm, Matrix(), 0, 12)


# ------------------------------------------------------------------ tangan
PISTOL = Matrix.Rotation(math.radians(MIRING), 4, "X")
# X lokal -> +Y (telapak dari bawah), Y lokal -> -Z (telunjuk ke moncong), Z lokal -> -X
DEPAN = Matrix(((0, 0, -1, 0), (1, 0, 0, 0), (0, -1, 0, 0), (0, 0, 0, 1)))
# pisau: X -> +X, Y -> -Z, Z -> +Y
PISAU = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))


@benda(6000, 1024, "V3 senjata", ulur=0.003, balik=False, renggang=(0.00085, 0.0010))
def k3_tangan(m):
    """kanan: pas pada gagang P-9/SG-4/TB-1, asal = asal senjata. kiri: menggenggam pompa SG-4 atau gagang depan TB-1, asal = pusat pegangan itu"""
    with bg(m, "kanan", (0, 0, 0)):
        w, s = (0.020, -0.012, 0.088), (0.085, -0.120, 0.360)
        genggam(m, PISTOL, 1, GA, GB, (0.0160, -0.0075, -0.0265, -0.0445), w, s,
                [(0.0020, 0.0215, GB + 0.0165), (-0.0225, 0.0285, 0.0120), (-0.0240, 0.0265, -0.0200)],
                [(0.0252, 0.0265, -0.0330), (0.0150, 0.0315, -0.0540), (-0.0040, 0.0315, -0.0565)])
        lengan(m, w, s)
    with bg(m, "kiri", (0, 0.0475, -0.335)):
        w, s = (-0.056, -0.070, 0.050), (-0.170, -0.215, 0.360)
        genggam(m, DEPAN, -1, 0.0225, 0.0235, (0.0330, 0.0130, -0.0065, -0.0250), w, s,
                [(0.0080, 0.0060, 0.0400), (-0.0100, 0.0290, 0.0355), (-0.0200, 0.0480, 0.0310)])
        lengan(m, w, s, 3.0)


@benda(6000, 1024, "V3 senjata", ulur=0.003, balik=False, renggang=(0.00085, 0.0010))
def k3_tangan2(m):
    """kanan_pisau: menggenggam k3_pisau; kiri_p9: tangan penopang pada P-9. Asal = asal senjata"""
    with bg(m, "kanan_pisau", (0, 0, 0)):
        w, s = (0.020, 0.062, 0.050), (0.100, 0.200, 0.340)
        genggam(m, PISAU, 1, 0.0130, 0.0165, (0.0400, 0.0205, 0.0010, -0.0175), w, s,
                [(0.0020, 0.0200, 0.0370), (-0.0260, 0.0300, 0.0200), (-0.0300, 0.0230, -0.0060)])
        lengan(m, w, s, 7.0)
    with bg(m, "kiri_p9", (0, 0, 0)):
        w, s = (-0.062, -0.050, 0.070), (-0.215, -0.190, 0.340)
        genggam(m, PISTOL, -1, GA + 0.0185, GB + 0.0190, (-0.0130, -0.0320, -0.0500, -0.0670), w, s,
                [(0.0260, 0.0020, 0.0420), (0.0290, 0.0130, 0.0060), (0.0260, 0.0140, -0.0260)])
        lengan(m, w, s, 11.0)
