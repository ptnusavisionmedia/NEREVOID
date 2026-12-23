"""Barang yang diambil dan dibaca. Koordinat game: Y atas, Z depan (meter). Titik asal sama dengan model lama."""
import math
from alat import item

KECIL, AMBIL = 600, 2000


@item(AMBIL, 1024, "B01/B02")
def modul_daya(m):
    # modul daya berusuk: asal di alas tengah, muka +Z, 0,50 x 0,40 x 0,72
    m.kotak("cat:kuning", (0, 0.185, -0.015), (0.46, 0.31, 0.64), 0.016)
    for z in (-0.314, 0.3):
        m.kotak("cat:gelap", (0, 0.185, z), (0.5, 0.35, 0.05), 0.014)
    for i in range(7):
        for s in (-1, 1):
            m.kotak("baja:gelap", (s * 0.237, 0.185, -0.23 + i * 0.07), (0.024, 0.26, 0.022), 0.004)
    for x in (-0.19, 0.19):
        for z in (-0.25, 0.23):
            m.kotak("karet", (x, 0.015, z), (0.07, 0.03, 0.09), 0.006)
    m.pipa("baja", [(-0.15, 0.33, 0.0), (-0.14, 0.385, 0.0), (0.14, 0.385, 0.0), (0.15, 0.33, 0.0)], 0.014, 0.03)
    m.silinder("karet", (0, 0.385, 0), 0.022, 0.17, "x", 0.005, 16)
    m.kotak("cat:hitam", (0, 0.185, 0.33), (0.4, 0.27, 0.014), 0.006)
    for x in (-0.175, 0.175):
        for y in (0.075, 0.295):
            m.baut("baja:krom", (x, y, 0.337), 0.013)
    m.lampu("led:g", (0.12, 0.265, 0.337), 0.016)
    m.lampu("led:a", (-0.12, 0.265, 0.337), 0.016)
    m.kotak("baja:kuningan", (0, 0.105, 0.342), (0.19, 0.085, 0.012), 0.004)
    for i in range(5):
        m.silinder("baja:tembaga", (-0.066 + i * 0.033, 0.105, 0.352), 0.011, 0.018, "z", 0.003, 10)
    m.pelat_label("MODUL DAYA  NDR-4\n48 V  •  120 A", (0, 0.2, 0.338), 0.2, 0.06, 0.019, "cat:putih", "tinta")
    m.garis_bahaya((0, 0.185, -0.3395), 0.42, 0.09, 9, (0, 180, 0))
    m.pelat_label("BAHAYA\nTEGANGAN TINGGI", (0, 0.29, -0.34), 0.24, 0.07, 0.022, "cat:kuning", "tinta", (0, 180, 0))
    # versi tertancap di soket B02: hanya muka dan sebagian badan, asal di pelat soket (menonjol ke +Z)
    with m.bagian("tancap"):
        m.kotak("cat:kuning", (0, 0, 0.085), (0.46, 0.32, 0.15), 0.014)
        for i in range(2):
            for s in (-1, 1):
                m.kotak("baja:gelap", (s * 0.237, 0, 0.05 + i * 0.06), (0.02, 0.27, 0.02), 0.004)
        m.kotak("cat:hitam", (0, 0, 0.167), (0.4, 0.26, 0.014), 0.006)
        for x in (-0.175, 0.175):
            for y in (-0.105, 0.105):
                m.baut("baja:krom", (x, y, 0.174), 0.012)
        m.lampu("led:g", (0.1, 0.06, 0.174), 0.016)
        m.lampu("led:a", (-0.1, 0.06, 0.174), 0.016)
        m.pipa("baja", [(-0.13, 0.155, 0.11), (-0.12, 0.19, 0.12), (0.12, 0.19, 0.12), (0.13, 0.155, 0.11)], 0.012, 0.02)
        m.pelat_label("MODUL DAYA  NDR-4\nTERPASANG", (0, -0.045, 0.175), 0.22, 0.07, 0.02, "cat:putih", "tinta")


@item(AMBIL, 512, "B01/C01")
def roda_katup(m):
    # roda katup besi cor R 0,30 menghadap +Z, asal di pusat hub
    m.torus("cat:kuning", (0, 0, 0), 0.288, 0.024, 56, 12, "z")
    with m.halus():
        for i in range(30):
            a = i * math.tau / 30
            m.bola("cat:kuning", (math.cos(a) * 0.288, math.sin(a) * 0.288, 0.02), 0.012, 0.012, 0.008, 10, 6)
    m.profil("baja:tua", (0, 0, 0), [(0.066, -0.045), (0.062, 0.01), (0.04, 0.032), (0.028, 0.038)], 24, "z")
    for i in range(5):
        a = i * math.tau / 5 + math.pi / 2
        c, s = math.cos(a), math.sin(a)
        m.pipa("cat:kuning", [(c * 0.045, s * 0.045, -0.008), (c * 0.165, s * 0.165, 0.028), (c * 0.284, s * 0.284, 0)], 0.017, 0.08)
    m.silinder("baja:krom", (0, 0, 0.042), 0.027, 0.03, "z", 0.004, 6)
    m.kotak("baja:gelap", (0, 0, 0.06), (0.022, 0.022, 0.01), 0.002)
    m.torus("baja", (0.05, -0.29, 0.023), 0.014, 0.0025, 16, 6, "z")
    m.kotak("baja:kuningan", (0.05, -0.335, 0.032), (0.085, 0.055, 0.004), 0.002)
    m.teks("tinta", "P-03", (0.05, -0.335, 0.035), 0.028)


@item(KECIL, 512, "B03/B04")
def kartu(m):
    # kartu akses 9 x 5,8 cm rebah; asal di pusat kartu
    m.kotak("cat:krem", (0, 0, 0), (0.09, 0.005, 0.058), 0.0022)
    with m.halus():
        m.kotak("tinta", (0, 0.0028, 0.019), (0.09, 0.0006, 0.009), 0)
        m.kotak("cat:biru", (0, 0.0028, -0.022), (0.09, 0.0006, 0.012), 0)
        m.kotak("cat:abu", (-0.027, 0.0029, -0.002), (0.022, 0.0008, 0.027), 0)
        m.bola("cat:krem", (-0.027, 0.0031, -0.007), 0.005, 0.0004, 0.006, 10, 6)
        m.bola("cat:gelap", (-0.027, 0.0031, 0.005), 0.009, 0.0004, 0.006, 10, 6)
        m.kotak("baja:kuningan", (0.028, 0.003, -0.002), (0.014, 0.0008, 0.012), 0)
    m.teks("tinta", "STASIUN NADIR", (0.005, 0.0036, -0.022), 0.0075, (-90, 0, 0))
    m.teks("tinta", "RATIH\nPENELITI  K-4", (0.008, 0.0036, -0.001), 0.0065, (-90, 0, 0))
    m.torus("baja:krom", (-0.052, 0.001, 0), 0.008, 0.0015, 12, 4, "y")
    with m.bagian("klip"):
        # dudukan klip pada terminal: asal sama dengan kartu
        m.kotak("cat:gelap", (0, -0.011, 0), (0.14, 0.016, 0.09), 0.003)
        for x in (-0.052, 0.052):
            m.kotak("baja:krom", (x, -0.002, 0), (0.008, 0.006, 0.07), 0.001)


@item(AMBIL, 1024, "B04/C04")
def koper(m):
    # koper arsip kedap air 0,62 x 0,30 x 0,44; asal di alas tengah
    for y, h in ((0.078, 0.156), (0.222, 0.108)):
        m.kotak("plastik:hitam", (0, y, 0), (0.6, h, 0.4), 0.034)
    m.kotak("karet", (0, 0.166, 0), (0.592, 0.016, 0.394), 0.004)
    for y in (0.152, 0.183):
        m.kotak("plastik:hitam", (0, y, 0), (0.622, 0.016, 0.422), 0.006)
    for x in (-0.22, -0.11, 0.11, 0.22):
        m.kotak("plastik:hitam", (x, 0.28, 0), (0.046, 0.016, 0.32), 0.006)
    for x in (-0.29, 0.29):
        for z in (-0.19, 0.19):
            for y in (0.026, 0.254):
                m.kotak("baja:gelap", (x, y, z), (0.042, 0.05, 0.042), 0.008)
    for x in (-0.175, 0.175):
        m.kotak("cat:oranye", (x, 0.172, 0.216), (0.072, 0.092, 0.018), 0.007)
        for y in (0.138, 0.208):
            m.silinder("baja", (x, y, 0.214), 0.007, 0.086, "x", 0.001, 10)
    m.pipa("karet", [(-0.085, 0.12, 0.2), (-0.075, 0.12, 0.256), (0.075, 0.12, 0.256), (0.085, 0.12, 0.2)], 0.013, 0.028)
    for x in (-0.085, 0.085):
        m.kotak("baja:gelap", (x, 0.12, 0.205), (0.03, 0.036, 0.016), 0.004)
    m.silinder("baja", (0, 0.062, 0.204), 0.02, 0.012, "z", 0.003, 8)
    for x in (-0.22, 0.22):
        m.silinder("baja:gelap", (x, 0.166, -0.208), 0.012, 0.09, "x", 0.002, 10)
    m.pelat_label("ARSIP STASIUN NADIR\nRAHASIA • JANGAN DIBUKA", (0, 0.29, -0.03), 0.17, 0.11, 0.0135, "kertas", "tinta:merah", (-90, 0, 0))
    m.pelat_label("BERKAS S-3", (0, 0.07, 0.202), 0.14, 0.045, 0.022, "kertas", "tinta")


@item(AMBIL, 1024, "B05/C03")
def aktuator(m):
    # aktuator cadangan: asal di alas tengah, tinggi 0,74, badan segi enam kuning dua pita hitam (cocok dengan soket C03)
    m.silinder("baja:gelap", (0, 0.03, 0), 0.2, 0.05, "y", 0.008, 6)
    m.silinder("cat:kuning", (0, 0.265, 0), 0.232, 0.43, "y", 0.016, 6)
    for y in (0.15, 0.38):
        m.silinder("cat:hitam", (0, y, 0), 0.244, 0.066, "y", 0.006, 6)
    for i in range(3):
        a = i * 60
        with m.grup((0, 0, 0), (0, a, 0)):
            for s in (-1, 1):
                m.kotak("baja:gelap", (s * 0.235, 0.265, 0), (0.09, 0.052, 0.085), 0.012)
                m.silinder("baja", (s * 0.255, 0.295, 0), 0.015, 0.014, "y", 0.003, 6)
    m.silinder("baja:tua", (0, 0.5, 0), 0.15, 0.045, "y", 0.008, 24)
    for i in range(8):
        a = i * math.tau / 8
        m.baut("baja:krom", (math.cos(a) * 0.12, 0.525, math.sin(a) * 0.12), 0.016, "y")
    m.profil("cat:gelap", (0, 0, 0), [(0.095, 0.52), (0.08, 0.57), (0.075, 0.585)], 24)
    m.silinder("baja:krom", (0, 0.65, 0), 0.048, 0.16, "y", 0.004, 20)
    m.silinder("baja:tua", (0, 0.738, 0), 0.07, 0.03, "y", 0.006, 6)
    m.pipa("karet", [(0.1, 0.5, 0.08), (0.19, 0.6, 0.14), (0.24, 0.42, 0.16), (0.215, 0.28, 0.125)], 0.02, 0.08)
    for y in (0.5, 0.28):
        m.silinder("baja:kuningan", (0.11 if y > 0.4 else 0.205, y, 0.09 if y > 0.4 else 0.12), 0.028, 0.035, "y", 0.004, 8)
    m.pelat_label("AKT-02\nNADIR 180 bar", (0, 0.265, 0.202), 0.13, 0.065, 0.021, "cat:putih", "tinta")
    # versi terpasang di soket C03: silinder rebah sepanjang -X, asal di pusat soket
    with m.bagian("tancap"):
        m.silinder("cat:kuning", (-0.2, 0, 0), 0.2, 0.27, "x", 0.014, 6)
        for x in (-0.13, -0.27):
            m.silinder("cat:hitam", (x, 0, 0), 0.208, 0.04, "x", 0.004, 6)
        m.silinder("baja:tua", (-0.35, 0, 0), 0.13, 0.035, "x", 0.006, 24)
        for i in range(8):
            a = i * math.tau / 8
            m.silinder("baja:krom", (-0.372, math.cos(a) * 0.1, math.sin(a) * 0.1), 0.015, 0.016, "x", 0.003, 6)
        m.silinder("baja:krom", (-0.4, 0, 0), 0.045, 0.07, "x", 0.004, 16)


@item(AMBIL, 512, "A04/B01/B05/C01/C03 (V1)")
def perban(m):
    # kotak P3K 0,50 x 0,38 x 0,36; asal di alas tengah
    m.kotak("cat:putih", (0, 0.14, 0), (0.49, 0.28, 0.35), 0.035)
    m.kotak("karet", (0, 0.284, 0), (0.496, 0.012, 0.356), 0.004)
    m.kotak("cat:putih", (0, 0.325, 0), (0.49, 0.07, 0.35), 0.026)
    for a, b in ((0.16, 0.052), (0.052, 0.16)):
        m.kotak("cat:hijau", (0, 0.3625, 0), (a, 0.006, b), 0.002)
        m.kotak("cat:hijau", (0, 0.13, 0.178), (a * 0.85, b * 0.85, 0.008), 0.002)
    for x in (-0.15, 0.15):
        m.kotak("baja:krom", (x, 0.285, 0.183), (0.05, 0.072, 0.016), 0.005)
    m.pipa("plastik:hitam", [(-0.09, 0.36, -0.13), (-0.08, 0.395, -0.13), (0.08, 0.395, -0.13), (0.09, 0.36, -0.13)], 0.012, 0.022)
    m.pelat_label("PERBAN STERIL  •  P3K", (0, 0.228, 0.176), 0.27, 0.038, 0.022, "cat:hijau", "tinta:putih")
    for i, x in enumerate((0.175, -0.175)):
        m.silinder("kanvas", (x, 0.395, 0.07), 0.032, 0.07, "x" if i else "z", 0.006, 20)


@item(AMBIL, 1024, "B01/B03/B05/C01/C03 (V1)")
def peluru(m):
    # kotak amunisi logam terbuka 0,50 x 0,38 x 0,36 dengan butir peluru terlihat; asal di alas tengah
    m.kotak("cat:olive", (0, 0.015, 0), (0.48, 0.03, 0.3), 0.008)
    for z in (-0.143, 0.143):
        m.kotak("cat:olive", (0, 0.125, z), (0.48, 0.21, 0.016), 0.005)
    for x in (-0.232, 0.232):
        m.kotak("cat:olive", (x, 0.125, 0), (0.016, 0.21, 0.29), 0.005)
    m.kotak("cat:hitam", (0, 0.155, 0), (0.45, 0.012, 0.27), 0)
    for i in range(8):
        for j in range(3):
            x, z = -0.19 + i * 0.054, -0.085 + j * 0.085
            m.silinder("baja:kuningan", (x, 0.195, z), 0.019, 0.07, "y", 0.002, 8)
            m.silinder("baja:tembaga", (x, 0.247, z), 0.017, 0.038, "y", 0.001, 8, r2=0.005)
    for z in (-0.156, 0.156):
        for y in (0.06, 0.16):
            m.kotak("cat:olive", (0, y, z), (0.42, 0.018, 0.01), 0.003)
    # tutup terbuka, bersandar ke belakang
    with m.grup((0, 0.232, -0.158), (-68, 0, 0)):
        m.kotak("cat:olive", (0, 0, 0.15), (0.49, 0.03, 0.3), 0.008)
        m.kotak("cat:olive", (0, 0.018, 0.15), (0.4, 0.01, 0.2), 0.004)
    m.silinder("baja:gelap", (0, 0.228, -0.158), 0.01, 0.44, "x", 0.002, 10)
    for x in (-0.256, 0.256):
        m.pipa("baja:gelap", [(x, 0.17, -0.07), (x * 1.05, 0.13, -0.06), (x * 1.05, 0.13, 0.06), (x, 0.17, 0.07)], 0.008, 0.012)
    m.pelat_label("AMUNISI 9 mm\n24 BUTIR", (0, 0.11, 0.163), 0.22, 0.075, 0.025, "cat:kuning", "tinta")


@item(AMBIL, 1024, "B05/C01 (V1)")
def pemancar(m):
    # pemancar getar: tabung berkaki dengan antena dan lampu oranye; alas 0,44 x 0,34
    m.kotak("cat:gelap", (0, 0.025, 0), (0.42, 0.05, 0.32), 0.012)
    for x in (-0.175, 0.175):
        for z in (-0.125, 0.125):
            m.baut("baja", (x, 0.05, z), 0.018, "y")
    m.silinder("cat:oranye", (-0.04, 0.19, 0), 0.105, 0.27, "y", 0.012, 28)
    for y in (0.075, 0.305):
        m.silinder("baja:gelap", (-0.04, y, 0), 0.115, 0.028, "y", 0.005, 28)
    for i in range(6):
        m.torus("karet", (-0.04, 0.11 + i * 0.022, 0), 0.107, 0.006, 28, 6)
    m.silinder("baja:tua", (-0.04, 0.33, 0), 0.06, 0.03, "y", 0.006, 24)
    m.lampu("lampu:hangat", (-0.04, 0.345, 0), 0.03, "y")
    m.silinder("baja:krom", (0.145, 0.254, -0.08), 0.008, 0.42, "y", 0.001, 8)
    m.silinder("plastik:hitam", (0.145, 0.06, -0.08), 0.028, 0.04, "y", 0.006, 12)
    m.bola("karet", (0.145, 0.465, -0.08), 0.016, 0.016, 0.016, 10, 8)
    m.kotak("cat:hitam", (0.13, 0.1, 0.07), (0.11, 0.1, 0.09), 0.01)
    m.lampu("led:r", (0.13, 0.11, 0.115), 0.012)
    m.pipa("karet", [(0.08, 0.09, 0.07), (0.05, 0.05, 0.12), (0.02, 0.12, 0.11), (0.0, 0.16, 0.095)], 0.01, 0.03)
    m.pelat_label("PEMANCAR\nGETAR", (-0.04, 0.215, 0.108), 0.11, 0.06, 0.019, "cat:hitam", "tinta:putih")


@item(AMBIL, 512, "A02")
def senter(m):
    # senter selam 0,30 rebah sepanjang X, kepala ke +X; asal di pusat batang
    m.silinder("baja:gelap", (-0.03, 0, 0), 0.031, 0.19, "x", 0.004, 20)
    for i in range(9):
        m.torus("karet", (-0.075 + i * 0.013, 0, 0), 0.031, 0.0032, 20, 6, "x")
    m.silinder("baja:gelap", (-0.14, 0, 0), 0.036, 0.035, "x", 0.008, 16)
    m.silinder("cat:kuning", (0.085, 0, 0), 0.036, 0.04, "x", 0.004, 20, r2=None)
    m.silinder("cat:kuning", (0.128, 0, 0), 0.05, 0.05, "x", 0.008, 20)
    m.torus("baja:krom", (0.155, 0, 0), 0.042, 0.006, 24, 8, "x")
    m.silinder("lampu:putih", (0.152, 0, 0), 0.036, 0.006, "x", 0.001, 20)
    m.kotak("karet", (0.045, 0.034, 0), (0.034, 0.012, 0.018), 0.004)
    m.torus("baja", (-0.168, 0, 0), 0.017, 0.0032, 14, 6, "z")
    with m.bagian("wadah"):
        # baki karet di lantai tempat senter V1 diletakkan; asal di alas tengah
        m.kotak("karet:abu", (0, 0.012, 0), (0.46, 0.024, 0.22), 0.01)
        for z in (-0.1, 0.1):
            m.kotak("karet", (0, 0.035, z), (0.45, 0.03, 0.022), 0.008)
        for x in (-0.215, 0.215):
            m.kotak("karet", (x, 0.035, 0), (0.022, 0.03, 0.2), 0.008)
        for x in (-0.09, 0.09):
            m.kotak("karet", (x, 0.033, 0), (0.03, 0.02, 0.09), 0.006)
        m.pelat_label("SENTER DARURAT", (0, 0.026, 0.075), 0.16, 0.026, 0.015, "cat:kuning", "tinta", (-90, 0, 0))


@item(KECIL, 512, "A02")
def peta(m):
    # peta kertas terlipat tiga pada papan dinding; muka +Z, asal di pusat
    m.kotak("kayu:tua", (0, 0, -0.012), (0.58, 0.42, 0.02), 0.004)
    for i, x in enumerate((-0.17, 0, 0.17)):
        m.kotak("kertas", (x, -0.005, 0.006 + (0.004 if i == 1 else 0)), (0.172, 0.34, 0.004), 0.001, (0, (-7, 0, 7)[i], 0))
    with m.halus():
        for x, y, w, h in ((-0.17, 0.06, 0.12, 0.07), (0.0, 0.0, 0.14, 0.03), (0.17, 0.05, 0.11, 0.09), (0.1, -0.09, 0.09, 0.06), (-0.09, -0.08, 0.1, 0.05)):
            m.kotak("cat:biru", (x, y, 0.016), (w, h, 0.0008), 0)
            m.kotak("kertas", (x, y, 0.0167), (w - 0.012, h - 0.012, 0.0008), 0)
        for i in range(9):
            m.kotak("tinta:merah", (-0.2 + i * 0.05, -0.035, 0.0175), (0.026, 0.006, 0.0008), 0)
    m.teks("tinta", "DENAH STASIUN NADIR\nDEK A  •  B  •  C", (0, 0.135, 0.0185), 0.022)
    for x in (-0.24, 0.24):
        m.baut("baja:kuningan", (x, 0.17, 0.0), 0.014)


@item(KECIL, 512, "A02/B01")
def catatan(m):
    # papan jepit 0,24 x 0,32 rebah; alas di y=0
    m.kotak("kayu:", (0, 0.006, 0), (0.24, 0.012, 0.32), 0.003)
    m.kotak("kertas", (0.004, 0.0135, 0.012), (0.21, 0.002, 0.27), 0, (0, 2.5, 0))
    m.kotak("kertas", (-0.002, 0.0164, 0.014), (0.208, 0.002, 0.268), 0, (0, -1.2, 0))
    m.kotak("baja", (0, 0.02, -0.135), (0.11, 0.012, 0.035), 0.004)
    m.silinder("baja:krom", (0, 0.028, -0.145), 0.008, 0.09, "x", 0.001, 10)
    m.teks("tinta", "CATATAN JAGA", (0, 0.0178, -0.09), 0.019, (-90, 0, 0))
    with m.halus():
        for i in range(8):
            m.kotak("tinta", (-0.008 - (i % 3) * 0.008, 0.0178, -0.045 + i * 0.024), (0.16 - (i % 3) * 0.02, 0.0006, 0.006), 0)
    m.silinder("cat:biru", (0.09, 0.024, 0.06), 0.006, 0.14, "z", 0.001, 8, rot=(0, 14, 0))


@item(KECIL, 512, "A02")
def surat(m):
    # amplop dan lembar surat P01; rebah, alas di y=0
    m.kotak("kertas", (0, 0.002, 0), (0.2, 0.004, 0.14), 0.001)
    m.kotak("kardus", (0.035, 0.0055, 0.02), (0.14, 0.003, 0.09), 0.001, (0, -14, 0))
    with m.halus():
        for i in range(5):
            m.kotak("tinta", (-0.035, 0.0044, -0.045 + i * 0.012), (0.09, 0.0004, 0.0025), 0)
        m.prisma("kardus", [(-0.035, -0.012), (0.105, -0.042), (0.04, 0.02)], 0.0012, "y", (0, 0.0075, 0), 0)
        m.silinder("cat:merah", (0.036, 0.0085, 0.02), 0.011, 0.002, "y", 0.0004, 12)
    m.teks("tinta", "P01", (-0.06, 0.0048, 0.045), 0.024, (-90, 0, 0))


@item(KECIL, 512, "B01")
def kartu_servis(m):
    # kartu servis P02 dua muka, tergantung pada engsel tiang; asal di engsel, kartu ke +X
    m.kotak("kertas", (0.22, 0, -0.01), (0.4, 0.55, 0.01), 0.002)
    m.kotak("baja:tua", (0.22, 0.265, -0.01), (0.41, 0.035, 0.016), 0.003)
    m.silinder("baja", (0, 0, 0), 0.012, 0.6, "y", 0.002, 8)
    for y in (-0.22, 0.22):
        m.torus("baja:tua", (0.012, y, -0.004), 0.014, 0.0035, 12, 6, "y")
    for z, yaw in ((-0.0045, 0), (-0.0155, 180)):
        with m.grup((0.22, 0, z), (0, yaw, 0)):
            m.teks("tinta", "KARTU SERVIS  P02", (0, 0.2, 0.0008), 0.033)
            with m.halus():
                for i in range(9):
                    m.kotak("tinta", (0, 0.12 - i * 0.038, 0.0006), (0.33, 0.0022, 0.0006), 0)
                m.kotak("tinta", (-0.06, 0, 0.0006), (0.0022, 0.3, 0.0006), 0)
            m.teks("tinta:merah", "DIPERIKSA", (0.07, -0.22, 0.001), 0.03, (0, 0, 8))


@item(KECIL, 512, "B05")
def papan_p03(m):
    # papan jepit dinding untuk lembar P03 (teks lembar tetap dari Godot); muka +Z, asal di pusat
    m.kotak("baja:tua", (0, 0, -0.012), (0.98, 0.46, 0.016), 0.004)
    for x in (-0.32, 0.32):
        m.kotak("baja:krom", (x, 0.222, 0.004), (0.07, 0.04, 0.024), 0.005)
    for x in (-0.465, 0.465):
        for y in (-0.2, 0.2):
            m.baut("baja", (x, y, -0.004), 0.013)


@item(KECIL, 512, "lempar")
def kaleng(m):
    # kaleng bekas r 0,07 tinggi 0,14; asal di pusat
    m.profil("baja", (0, 0, 0), [(0.06, -0.07), (0.07, -0.064), (0.066, -0.055), (0.068, -0.02), (0.063, 0.004), (0.068, 0.03), (0.066, 0.055), (0.07, 0.064), (0.062, 0.07)], 16)
    m.profil("cat:merah", (0, 0, 0), [(0.0695, -0.045), (0.0695, -0.022), (0.0652, 0.004), (0.0695, 0.028), (0.0695, 0.045)], 16, "y", False)
    m.torus("baja:krom", (0.012, 0.072, 0), 0.016, 0.003, 12, 4, "y")
    m.teks("tinta:putih", "SARDIN", (0, 0.022, 0.071), 0.02)


@item(AMBIL, 512, "lempar")
def pemancar_aktif(m):
    # pemancar kecil yang dilempar r 0,07 tinggi 0,2; asal di pusat
    m.silinder("cat:oranye", (0, 0, 0), 0.062, 0.16, "y", 0.008, 16)
    for y in (-0.085, 0.085):
        m.silinder("baja:gelap", (0, y, 0), 0.07, 0.03, "y", 0.008, 16)
    for i in range(3):
        m.torus("karet", (0, -0.035 + i * 0.035, 0), 0.064, 0.006, 16, 6)
    m.silinder("lampu:hangat", (0, 0.11, 0), 0.022, 0.022, "y", 0.006, 10)
    for x in (-0.03, 0.03):
        m.silinder("baja:krom", (x, 0.125, 0), 0.004, 0.06, "y", 0.001, 6)


@item(KECIL, 512, "A02")
def kunci_pas(m):
    # kunci pas 0,30 rebah sepanjang X; alas di y=0
    m.kotak("baja", (0, 0.009, 0), (0.22, 0.014, 0.028), 0.005)
    for s in (-1, 1):
        m.silinder("baja", (s * 0.125, 0.01, 0), 0.026, 0.018, "y", 0.005, 14)
        m.kotak("cat:hitam", (s * 0.145, 0.0198, 0), (0.022, 0.001, 0.018), 0)
    m.kotak("kertas", (0.0, 0.0175, 0), (0.07, 0.002, 0.03), 0)
    m.teks("tinta", "J-07  19mm", (0.0, 0.0188, 0), 0.011, (-90, 0, 0))
