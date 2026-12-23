"""Alat dinding dan mekanisme dek A dan B. Titik asal dan ukuran luar mengikuti model lama."""
import math
from alat import item

AMBIL, DINDING, BESAR = 2000, 2500, 6000


def pelat_baut(m, spec, pos, w, h, t, inset=0.02, r=0.008):
    """pelat tegak menghadap +Z dengan baut di sudut; pos = pusat"""
    x, y, z = pos
    m.kotak(spec, pos, (w, h, t), min(0.008, t * 0.4))
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.baut("baja", (x + sx * (w / 2 - inset), y + sy * (h / 2 - inset), z + t / 2), r)


@item(DINDING, 512, "A02/A03/A04")
def tombol_dinding(m):
    # panel tombol: pangkal pelat di z=0, muka +Z; 0,34 x 0,46 x 0,115
    pelat_baut(m, "cat:gelap", (0, 0, 0.03), 0.34, 0.46, 0.06)
    m.kotak("cat:hitam", (0, 0, 0.066), (0.27, 0.39, 0.012), 0.004)
    m.torus("cat:kuning", (0, 0.02, 0.073), 0.092, 0.01, 32, 8, "z")
    m.silinder("baja:krom", (0, 0.02, 0.078), 0.078, 0.014, "z", 0.003, 28)
    m.profil("cat:kuning", (0, 0.02, 0.085), [(0.062, 0.0), (0.066, 0.012), (0.056, 0.025), (0.03, 0.03)], 28, "z")
    m.pipa("karet", [(-0.1, -0.23, 0.035), (-0.1, -0.28, 0.035), (-0.1, -0.34, 0.006)], 0.016, 0.04)
    m.silinder("baja", (-0.1, -0.235, 0.035), 0.024, 0.024, "y", 0.004, 8)
    m.pelat_label("TEKAN", (0, -0.14, 0.074), 0.2, 0.06, 0.028, "kertas", "tinta")
    with m.bagian("lampu"):
        # lensa lampu; bahan ditentukan saat dipasang (amber atau hijau)
        m.silinder("led:a", (0, 0.158, 0.082), 0.024, 0.016, "z", 0.005, 16)
    with m.bagian("kerah"):
        m.torus("baja:krom", (0, 0.158, 0.074), 0.028, 0.006, 20, 8, "z")


@item(DINDING, 512, "A03")
def tiang_tombol(m):
    # dudukan berdiri 1,24 m untuk panel tombol; asal di alas tengah
    m.kotak("cat:gelap", (0, 0.61, 0), (0.36, 1.19, 0.36), 0.016)
    for x in (-0.185, 0.185):
        for z in (-0.185, 0.185):
            m.kotak("baja:gelap", (x, 0.6, z), (0.03, 1.18, 0.03), 0.006)
    m.kotak("baja", (0, 1.22, 0), (0.46, 0.04, 0.46), 0.012)
    m.kotak("cat:hitam", (0, 0.03, 0), (0.5, 0.06, 0.5), 0.012)
    for x in (-0.2, 0.2):
        for z in (-0.2, 0.2):
            m.baut("baja", (x, 0.062, z), 0.022, "y")
    m.garis_bahaya((0, 0.2, 0.1815), 0.33, 0.14, 7)


@item(DINDING, 512, "A03r")
def penguji_dinding(m):
    # penguji dinding dok: transduser bundar + tombol; ukuran sama dengan panel tombol
    pelat_baut(m, "cat:abu", (0, 0, 0.03), 0.34, 0.46, 0.06)
    m.torus("baja:gelap", (0, 0.09, 0.07), 0.095, 0.015, 32, 8, "z")
    for i in range(4):
        m.torus("baja:tua", (0, 0.09, 0.064), 0.02 + i * 0.019, 0.004, 28, 6, "z")
    m.silinder("baja:krom", (0, -0.075, 0.072), 0.052, 0.022, "z", 0.005, 24)
    m.silinder("cat:merah", (0, -0.075, 0.094), 0.038, 0.03, "z", 0.01, 24)
    m.pelat_label("UJI DINDING DOK", (0, -0.175, 0.062), 0.24, 0.05, 0.022, "cat:kuning", "tinta")
    m.pipa("karet", [(0.11, 0.23, 0.035), (0.11, 0.3, 0.035), (0.11, 0.35, 0.006)], 0.016, 0.04)


@item(DINDING, 512, "A02/B03/C01/C03")
def tuas_kotak(m):
    # rumah tuas 0,34 x 0,30 x 0,10, muka +Z, asal di pusat rumah; tuas terpisah berporos di muka
    pelat_baut(m, "cat:hitam", (0, 0, 0), 0.34, 0.3, 0.1)
    m.kotak("cat:gelap", (0, 0, 0.056), (0.1, 0.22, 0.012), 0.004)
    m.kotak("karet", (0, 0, 0.0625), (0.022, 0.18, 0.004), 0)
    for x in (-0.05, 0.05):
        m.silinder("baja:gelap", (x, -0.02, 0.085), 0.022, 0.02, "x", 0.003, 14)
    with m.bagian("tuas"):
        # asal = poros; lurus ke +Y, dimiringkan dari Godot
        m.silinder("baja", (0, 0, 0), 0.018, 0.09, "x", 0.003, 14)
        m.silinder("baja:krom", (0, 0.135, 0), 0.016, 0.27, "y", 0.002, 12)
        m.silinder("karet", (0, 0.24, 0), 0.028, 0.09, "y", 0.008, 14)
        m.bola("led:r", (0, 0.305, 0), 0.042, 0.042, 0.042, 18, 12)


@item(BESAR, 1024, "A03/A04")
def daun_sekat(m):
    # daun sekat geser 2,5 x 2,7 x 0,14 (tebal di Z), asal di pusat daun
    m.kotak("cat:gelap", (0, 0, 0), (2.5, 2.7, 0.1), 0.012)
    for z in (-0.06, 0.06):
        s = 1 if z > 0 else -1
        for x in (-1.21, 1.21):
            m.kotak("baja:gelap", (x, 0, z), (0.08, 2.7, 0.022), 0.006)
        for y in (-1.31, 1.31, 0.45):
            m.kotak("baja:gelap", (0, y, z), (2.34, 0.08, 0.022), 0.006)
        for x in (-0.58, 0.58):
            m.kotak("cat:abu", (x, 0.89, s * 0.054), (1.06, 0.72, 0.012), 0.004)
            m.kotak("cat:abu", (x, -0.23, s * 0.054), (1.06, 1.18, 0.012), 0.004)
        for i in range(13):
            for y in (-1.31, 1.31):
                m.baut("baja", (-1.14 + i * 0.19, y, z + s * 0.011) if s > 0 else (-1.14 + i * 0.19, y, z - 0.011), 0.018, "z")
        yaw = 0 if s > 0 else 180
        m.garis_bahaya((0, -1.02, s * 0.0725), 2.3, 0.26, 14, (0, yaw, 0))
        m.pelat_label("SEKAT KEDAP\nJANGAN MENGHALANGI", (0, 0.89, s * 0.062), 0.8, 0.22, 0.06, "cat:kuning", "tinta", (0, yaw, 0))
        m.torus("baja", (s * 0.75, 0.02, s * 0.095), 0.13, 0.016, 28, 8, "z")
        for x in (-0.11, 0.11):
            m.silinder("baja", (s * 0.75 + x, 0.02, s * 0.078), 0.014, 0.04, "z", 0.003, 8)


@item(BESAR, 1024, "B03")
def daun_lab(m):
    # daun sekat putar lab: dari engsel ke +X sepanjang 2,6; y 0,1..2,1; tebal 0,2
    m.kotak("cat:muda", (1.3, 1.1, 0), (2.56, 1.96, 0.13), 0.012)
    for y in (0.12, 2.08):
        m.kotak("cat:kuning", (1.3, y, 0), (2.6, 0.06, 0.2), 0.01)
    m.kotak("baja:gelap", (2.57, 1.1, 0), (0.07, 2.0, 0.2), 0.01)
    m.silinder("baja:tua", (0.02, 1.1, 0), 0.075, 2.03, "y", 0.006, 16)
    for y in (0.4, 1.1, 1.8):
        m.silinder("baja", (0.02, y, 0), 0.1, 0.14, "y", 0.01, 16)
    for s in (-1, 1):
        for x in (0.14, 0.9, 1.7, 2.46):
            m.kotak("cat:gelap", (x, 1.1, s * 0.074), (0.07, 1.9, 0.02), 0.006)
            for y in (0.28, 0.72, 1.48, 1.92):
                m.baut("baja", (x, y, s * 0.085), 0.018, "z")
        m.garis_bahaya((1.3, 0.3, s * 0.0665), 2.3, 0.3, 13, (0, 0 if s > 0 else 180, 0))


@item(DINDING, 512, "A02")
def pipa_ketuk(m):
    # pipa yang diketuk: tegak 3,4 m, asal di lantai pada sumbu pipa
    m.silinder("baja", (0, 1.7, 0), 0.088, 3.4, "y", 0.001, 24)
    for y in (0.04, 2.0, 3.36):
        m.silinder("baja:gelap", (0, y, 0), 0.125, 0.06, "y", 0.008, 24)
        for i in range(6):
            a = i * math.tau / 6
            m.baut("baja:tua", (math.cos(a) * 0.107, y + 0.03, math.sin(a) * 0.107), 0.012, "y")
    for y in (0.5, 2.6):
        m.silinder("cat:gelap", (0, y, 0), 0.105, 0.09, "y", 0.008, 24)
        m.kotak("cat:gelap", (0.12, y, 0), (0.09, 0.07, 0.07), 0.008)
    m.silinder("cat:abu", (0, 1.2, 0), 0.096, 0.2, "y", 0.006, 24)
    with m.halus():
        for dx, dy in ((-0.0, 0.03), (-0.0, -0.035), (0.0, 0.065)):
            m.bola("baja:krom", (-0.095, 1.2 + dy, dx), 0.004, 0.018, 0.022, 10, 6)


def _konsol(m, w, h, d, layar):
    """konsol berdiri dengan layar miring menghadap +Z; asal di alas tengah"""
    m.kotak("cat:hitam", (0, 0.04, -0.02), (w * 0.96, 0.08, d * 0.86), 0.01)
    m.kotak("cat:gelap", (0, h * 0.5 + 0.02, -0.03), (w, h - 0.1, d - 0.06), 0.02)
    for x in (-w / 2, w / 2):
        m.kotak("cat:abu", (x, h * 0.55, -0.03), (0.03, h - 0.04, d - 0.02), 0.01)
    for i in range(6):
        m.kotak("karet", (0, 0.2 + i * 0.045, d / 2 - 0.058), (w * 0.6, 0.016, 0.006), 0)
    for x in (-w * 0.38, w * 0.38):
        for y in (0.14, 0.72):
            m.baut("baja", (x, y, d / 2 - 0.06), 0.014)
    with m.grup((0, h + 0.18, 0.05), (-40, 0, 0)):
        m.kotak("cat:hitam", (0, 0, 0), (w * 0.94, 0.46, 0.06), 0.014)
        m.kotak(layar, (0, 0.02, 0.033), (w * 0.82, 0.34, 0.006), 0)
        for x in (-w * 0.44, w * 0.44):
            for y in (-0.19, 0.19):
                m.baut("baja:krom", (x, y, 0.032), 0.011)
    with m.grup((0, h + 0.02, d / 2 - 0.1), (-12, 0, 0)):
        m.kotak("cat:hitam", (0, 0, 0), (w * 0.8, 0.06, 0.2), 0.012)
        for i in range(5):
            m.silinder("cat:merah" if i == 0 else "baja:krom", (-w * 0.28 + i * w * 0.14, 0.04, 0.0), 0.022, 0.024, "y", 0.006, 14)


@item(BESAR, 1024, "A04")
def panel_status(m):
    _konsol(m, 0.9, 1.08, 0.5, "layar:biru")
    m.pelat_label("STATUS DOK", (0, 0.93, 0.225), 0.4, 0.08, 0.042, "cat:kuning", "tinta")


@item(BESAR, 1024, "A04/A01")
def terminal_timur(m):
    _konsol(m, 0.7, 1.08, 0.5, "layar:hijau")
    m.pelat_label("PANEL STASIUN", (0, 0.93, 0.225), 0.36, 0.075, 0.036, "cat:kuning", "tinta")


@item(AMBIL, 1024, "B01/B05")
def dudukan(m):
    # dudukan barang: 0,9 x 0,95 x 0,7, tampo 1,0 x 0,8 di y 0,92; asal di lantai
    for x in (-0.42, 0.42):
        for z in (-0.32, 0.32):
            m.kotak("cat:gelap", (x, 0.45, z), (0.07, 0.9, 0.07), 0.012)
            m.kotak("baja:gelap", (x, 0.012, z), (0.13, 0.024, 0.13), 0.004)
    m.kotak("cat:abu", (0, 0.45, 0), (0.8, 0.86, 0.6), 0.014)
    for z in (-0.345, 0.345):
        for y in (0.12, 0.8):
            m.kotak("cat:gelap", (0, y, z), (0.84, 0.06, 0.02), 0.006)
    m.kotak("cat:kuning", (0, 0.92, 0), (1.0, 0.06, 0.8), 0.016)
    m.kotak("karet", (0, 0.949, 0), (0.86, 0.01, 0.66), 0)
    for x in (-0.46, 0.46):
        for z in (-0.36, 0.36):
            m.baut("baja", (x, 0.952, z), 0.018, "y")
    m.garis_bahaya((0, 0.3, 0.357), 0.76, 0.28, 8)
    for x in (-0.3, 0.3):
        m.pelat_label("NADIR", (x, 0.66, 0.301), 0.16, 0.05, 0.024, "cat:hitam", "tinta:putih")
    m.silinder("baja", (0, 1.2, -0.3), 0.02, 0.5, "y", 0.002, 10)
    with m.bagian("pelana"):
        # pelana roda katup: asal di pusat
        m.kotak("cat:gelap", (0, -0.018, 0), (0.1, 0.064, 0.12), 0.01)
        for z in (-0.042, 0.042):
            m.kotak("cat:gelap", (0, 0.031, z), (0.1, 0.038, 0.034), 0.008)
        m.kotak("karet", (0, 0.018, 0), (0.088, 0.008, 0.048), 0.002)
        for x in (-0.032, 0.032):
            m.baut("baja", (x, -0.018, 0.06), 0.012)


@item(AMBIL, 512, "B01/B05")
def rahang(m):
    # rahang dudukan kosong: kiri (-X), kanan (+X), pegas di tengah; asal tiap rahang di pusatnya
    for nama, s in (("kiri", -1), ("kanan", 1)):
        with m.bagian(nama):
            m.kotak("cat:kuning", (0, 0.0, 0), (0.08, 0.16, 0.5), 0.012)
            m.kotak("cat:kuning", (-s * 0.055, 0.07, 0), (0.05, 0.028, 0.44), 0.008)
            m.kotak("karet", (-s * 0.043, -0.01, 0), (0.008, 0.09, 0.42), 0.002)
            for z in (-0.17, 0.17):
                m.baut("baja", (s * 0.04, 0, z), 0.018, "x") if s > 0 else m.silinder("baja", (-0.046, 0, z), 0.018, 0.016, "x", 0.003, 6)
    with m.bagian("pegas"):
        m.silinder("baja:krom", (0, 0, 0), 0.06, 0.1, "y", 0.004, 14)
        for i in range(4):
            m.torus("baja:tua", (0, -0.035 + i * 0.026, 0), 0.066, 0.009, 24, 6)


@item(DINDING, 1024, "B01")
def sakelar_k2(m):
    # sakelar J04: alas lantai, muka panel di z=+0,17; pusat panel y=1,25
    m.kotak("cat:gelap", (0, 0.6, 0), (0.55, 1.2, 0.3), 0.02)
    m.kotak("cat:hitam", (0, 0.03, 0), (0.6, 0.06, 0.34), 0.01)
    pelat_baut(m, "cat:hitam", (0, 1.25, 0.17), 0.5, 0.45, 0.04, 0.025, 0.012)
    m.kotak("cat:gelap", (0, 1.25, 0.194), (0.16, 0.24, 0.012), 0.004)
    m.kotak("karet", (0, 1.25, 0.201), (0.03, 0.19, 0.004), 0)
    for x in (-0.15, 0.15):
        m.torus("baja:krom", (x, 1.35, 0.192), 0.036, 0.008, 20, 8, "z")
    m.pelat_label("HIDUP", (-0.15, 1.17, 0.19), 0.09, 0.034, 0.02, "cat:kuning", "tinta")
    m.pelat_label("MATI", (0.15, 1.17, 0.19), 0.09, 0.034, 0.02, "kertas", "tinta")
    m.garis_bahaya((0, 0.95, 0.152), 0.48, 0.14, 8)
    with m.bagian("tuas"):
        # asal = poros tuas
        m.silinder("baja", (0, 0, 0), 0.016, 0.1, "x", 0.003, 12)
        m.silinder("baja:krom", (0, 0.0, 0.055), 0.015, 0.11, "z", 0.002, 12)
        m.silinder("cat:merah", (0, 0.0, 0.125), 0.028, 0.05, "z", 0.008, 14)
    with m.bagian("lampu"):
        m.silinder("led:a", (0, 0, 0), 0.026, 0.016, "z", 0.005, 14)


@item(DINDING, 1024, "B01")
def pelat_k2(m):
    # pelat pemukul barat: tipis di X (muka +X), 1,2 x 1,6 dengan lebar di Z; asal di pusat pelat
    m.kotak("cat:abu", (0, 0, 0), (0.08, 1.2, 1.6), 0.014)
    for y in (-0.52, 0.52):
        m.kotak("baja:gelap", (0.045, y, 0), (0.02, 0.09, 1.56), 0.006)
        for i in range(8):
            m.baut("baja", (0.055, y, -0.7 + i * 0.2), 0.02, "x")
    m.silinder("karat", (0.042, 0, 0), 0.2, 0.006, "x", 0.001, 28)
    m.torus("cat:kuning", (0.045, 0, 0), 0.26, 0.012, 40, 6, "x")
    for y in (-0.65, 0.65):
        for z in (-0.6, 0.6):
            m.kotak("cat:kuning", (0, y, z), (0.1, 0.1, 0.16), 0.014)
    m.pipa("karet", [(0.05, 0.6, -0.5), (0.09, 0.45, -0.55), (0.06, 0.1, -0.62), (0.042, -0.05, -0.3), (0.042, 0.0, -0.2)], 0.014, 0.08)


@item(DINDING, 512, "B01")
def dudukan_pemukul(m):
    # dudukan pemukul K-2: asal di pusat pelat dudukan 0,12 x 0,30 x 0,30
    m.kotak("cat:kuning", (0, 0, 0), (0.11, 0.3, 0.3), 0.014)
    for y in (-0.11, 0.11):
        for z in (-0.11, 0.11):
            m.baut("baja", (-0.056, y, z), 0.016, "x") if False else m.silinder("baja", (-0.06, y, z), 0.016, 0.012, "x", 0.002, 6)
    m.kotak("cat:gelap", (0, 0, 0), (0.075, 1.3, 0.095), 0.008)
    m.kotak("cat:gelap", (0, 0.6, 0), (1.0, 0.075, 0.095), 0.008)
    for x in (-0.47, 0.47):
        m.silinder("baja", (x, 0.6, 0.052), 0.018, 0.012, "z", 0.002, 6)
    m.pipa("cat:gelap", [(0.04, 0.34, 0), (0.3, 0.58, 0)], 0.022)


@item(DINDING, 512, "B01")
def pemukul_b01(m):
    # lengan pemukul; asal di dudukan, kepala ke -X
    for nama, panjang, kepala in (("diam", 0.5, -0.5), ("ketuk", 0.62, -0.72)):
        with m.bagian(nama):
            tengah = -0.22 if nama == "diam" else -0.37
            m.silinder("baja", (tengah, 0, 0), 0.036, panjang, "x", 0.004, 16)
            m.silinder("baja:krom", (tengah - panjang * 0.2, 0, 0), 0.026, panjang * 0.55, "x", 0.002, 16)
            m.silinder("cat:gelap", (tengah + panjang / 2 - 0.045, 0, 0), 0.06, 0.1, "x", 0.01, 16)
            m.silinder("cat:kuning", (kepala, 0, 0), 0.12, 0.15, "x", 0.018, 24)
            m.silinder("baja:gelap", (kepala - 0.068, 0, 0), 0.1, 0.03, "x", 0.006, 24)
            for i in range(6):
                a = i * math.tau / 6
                m.silinder("baja", (kepala + 0.076, math.cos(a) * 0.08, math.sin(a) * 0.08), 0.014, 0.012, "x", 0.002, 6)
            m.pipa("karet", [(tengah + panjang / 2 - 0.05, 0.055, 0.03), (tengah, 0.11, 0.05), (kepala + 0.06, 0.09, 0.05)], 0.011, 0.04)


@item(DINDING, 1024, "B02")
def soket_daya(m):
    # soket modul: pelat 0,56 x 0,46 muka +Z; asal di (z pelat belakang), pin terpisah
    pelat_baut(m, "cat:hitam", (0, 0, -0.04), 0.58, 0.48, 0.04, 0.022, 0.012)
    m.kotak("baja:gelap", (0, 0, -0.02), (0.43, 0.33, 0.03), 0.008)
    for x in (-0.258, 0.258):
        m.kotak("cat:kuning", (x, 0, 0.005), (0.035, 0.3, 0.05), 0.008)
    m.kotak("cat:kuning", (0, -0.19, 0.0), (0.4, 0.035, 0.05), 0.008)
    with m.bagian("pin"):
        m.kotak("karet", (0, 0, 0.0), (0.34, 0.13, 0.012), 0.004)
        for x in (-0.1, 0, 0.1):
            m.silinder("baja:tembaga", (x, 0, 0.032), 0.016, 0.06, "z", 0.005, 12)
            m.torus("baja:kuningan", (x, 0, 0.012), 0.025, 0.005, 16, 6, "z")
        m.pelat_label("PASANG MODUL", (0, 0.195, 0.005), 0.3, 0.052, 0.028, "cat:kuning", "tinta")


@item(DINDING, 1024, "B02")
def panel_beban(m):
    # rangka papan beban 1,0 x 0,62 x 0,06, asal di pusat
    pelat_baut(m, "cat:gelap", (0, 0, 0), 1.0, 0.62, 0.06, 0.028, 0.013)
    m.kotak("cat:hitam", (0, 0.02, 0.033), (0.92, 0.4, 0.008), 0.003)
    for i in range(3):
        x = -0.3 + i * 0.3
        m.kotak("baja:gelap", (x, 0.02, 0.04), (0.27, 0.34, 0.008), 0.003)
        m.pelat_label(("PINTU LAB", "K-2", "LAMPU")[i], (x, -0.21, 0.032), 0.22, 0.05, 0.028, "kertas", "tinta")
    with m.halus():
        for i in range(10):
            m.kotak("tinta:putih", (-0.42 + i * 0.094, 0.26, 0.031), (0.006, 0.028, 0.001), 0)
    with m.bagian("petak"):
        # lensa petak beban; bahan per keadaan
        m.kotak("led:a", (0, 0, 0), (0.22, 0.28, 0.01), 0.004)


@item(DINDING, 512, "B03")
def perekam(m):
    # perekam 0,50 x 0,36 x 0,20 muka +Z, asal di pusat; penutup berengsel dan layar terpisah
    m.kotak("cat:gelap", (0, 0, 0), (0.5, 0.36, 0.2), 0.022)
    m.kotak("karet", (0, 0, 0.102), (0.46, 0.32, 0.006), 0.002)
    for x in (-0.23, 0.23):
        for y in (-0.16, 0.16):
            m.baut("baja", (x, y, 0.102), 0.012)
    for x in (-0.15, 0.05):
        m.silinder("baja:kuningan", (x, -0.195, 0.02), 0.022, 0.035, "y", 0.004, 8)
    m.pipa("karet", [(-0.15, -0.2, 0.02), (-0.15, -0.28, 0.02), (-0.15, -0.34, -0.06)], 0.014, 0.05)
    with m.bagian("tutup"):
        # asal = pusat tutup
        m.kotak("cat:abu", (0, 0, 0), (0.45, 0.31, 0.028), 0.008)
        for y in (-0.11, 0.11):
            m.silinder("baja", (-0.228, y, 0), 0.012, 0.07, "y", 0.002, 10)
        m.kotak("baja:krom", (0.19, 0, 0.018), (0.035, 0.08, 0.012), 0.004)
        m.pelat_label("PEREKAM TANGKI\nJ07", (-0.02, 0.0, 0.0145), 0.24, 0.1, 0.028, "cat:kuning", "tinta")
    with m.bagian("layar"):
        m.kotak("layar:amber", (0, 0, 0), (0.36, 0.22, 0.01), 0.002)
    with m.bagian("layar_ok"):
        m.kotak("layar:hijau", (0, 0, 0), (0.36, 0.22, 0.01), 0.002)


@item(DINDING, 512, "B03")
def kotak_hitam(m):
    # kotak perekam kaca 0,34 x 0,30 x 0,46, muka +X, asal di pusat
    m.kotak("cat:oranye", (0, 0, 0), (0.33, 0.29, 0.45), 0.04)
    for z in (-0.12, 0.12):
        m.kotak("baja:gelap", (0, 0, z), (0.34, 0.3, 0.035), 0.008)
    m.kotak("cat:hitam", (0.17, 0, 0), (0.008, 0.2, 0.34), 0.003)
    for y in (-0.11, 0.11):
        for z in (-0.19, 0.19):
            m.silinder("baja", (0.172, y, z), 0.012, 0.012, "x", 0.002, 6)
    m.torus("baja:krom", (0.176, 0.06, 0.12), 0.03, 0.006, 16, 6, "x")
    m.pelat_label("KOTAK REKAM\nJANGAN DIBUKA", (0.175, -0.02, -0.08), 0.17, 0.08, 0.019, "kertas", "tinta", (0, 90, 0))
    with m.bagian("lampu"):
        m.silinder("led:a", (0, 0, 0), 0.022, 0.012, "x", 0.004, 14)


@item(AMBIL, 512, "B03")
def transduser(m):
    # transduser pengalih pada tiang; asal di lantai
    m.kotak("cat:gelap", (0, 0.022, 0), (0.4, 0.044, 0.4), 0.01)
    for x in (-0.16, 0.16):
        for z in (-0.16, 0.16):
            m.baut("baja", (x, 0.044, z), 0.02, "y")
    m.silinder("baja", (0, 0.6, 0), 0.05, 1.16, "y", 0.002, 16)
    m.silinder("cat:kuning", (0, 0.3, 0), 0.064, 0.09, "y", 0.008, 16)
    m.silinder("cat:hitam", (0, 1.28, 0), 0.14, 0.2, "y", 0.022, 24)
    for i in range(4):
        m.torus("baja:tua", (0, 1.23 + i * 0.033, 0), 0.142, 0.008, 28, 6)
    m.profil("baja:tembaga", (0, 0, 0), [(0.11, 1.38), (0.085, 1.41), (0.03, 1.43)], 24)
    m.pipa("karet", [(0.1, 1.2, 0.08), (0.16, 0.9, 0.11), (0.07, 0.55, 0.05), (0.12, 0.05, 0.09)], 0.015, 0.12)


@item(DINDING, 512, "B04")
def pembaca_kartu(m):
    # pembaca kartu 0,22 x 0,30 x 0,06, muka +Z, asal di pusat
    pelat_baut(m, "cat:hitam", (0, 0, -0.008), 0.22, 0.3, 0.044, 0.016, 0.008)
    m.kotak("cat:gelap", (0, 0.0, 0.018), (0.18, 0.25, 0.01), 0.004)
    m.kotak("baja:krom", (0, -0.05, 0.028), (0.15, 0.05, 0.022), 0.006)
    m.kotak("karet", (0, -0.05, 0.0405), (0.12, 0.012, 0.004), 0)
    m.torus("baja", (0, 0.095, 0.025), 0.026, 0.005, 16, 6, "z")
    with m.halus():
        for i in range(12):
            m.silinder("baja", (-0.045 + (i % 3) * 0.045, -0.085 - (i // 3) * 0.013, 0.026), 0.0055, 0.006, "z", 0.001, 8)
    m.pelat_label("KARTU", (0, 0.035, 0.024), 0.11, 0.032, 0.021, "kertas", "tinta")
    with m.bagian("lampu"):
        m.silinder("led:a", (0, 0, 0), 0.02, 0.014, "z", 0.004, 14)


@item(DINDING, 1024, "B04")
def pemutar(m):
    # pemutar arsip 0,74 x 0,54 x 0,06, muka +Z, asal di pusat (layar di y +0,06)
    pelat_baut(m, "cat:hitam", (0, 0, -0.006), 0.74, 0.54, 0.048, 0.022, 0.011)
    m.kotak("cat:gelap", (0, 0.06, 0.022), (0.68, 0.38, 0.008), 0.003)
    m.kotak("layar:biru", (0, 0.06, 0.028), (0.62, 0.33, 0.005), 0)
    m.kotak("baja", (-0.04, -0.23, 0.024), (0.46, 0.045, 0.012), 0.004)
    for i, x in enumerate((-0.17, 0.09)):
        m.torus("baja:krom", (x, -0.23, 0.032), 0.022, 0.005, 20, 6, "z")
        m.silinder("plastik:hitam", (x, -0.23, 0.032), 0.008, 0.012, "z", 0.002, 6)
    for i, x in enumerate((0.21, 0.27, 0.32)):
        m.silinder("cat:merah" if i == 0 else "baja:krom", (x, -0.23, 0.028), 0.02, 0.022, "z", 0.005, 14)


@item(BESAR, 1024, "B04")
def pintu_brankas(m):
    # pintu brankas geser 1,5 x 1,9 x 0,12, muka +Z, asal di pusat daun
    m.kotak("cat:hijau", (0, 0, -0.008), (1.5, 1.9, 0.1), 0.016)
    m.kotak("cat:hijau", (0, 0, 0.048), (1.34, 1.72, 0.016), 0.006)
    for x in (-0.71, 0.71):
        for i in range(9):
            m.baut("baja", (x, -0.84 + i * 0.21, 0.042), 0.022)
    for y in (-0.91, 0.91):
        for i in range(6):
            m.baut("baja", (-0.54 + i * 0.216, y, 0.042), 0.022)
    m.torus("baja:krom", (0, 0.0, 0.095), 0.22, 0.022, 40, 10, "z")
    m.silinder("baja:krom", (0, 0, 0.08), 0.06, 0.06, "z", 0.014, 20)
    for i in range(3):
        a = i * math.tau / 3 + math.pi / 2
        m.pipa("baja:krom", [(0, 0, 0.095), (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.095)], 0.017)
    m.silinder("plastik:hitam", (0, 0.48, 0.07), 0.09, 0.03, "z", 0.006, 36)
    m.silinder("baja:krom", (0, 0.48, 0.092), 0.035, 0.022, "z", 0.006, 20)
    with m.halus():
        for i in range(40):
            a = i * math.tau / 40
            m.kotak("tinta:putih", (math.cos(a) * 0.072, 0.48 + math.sin(a) * 0.072, 0.0858), (0.013, 0.0022, 0.001), 0, (0, 0, math.degrees(a)))
    m.pelat_label("BRANKAS ARSIP  No. 0001", (0, -0.55, 0.0565), 0.72, 0.1, 0.048, "cat:hitam", "tinta:putih")
    with m.bagian("lampu"):
        m.silinder("led:r", (0, 0, 0), 0.028, 0.016, "z", 0.005, 14)


@item(DINDING, 512, "B04")
def kait_koper(m):
    # kait pengunci koper: poros di asal, lidah ke +Z 0,2
    m.kotak("baja:krom", (0, 0, 0.0), (0.05, 0.05, 0.19), 0.01)
    m.kotak("baja:krom", (0, -0.03, 0.085), (0.05, 0.035, 0.03), 0.008)
    m.silinder("baja:gelap", (0, 0, -0.085), 0.03, 0.07, "x", 0.006, 14)
    m.kotak("karet", (0, -0.05, 0.085), (0.044, 0.008, 0.026), 0.002)
    with m.bagian("tiang"):
        # tiang penyangga dari rak ke poros kait: asal = asal kait
        m.silinder("cat:gelap", (0, -0.12, -0.085), 0.016, 0.2, "y", 0.002, 12)
        m.silinder("cat:gelap", (0, -0.212, -0.085), 0.034, 0.016, "y", 0.003, 16)
    with m.bagian("lampu"):
        m.kotak("led:r", (0, 0, 0), (0.038, 0.016, 0.038), 0.004)




@item(DINDING, 1024, "A02/A03/B03/B05/C (perabot P3K)")
def kotak_p3k(m):
    # lemari P3K dinding 0,40 x 0,30 x 0,12: punggung di z=0, muka +Z
    m.kotak("cat:putih", (0, 0, 0.052), (0.4, 0.3, 0.104), 0.022)
    m.kotak("karet", (0, 0, 0.1045), (0.372, 0.272, 0.004), 0.002)
    m.kotak("cat:putih", (0, 0, 0.111), (0.356, 0.256, 0.012), 0.008)
    for a, b in ((0.15, 0.048), (0.048, 0.15)):
        m.kotak("cat:hijau", (-0.03, 0.012, 0.1185), (a, b, 0.004), 0.001)
    for y in (-0.08, 0.08):
        m.silinder("baja", (-0.182, y, 0.108), 0.01, 0.05, "y", 0.002, 10)
    m.kotak("baja:krom", (0.15, 0.0, 0.121), (0.028, 0.07, 0.012), 0.004)
    m.pelat_label("P3K  •  PERTOLONGAN PERTAMA", (-0.02, -0.095, 0.1175), 0.26, 0.034, 0.016, "cat:hijau", "tinta:putih")
    for x in (-0.17, 0.17):
        for y in (-0.122, 0.122):
            m.sekrup((x, y, 0.104), 0.007)


@item(BESAR, 1024, "B04")
def rangka_brankas(m):
    # hiasan muka rangka brankas; koordinat lokal: asal (-17.5, lantai B04, -1.7), muka +Z
    for y in (0.06, 2.14):
        m.kotak("baja", (0, y, 0.0), (3.8, 0.11, 0.075), 0.012)
        for i in range(19):
            m.baut("baja:tua", (-1.8 + i * 0.2, y, 0.032), 0.018)
    for x in (-1.85, 0.35, 1.85):
        m.kotak("cat:hijau", (x, 1.1, 0.0), (0.114, 1.97, 0.07), 0.014)
        for i in range(9):
            m.baut("baja", (x, 0.26 + i * 0.21, 0.035), 0.02)
    for y in (0.08, 2.08):
        m.kotak("baja:krom", (1.6, y, 0.1), (3.6, 0.045, 0.085), 0.01)
        for x in (0.35, 1.85):
            m.kotak("baja:gelap", (x, y, 0.047), (0.07, 0.07, 0.03), 0.006)
    for y, h in ((2.14, 0.132), (0.02, 0.04)):
        m.kotak("cat:gelap", (2.645, y, 0.1), (1.71, h, 0.29), min(0.012, h * 0.4))
    m.kotak("cat:gelap", (2.645, 1.08, -0.02), (1.71, 2.0, 0.035), 0.008)
    for x in (2.2, 3.1):
        m.kotak("cat:hijau", (x, 1.08, 0.0), (0.06, 1.9, 0.012), 0.003)
    # muka panel tetap (barat): paku keling tepi
    for y in (0.22, 1.98):
        for i in range(10):
            m.baut("baja", (-1.75 + i * 0.215, y, -0.012), 0.016)
    for x in (-1.75, 0.2):
        for i in range(1, 8):
            m.baut("baja", (x, 0.22 + i * 0.22, -0.012), 0.016)


@item(AMBIL, 512, "B05")
def seat_aktuator(m):
    # alas aktuator kosong: asal di permukaan tampo (y=0)
    m.silinder("cat:gelap", (0, 0.008, 0), 0.26, 0.016, "y", 0.004, 6)
    for i in range(3):
        with m.grup((0, 0, 0), (0, i * 60, 0)):
            for s in (-1, 1):
                m.kotak("cat:kuning", (s * 0.262, 0.026 + i * 0.001, 0), (0.1, 0.02, 0.095), 0.006)
                m.kotak("karet", (s * 0.262, 0.037 + i * 0.001, 0), (0.06, 0.004, 0.05), 0.001)
                m.silinder("baja", (s * 0.296, 0.038 + i * 0.001, 0.03), 0.011, 0.01, "y", 0.002, 6)
    m.torus("baja:krom", (0, 0.02, 0), 0.09, 0.008, 24, 6, "y")
    m.silinder("karet", (0, 0.019, 0), 0.05, 0.008, "y", 0.002, 16)
