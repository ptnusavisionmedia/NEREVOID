"""Senapan serbu AR-7 dan pelurunya. Asal = pusat gagang, laras ke -Z, Y ke atas (sama dengan k3_a.py)."""
import math
from k3_alat import benda, bg, kt, pr, sl, bb, tb, cincin, oval, ukir, halus_jalur
from k3_a import gagang, pelindung_picu, picu, KIRI, KANAN, TAMAN

YL = 0.0700              # tinggi sumbu laras
YB = 0.1330              # tinggi titik bidik
PEGANG = (0, 0.0500, -0.3150)   # pusat genggaman tangan kiri
SUMUR = (0, 0.0400, -0.1180)    # mulut sumur magasin


def magasin(m, n=9):
    """magasin lengkung 40 butir; asal di mulut atas, badan ke bawah dan melengkung ke depan"""
    k = 5 if m.ringan else 16
    dpn, blk = [], []
    for i in range(k + 1):
        t = i / k
        y, z = 0.016 - 0.190 * t, -0.052 * t ** 1.8
        a = math.atan2(0.052 * 1.8 * t ** 0.8, 0.190)
        dpn.append((z - math.cos(a) * 0.0300, y + math.sin(a) * 0.0300))
        blk.append((z + math.cos(a) * 0.0300, y - math.sin(a) * 0.0300))
    pr(m, "k3p:olive", dpn + blk[::-1], 0.0225, "x", (0, 0, 0), 0.0024, lo=True)

    def di(t, geser=0.0):
        y, z = 0.016 - 0.190 * t, -0.052 * t ** 1.8
        a = math.atan2(0.052 * 1.8 * t ** 0.8, 0.190)
        return (z - math.cos(a) * geser, y + math.sin(a) * geser), math.degrees(a)
    for t in (0.40, 0.56, 0.72, 0.88):                       # rusuk penguat
        (z, y), a = di(t)
        with m.grup((0, y, z), (a, 0, 0)):
            kt(m, "k3p:olive", (0, 0, 0), (0.0258, 0.0056, 0.0622), 0.0012, lo=True)
    for s in (-1, 1):                                        # jendela isi: peluru kuningan terlihat
        for j in range(n):
            t = 0.33 + j * 0.0625
            (z, y), a = di(t, -0.0125)
            with m.grup((s * 0.0113, y, z), (a, 0, 0)), m.halus():
                kt(m, "karet", (0, 0, 0), (0.0010, 0.0100, 0.0125), 0.0002)
                sl(m, "k3l:kuningan", (s * 0.0002, 0, 0), 0.0034, 0.0118, "z", 0.0004, 8, 20)
    (z, y), a = di(1.0)
    with m.grup((0, y, z), (a, 0, 0)):                       # alas karet
        kt(m, "k3b:arang", (0, -0.0040, 0), (0.0275, 0.0130, 0.0665), 0.0030, lo=True)
        with m.halus():
            for i in range(6):
                kt(m, "karet", (0, -0.0040, -0.026 + i * 0.0104), (0.0282, 0.0070, 0.0016), 0.0003)
    kt(m, "k3l:gelap", (0, 0.0140, 0.0020), (0.0180, 0.0060, 0.0480), 0.0008)
    for i, x in enumerate((-0.0036, 0.0036)):                # dua butir teratas
        peluru(m, (x, 0.0205 + 0.0034 * i, 0.0180), (0, 0, 0))


def peluru(m, pos, rot=(0, 0, 0), lo=6):
    """peluru 5,7 panjang; pangkal di asal, ujung ke -Z"""
    with m.grup(pos, rot):
        bb(m, "k3l:kuningan", (0, 0, 0), [(0.0046, 0.0), (0.0048, -0.0006), (0.0040, -0.0014), (0.0047, -0.0022), (0.0044, -0.0280), (0.0031, -0.0320), (0.0031, -0.0370)], lo, 24, "z")
        bb(m, "k3l:tembaga", (0, 0, 0), [(0.0029, -0.0365), (0.0028, -0.0430), (0.0019, -0.0500), (0.0003, -0.0550)], lo, 24, "z")


@benda(9000, 1024, "V3 senjata", **TAMAN)
def k3_ar7(m):
    # senapan serbu selam AR-7: laras tergenang bersarung lubang, magasin lengkung, bidikan titik merah
    # bagian: slide (pembawa baut + tuas kokang, tarik +Z 0,036), magasin (turun -Y saat isi ulang)
    R, S, P, H = "k3l:parker", "k3l:gelap", "k3p:hitam", "k3c:toska"
    gagang(m, P, "k3b:arang", -0.058, 0.040)
    # rumah mekanik bawah dan atas
    pr(m, P, [(-0.158, 0.0400), (-0.158, 0.0620), (0.050, 0.0620), (0.056, 0.0560), (0.050, 0.0420), (0.030, 0.0360), (-0.022, 0.0350), (-0.080, 0.0360)],
       0.0340, "x", (0, 0, 0), 0.0030, lo=True)
    pr(m, P, [(-0.026, 0.037), (0.026, 0.037), (0.020, 0.022), (-0.012, 0.024)], 0.0290, "x", (0, 0, 0), 0.0030, lo=True)
    pr(m, H, [(-0.215, 0.0560), (-0.215, 0.0860), (-0.204, 0.0960), (0.034, 0.0960), (0.052, 0.0860), (0.058, 0.0680), (0.052, 0.0600), (-0.090, 0.0600), (-0.100, 0.0560)],
       0.0400, "x", (0, 0, 0), 0.0045, lo=True)
    # sumur magasin bertepi miring
    pr(m, P, [(-0.158, 0.0440), (-0.080, 0.0440), (-0.076, 0.0200), (-0.084, 0.0150), (-0.152, 0.0110), (-0.160, 0.0160)], 0.0330, "x", (0, 0, 0), 0.0030, lo=True)
    for s in (-1, 1):
        with m.halus():
            for i in range(5):
                kt(m, P, (s * 0.0166, 0.0300, -0.1450 + i * 0.0130), (0.0012, 0.0180, 0.0050), 0.0005)
    pelindung_picu(m, S, -0.026, -0.082, 0.038, -0.0005)
    picu(m, "k3l:krom", -0.045, 0.036)
    # sisi kanan: lubang baut panjang dan tutup debu terbuka
    kt(m, "karet", (0.0197, 0.0780, -0.0980), (0.0014, 0.0150, 0.1100), 0.0004)
    kt(m, S, (0.0225, 0.0680, -0.1040), (0.0070, 0.0014, 0.0960), 0.0004, (0, 0, -24))
    for z in (-0.142, -0.066):
        sl(m, S, (0.0204, 0.0692, z), 0.0020, 0.0140, "z", 0.0004, 6, 16)
    pr(m, S, [(-0.0300, 0.0700), (-0.0180, 0.0860), (-0.0100, 0.0860), (-0.0140, 0.0680)], 0.0060, "x", (0.0215, 0, 0), 0.0012)      # pembelok selongsong
    # selektor, pengunci magasin, paku rumah, dua pelat samping berbaut
    for s in (-1, 1):
        sl(m, S, (s * 0.0178, 0.0500, 0.0060), 0.0072, 0.0030, "x", 0.0008, 10, 32)
        kt(m, "k3c:oranye", (s * 0.0200, 0.0520, -0.0010), (0.0030, 0.0056, 0.0190), 0.0010, (18, 0, 0))
        for z, y in ((-0.146, 0.0530), (0.038, 0.0530), (-0.070, 0.0480)):
            sl(m, "k3l:krom", (s * 0.0174, y, z), 0.0036, 0.0020, "x", 0.0005, 6, 6)
        with m.halus():
            for z in (-0.200, -0.030, 0.030):
                m.sekrup((s * 0.0202, 0.0900, z), 0.0030, "x") if s > 0 else sl(m, S, (s * 0.0201, 0.0900, z), 0.0030, 0.0010, "x", 0.0003, 6, 20)
    pr(m, S, [(-0.0860, 0.0300), (-0.0780, 0.0300), (-0.0700, 0.0100), (-0.0760, 0.0060), (-0.0820, 0.0120)], 0.0120, "x", (0, 0, 0), 0.0010)
    # tabung tekanan samping kiri dengan pipa ke rumah gas: ciri senjata selam
    sl(m, "k3c:kuning", (-0.0268, 0.0850, -0.1180), 0.0088, 0.0760, "z", 0.0030, 10, 36, lob=True)
    for z in (-0.1540, -0.0820):
        sl(m, S, (-0.0268, 0.0850, z), 0.0096, 0.0070, "z", 0.0010, 10, 36)
        kt(m, S, (-0.0205, 0.0850, z), (0.0080, 0.0130, 0.0070), 0.0010)
    tb(m, "k3l:tembaga", halus_jalur([(-0.0268, 0.0850, -0.1580), (-0.0268, 0.0850, -0.1760), (-0.0240, 0.0870, -0.2000), (-0.0170, 0.0910, -0.2250), (-0.0100, 0.0930, -0.2500)], 2 if m.ringan else 8), 0.0026, 6, 14)
    # genggaman depan: polimer bawah berusuk (tangan kiri), sarung logam berlubang di atas
    x, y, z = PEGANG
    pr(m, P, oval(0.0430, 0.0400, 0.0120, 2 if m.ringan else 6), 0.2050, "z", (0, y - 0.0010, z + 0.0050), 0.0030, lo=True)
    for i in range(10):
        pr(m, "k3b:arang", oval(0.0464, 0.0432, 0.0135, 2 if m.ringan else 6), 0.0080, "z", (0, y - 0.0014, z - 0.0660 + i * 0.0150), 0.0014)
    kt(m, P, (0, y - 0.0230, z - 0.0880), (0.0300, 0.0200, 0.0120), 0.0040, (-18, 0, 0), lo=True)                                    # penahan tangan
    n = 7 if m.ringan else 20
    lu, da = [], []
    for i in range(n + 1):
        a = math.radians(-10 + 200 * i / n)
        lu.append((math.cos(a) * 0.0225, math.sin(a) * 0.0225))
        da.append((math.cos(a) * 0.0200, math.sin(a) * 0.0200))
    pr(m, H, lu + da[::-1], 0.2350, "z", (0, YL + 0.0020, -0.3300), 0.0005)
    for i in range(8):
        for a in (8, 50, 130, 172):
            zz = -0.2360 - i * 0.0270
            c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
            with m.halus(), m.grup((c * 0.0226, YL + 0.0020 + s_ * 0.0226, zz), (0, 0, a - 90)):
                pr(m, "karet", oval(0.0080, 0.0180, 0.0039, 6), 0.0007, "y", (0, 0, 0), 0)
                tb(m, H, [(px, 0.0003, pz) for px, pz in oval(0.0092, 0.0192, 0.0045, 6)], 0.0007, 4, 8, False, True)
    # laras, blok gas, peredam tergenang
    sl(m, R, (0, YL, -0.4700), 0.0098, 0.0600, "z", 0.0006, 12, 40)
    kt(m, S, (0, YL + 0.0100, -0.4580), (0.0240, 0.0360, 0.0220), 0.0030, lo=True)
    sl(m, "k3l:krom", (0, YL + 0.0220, -0.4710), 0.0050, 0.0060, "z", 0.0008, 6, 6)
    bb(m, S, (0, YL, -0.6050), [(0.0062, 0.010), (0.0066, 0.0), (0.0150, 0.0), (0.0172, 0.0025), (0.0172, 0.0220), (0.0150, 0.0240), (0.0150, 0.0300), (0.0172, 0.0320), (0.0172, 0.0540),
                               (0.0150, 0.0560), (0.0150, 0.0620), (0.0172, 0.0640), (0.0172, 0.1000), (0.0120, 0.1060)], 16, 48, "z")
    sl(m, "karet", (0, YL, -0.5965), 0.0064, 0.0040, "z", 0, 10, 28)
    for zz in (-0.5930, -0.5620, -0.5230):
        for i in range(6):
            a = math.radians(30 + 60 * i)
            with m.halus(), m.grup((math.cos(a) * 0.0172, YL + math.sin(a) * 0.0172, zz), (0, 0, math.degrees(a) - 90)):
                pr(m, "karet", oval(0.0060, 0.0150, 0.0029, 6), 0.0008, "y", (0, 0, 0), 0)
    sl(m, "k3c:kuning", (0, YL, -0.5080), 0.0175, 0.0060, "z", 0.0006, 16, 48)
    # rel atas
    kt(m, S, (0, 0.0985, -0.1300), (0.0160, 0.0060, 0.3000), 0.0008, lo=True)
    for i in range(20):
        if m.ringan and i % 2 and not 0:
            continue
        kt(m, S, (0, 0.1025, 0.0120 - i * 0.0150), (0.0210, 0.0046, 0.0086), 0.0008)
    # pejera lipat di ujung rel, pas di bawah lingkar bidik
    pr(m, S, [(-0.4640, 0.0960), (-0.4640, 0.1190), (-0.4600, 0.1230), (-0.4540, 0.1200), (-0.4480, 0.0960)], 0.0050, "x", (0, 0, 0), 0.0008)
    for s in (-1, 1):
        pr(m, S, [(-0.4650, 0.0960), (-0.4620, 0.1240), (-0.4560, 0.1240), (-0.4500, 0.0960)], 0.0026, "x", (s * 0.0080, 0, 0), 0.0006)
    # bidikan titik merah: alas, rumah lensa persegi bersudut bulat, lampu; jalur pandang benar-benar berlubang
    kt(m, S, (0, 0.1090, -0.0820), (0.0270, 0.0100, 0.0620), 0.0020, lo=True)
    lw, lh, tb_ = 0.0330, 0.0300, 0.0036
    luar, dalam = oval(lw + 2 * tb_, lh + 2 * tb_, 0.0090, 3 if m.ringan else 8), oval(lw, lh, 0.0060, 3 if m.ringan else 8)
    k = len(luar)
    for i in range(k):
        j = (i + 1) % k
        pr(m, P, [luar[i], luar[j], dalam[j], dalam[i]], 0.0340, "z", (0, YB, -0.0900), 0)
    pr(m, "kaca", dalam, 0.0010, "z", (0, YB, -0.1020), 0)
    sl(m, "led:r", (0, YB, -0.1012), 0.00055, 0.0006, "z", 0, 8, 8)
    sl(m, S, (0.0240, 0.1140, -0.0800), 0.0070, 0.0100, "x", 0.0010, 10, 32)
    sl(m, S, (-0.0215, 0.1100, -0.0960), 0.0046, 0.0060, "x", 0.0010, 6, 6)
    with m.halus():
        for i in range(16):
            a = math.tau * i / 16
            kt(m, S, (0.0250, 0.1140 + math.cos(a) * 0.0070, -0.0800 + math.sin(a) * 0.0070), (0.0070, 0.0012, 0.0012), 0.0003, (math.degrees(a), 0, 0))
    # popor rangka pendek: dua batang dan bantalan karet
    for yy, r in ((0.0760, 0.0060), (0.0520, 0.0050)):
        sl(m, S, (0, yy, 0.1040), r, 0.1080, "z", 0.0005, 8, 28)
    kt(m, S, (0, 0.0640, 0.0580), (0.0260, 0.0420, 0.0100), 0.0020, lo=True)
    pr(m, P, [(0.1520, 0.0880), (0.1660, 0.0900), (0.1700, 0.0860), (0.1660, 0.0060), (0.1580, 0.0020), (0.1460, 0.0400)], 0.0280, "x", (0, 0, 0), 0.0040, lo=True)
    pr(m, "k3b:arang", [(0.1660, 0.0900), (0.1770, 0.0880), (0.1800, 0.0820), (0.1740, 0.0080), (0.1660, 0.0040)], 0.0310, "x", (0, 0, 0), 0.0030, lo=True)
    cincin(m, S, (-0.0200, 0.0640, 0.0500), 0.0090, 0.0016, "x", (10, 4), (32, 10))
    # tulisan
    with m.halus():
        ukir(m, "AR-7", (-0.0201, 0.0700, -0.1860), 0.0130, KIRI)
        ukir(m, "NEREID ARSENAL\nSENAPAN SELAM 5,7", (-0.0201, 0.0700, -0.0500), 0.0056, KIRI)
        ukir(m, "AR-7   No. 0071", (0.0201, 0.0880, -0.1880), 0.0060, KANAN)
        ukir(m, "O  1  A", (-0.0172, 0.0590, 0.0100), 0.0044, KIRI)
        for s in (-1, 1):
            kt(m, "k3c:kuning", (s * 0.0201, 0.0760, -0.2090), (0.0004, 0.0300, 0.0050), 0)
    with bg(m, "slide", (0.0195, 0.0790, -0.1180)):
        kt(m, "k3l:krom", (0.0002, -0.0004, 0), (0.0030, 0.0118, 0.0600), 0.0010, lo=True)
        with m.halus():
            for i in range(6):
                kt(m, S, (0.0019, 0, 0.0080 + i * 0.0034), (0.0006, 0.0090, 0.0010), 0)
        sl(m, S, (0.0090, 0.0010, -0.0190), 0.0042, 0.0180, "x", 0.0008, 8, 28)
        sl(m, "k3b:arang", (0.0215, 0.0010, -0.0190), 0.0066, 0.0110, "x", 0.0020, 10, 32, lob=True)
    with bg(m, "magasin", SUMUR):
        magasin(m)


@benda(3200, 1024, "V3 barang", 0.002, bobot="muka-atas")
def k3_peluru_ar7(m):
    # kaleng peluru baja terbuka 0,15 x 0,085 x 0,07 dan satu magasin penuh bersandar di depannya
    kt(m, "k3c:olive", (0, 0.0400, -0.0250), (0.1500, 0.0800, 0.0680), 0.0040, lo=True)
    kt(m, "karet", (0, 0.0803, -0.0250), (0.1420, 0.0012, 0.0600), 0)
    for i in range(9):
        for j in range(3):
            with m.grup((-0.0600 + i * 0.0150, 0.0620, -0.0430 + j * 0.0180), (90, 0, 0)):
                bb(m, "k3l:kuningan", (0, 0, 0), [(0.0044, 0.0), (0.0044, -0.0200), (0.0031, -0.0235)], 6, 20, "z", tutup=not m.ringan)
                bb(m, "k3l:tembaga", (0, 0, 0), [(0.0029, -0.0230), (0.0025, -0.0310), (0.0003, -0.0400)], 6, 20, "z", tutup=not m.ringan)
    kt(m, "k3c:olive", (0, 0.1120, -0.0680), (0.1540, 0.0660, 0.0060), 0.0020, (-16, 0, 0), lo=True)              # tutup terbuka
    for s in (-1, 1):
        sl(m, "k3l:gelap", (s * 0.0480, 0.0800, -0.0610), 0.0036, 0.0260, "x", 0.0006, 6, 20)
    kt(m, "k3l:gelap", (0, 0.0660, 0.0100), (0.0260, 0.0240, 0.0050), 0.0012)
    for s in (-1, 1):
        with m.halus():
            kt(m, "k3c:olive", (s * 0.0752, 0.0400, -0.0250), (0.0016, 0.0560, 0.0440), 0.0006)
    from k3_b import label
    label(m, "5,7  AR-7", (-0.0230, 0.0340, 0.0091), 0.0900, 0.0340, 0.0150, "k3c:kuning", "tinta")
    with m.grup((0.0850, 0.0130, 0.0460), (0, 174, 90)):
        magasin(m)


@benda(900, 1024, "V3 barang", 0.002, balik=False, bobot="dua")
def k3_papan_nama(m):
    # papan nama ruang 1,10 x 0,26 x 0,035; asal di tengah punggung, muka +Z; tulisan digambar Godot (Label3D)
    S = "k3l:gelap"
    kt(m, S, (0, 0, 0.0070), (1.0800, 0.2400, 0.0140), 0.0020, lo=True)
    kt(m, "k3C:papan", (0, 0.0100, 0.0170), (1.0500, 0.2000, 0.0100), 0.0030, lo=True)
    for s in (-1, 1):
        kt(m, S, (0, s * 0.1220, 0.0175), (1.1000, 0.0160, 0.0350), 0.0040, lo=True)
        kt(m, S, (s * 0.5420, 0, 0.0175), (0.0160, 0.2300, 0.0350), 0.0040, lo=True)
        for t in (-1, 1):
            sl(m, "k3l:krom", (s * 0.5120, 0.0100 + t * 0.0780, 0.0240), 0.0090, 0.0060, "z", 0.0015, 6, 6)
            with m.halus():
                sl(m, S, (s * 0.5120, 0.0100 + t * 0.0780, 0.0222), 0.0130, 0.0016, "z", 0.0004, 8, 28)
    kt(m, S, (0, -0.1010, 0.0170), (0.9240, 0.0260, 0.0140), 0.0020, lo=True)
    with bg(m, "lampu", (0, -0.1010, 0.0250)):
        kt(m, "led:g", (0, 0, 0), (0.9000, 0.0180, 0.0060), 0.0020)
