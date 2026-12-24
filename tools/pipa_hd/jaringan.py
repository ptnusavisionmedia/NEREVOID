"""Data seluruh jaringan pipa Stasiun Nadir (V1 dan V2), koordinat dunia Godot (Y ke atas, meter).

Satu ruas = satu jalur di dalam satu ruangan. Titik ujung berada TEPAT di muka dinding/lantai/plafon/alat;
pipa tidak pernah melewati dinding: ujungnya ditutup kerah, dan ruangan sebelah punya kerah pasangannya.

ujung: "dinding" | "lantai" | "plafon"  kerah berbaut pada permukaan (arah = arah pipa)
       ("mesin", rf)                    flensa radius rf menempel pada alat
       ("tee", R)                       menyambung ke badan pipa lain beradius R (titik = sumbu pipa itu)
       "patah"                          ujung sobek     "tutup"  tutup bulat    "bebas"  ujung polos (masuk ke dalam benda lain)
"""

K = "kuning"; G = "galvanis"; A = "abu"; B = "besi"

# id: x0, z0, lebar, dalam, lantai, tinggi
UMUM = {
    "A00": (-40.6, 8, 6, 8, 0, 3.4), "A01": (-34, 6, 10, 12, 0, 3.4), "A02": (-23.4, 8, 6, 8, 0, 3.4),
    "A03a": (-16.8, 13.5, 7.8, 3, 0, 3.2), "A03": (-8.4, 12, 8, 10, 0, 4.2), "A03r": (-29, 18.6, 20, 3, 0, 3.2),
    "A04": (-8.2, 1.4, 12, 10, 0, 4.0), "A05a": (4.4, 4, 20, 3, 0, 3.2), "A05b": (22.4, 7.6, 3, 9, 0, 3.2),
    "B01": (9.4, 8, 16, 12, -6, 4.4), "B02": (0.8, 11, 8, 6, -6, 3.4), "B03": (-21.8, 6, 22, 16, -6, 5.0),
    "B04": (-21.8, -2.6, 8, 8, -6, 3.4), "B05": (-32.4, -2.6, 10, 8, -6, 3.8), "B06": (-32.4, 15, 10, 8, -6, 4.4),
    "C01": (-25.6, 2, 22, 18, -14, 7.2), "C02": (-3, 9.5, 16, 3, -14, 3.2),
    "AB": (26, 10, 3.6, 8.4, -6, 9.4), "BC": (-29.8, 6, 3.6, 8.4, -10, 7.4),
}
RUANG = {
    "v1": dict(UMUM, C03=(13.6, 2, 15.4, 20, -14, 7.0), C04=(29.6, 6, 10, 12, -14, 7.0), C05=(18, -5.2, 6, 6.6, -14, 4.6)),
    "v2": dict(UMUM, C03=(13.6, 2, 26, 20, -14, 7.0), C04=(13.6, 22.6, 12, 10, -14, 7.0), C05=(32, -5.2, 6, 6.6, -14, 4.6)),
}
TINGGI_DINDING = [3.0, 3.2, 3.4, 3.8, 4.0, 4.2, 4.4, 4.6, 5.0, 7.0, 7.2, 7.4, 9.4]   # tinggi ruangan untuk modul dinding

RUAS = []
DUCT = []


def ruas(v, ruang, nama, bahan, r, titik, awal, akhir, **kw):
    RUAS.append(dict(v=v, ruang=ruang, nama=nama, bahan=bahan, r=r, titik=[tuple(map(float, t)) for t in titik], awal=awal, akhir=akhir, **kw))


def duct(v, ruang, a, b, w, h, akhir="dinding"):
    DUCT.append(dict(v=v, ruang=ruang, a=a, b=b, w=w, h=h, akhir=akhir))


KOTAK = 0.085       # tebal kotak tembus di lorong (menutup lis atas dinding ujung)
# penyimpangan letak pipa servis: arah sejajar, jarak ke dinding, tinggi sumbu dari plafon
KHUSUS = {
    ("v1", "A01"): dict(arah="x", dy=0.48),                     # dinding barat ditempati pintu bundar dok
    ("v1", "B06"): dict(arah="z", s=(0.2, 0.38)), ("v2", "B06"): dict(arah="z", s=(0.2, 0.38)),      # di luar jeruji sel
    ("v1", "C05"): dict(s=(0.2, 0.38)), ("v2", "C05"): dict(s=(0.2, 0.38)),                          # di samping kusen gerbang
}


def plafon(v, ruang):
    """dua pipa servis sejajar sisi terpanjang, dinding ke dinding, pada gantungan trapesium"""
    x0, z0, w, d, y, h = RUANG[v][ruang]
    if ruang == "B02":                     # satu di dinding utara (di belakang kabel daya, di atas papan beban), satu di dinding selatan (di bawah rak kabel)
        for nm, dy, z, r, bh in (("ServisA", 0.25, z0 + 0.19, 0.08, G), ("ServisB", 0.55, z0 + d - 0.19, 0.055, B)):
            ruas(v, ruang, nm, bh, r, [(x0, y + h - dy, z), (x0 + w, y + h - dy, z)], "dinding", "dinding", gantung="tembok", kerah=0.034)
        return
    k = KHUSUS.get((v, ruang), {})
    lorong = h < 3.3                       # lorong: di atas rumah pintu geser, rapat ke dinding, ujung masuk kotak tembus
    s1, s2 = k.get("s", (0.19, 0.36) if lorong else (0.35, 0.57))
    yy = y + h - k.get("dy", 0.13 if lorong else 0.32)
    e = KOTAK if lorong else 0.0
    uj = "kotak" if lorong else "dinding"
    memanjang_x = k.get("arah", "x" if w >= d else "z") == "x"
    ra, rb = (0.065, 0.045) if lorong else (0.08, 0.055)
    for nm, s, r, bh in (("ServisA", s1, ra, G), ("ServisB", s2, rb, B)):
        p = [(x0 + e, yy, z0 + s), (x0 + w - e, yy, z0 + s)] if memanjang_x else [(x0 + s, yy, z0 + e), (x0 + s, yy, z0 + d - e)]
        ruas(v, ruang, nm, bh, r, p, uj, uj, trapes=(s1, s2, ra, rb) if nm == "ServisA" else None, gantung=None, kerah=0.022 if lorong else 0.034,
             lewat_x=[(-27.85, -27.75)] if (v, ruang) == ("v2", "A03r") else [])      # ambang kisi bilik pemukul


for v in ("v1", "v2"):
    for rg in RUANG[v]:
        if rg not in ("AB", "BC") and not (rg == "C02" and v == "v2"):
            plafon(v, rg)

    # ---------------------------------------------------------------- P-03 hulu: B03 -> B04 -> B05 -> BC -> C01
    YB = -6.0
    tx, tz = (-8.4, 7.6) if v == "v1" else (-7.2, 7.4)
    ruas(v, "B03", "P03Patah", K, 0.12, [(tx, YB + 3.84, tz), (tx, YB + 4.42, tz), (tx - 0.95, YB + 4.42, tz), (tx - 1.5, YB + 4.27, tz - 0.06)],
         ("mesin", 0.215), "patah", tekuk=0.24, label=False, gantung="plafon")
    xb = -11.4 if v == "v1" else -12.3
    ruas(v, "B03", "P03", K, 0.12, [(xb, YB + 2.86, 6.5), (xb - 0.75, YB + 3.0, 6.45), (-15.5, YB + 3.0, 6.45), (-15.5, YB + 3.0, 6.0)],
         "patah", "dinding", tekuk=0.27, tetes=True)
    ruas(v, "B04", "P03", K, 0.12, [(-15.5, -3, 5.4), (-15.5, -3, -1), (-21.8, -3, -1)], "dinding", "dinding")
    ruas(v, "B05", "P03", K, 0.12, [(-22.4, -3, -1), (-29.5, -3, -1), (-29.5, -3, 5.4)], "dinding", "dinding")
    ruas(v, "BC", "P03", K, 0.12, [(-29.5, -3, 6), (-29.5, -3, 14), (-26.7, -3, 14), (-26.7, -7.6, 14), (-26.2, -7.6, 14)], "dinding", "dinding", tekuk=0.33)

    # ---------------------------------------------------------------- pipa tangki B03 sampai plafon
    import math
    tangki = {"v1": [(-12.3, 18.6, 2.0), (-17.8, 19.6, 1.3), (-20.7, 11.0, 0.8), (-8.4, 7.6, 0.8)],
              "v2": [(-17.0, 19.9, 1.3), (-20.7, 11.0, 0.8), (-7.2, 7.4, 0.8)]}[v]
    for i, (x, z, rad) in enumerate(tangki):
        for k in range(3):
            a = k * math.tau / 3 + 0.5
            px, pz = x + math.cos(a) * rad * 0.5, z + math.sin(a) * rad * 0.5
            ruas(v, "B03", "Tangki%d%d" % (i, k), A, 0.07, [(px, YB + 4.5, pz), (px, YB + 5.0, pz)], "bebas", "plafon", gantung=None, soket=0.09, kerah=0.045)
    # pipa induk tegak
    px, pz = (-9.0, 11.4) if v == "v1" else (-9.0, 19.9)
    ruas(v, "B03", "Induk", A, 0.5, [(px, YB, pz), (px, YB + 5.0, pz)], "lantai", "plafon", flensa=[0.62, 2.4, 4.2], gantung=None, lubang=1.35)

    # ---------------------------------------------------------------- poros AB
    za, zb, xb2 = (10.3, 10.25, 29.3) if v == "v1" else (10.2, 10.2, 26.7)
    ruas(v, "AB", "Poros", G, 0.08, [(26.3, -6, za), (26.3, 3.4, za)], "lantai", "plafon", tembok="N", lewat=[(0.0, 0.3)])
    ruas(v, "AB", "KonduitPoros", B, 0.04, [(xb2, -6, zb), (xb2, 3.4, zb)], "lantai", "plafon", tembok="N", lewat=[(0.0, 0.3)])

    # ---------------------------------------------------------------- saluran udara persegi
    duct(v, "B01", (9.4, -2.0, 9.0), (25.4, -2.0, 9.0), 0.7, 0.5)
    duct(v, "B03", (-21.8, -1.45, 14.0), (-6.4, -1.45, 14.0), 0.9, 0.5, "kisi")
    duct(v, "C01", (-25.6, -7.55, 19.38), (-3.6, -7.55, 19.38), 0.9, 0.7)
duct("v1", "C03", (13.6, -8.05, 3.2), (29.0, -8.05, 3.2), 1.0, 0.7)
duct("v2", "C03", (13.6, -7.5, 3.3), (39.6, -7.5, 3.3), 1.0, 0.7)

Y = -14.0
# ==================================================================== V2 dek C
XT = -21.46     # sumbu cabang turun ke katup poros
Z3 = 9.71       # sumbu P-03 di C02 (di samping kusen pintu)
Y3 = Y + 2.86
ruas("v2", "C01", "P03", K, 0.12, [(-25.6, -7.6, 14), (-14.6, -7.6, 14), (-14.6, -7.6, 12.2)], "dinding", ("mesin", 0.215))
ruas("v2", "C01", "P03Poros", K, 0.12, [(XT, -7.6, 14), (XT, -7.6, 14.8), (XT, Y + 0.75, 14.8), (-21.098, Y + 0.75, 14.8)], ("tee", 0.12), ("mesin", 0.3), tekuk=0.27, kaki=True)
ruas("v2", "C01", "P03Timur", K, 0.12, [(-13.4, -7.6, 11), (-12, -7.6, 11), (-12, -7.6, Z3), (-5.6, -7.6, Z3), (-5.6, Y3, Z3), (-3.6, Y3, Z3)], ("mesin", 0.215), "dinding", kerah=0.05)
ruas("v2", "C02", "P03", K, 0.12, [(-3, Y3, Z3), (13, Y3, Z3)], "dinding", "dinding", kerah=0.05, gantung="tembok")
ruas("v2", "C02", "ServisB", B, 0.055, [(-3, Y + 2.95, 12.25), (13, Y + 2.95, 12.25)], "dinding", "dinding", kerah=0.034, gantung="tembok")
ruas("v2", "C03", "P03", K, 0.12, [(13.6, Y3, Z3), (15.4, Y3, Z3), (15.4, Y3, 5.0), (15.4, Y + 1.06, 5.0)], "dinding", ("mesin", 0.215), kerah=0.05, gantung="tembok")
# pompa: dua hisap dan satu tekan, siku sejati menuju kerah lantai
for s, nm in ((-1, "HisapBarat"), (1, "HisapTimur")):
    ruas("v2", "C01", nm, A, 0.65, [(-14.6 + s * 1.98, Y + 1.6, 11), (-14.6 + s * 3.4, Y + 1.6, 11), (-14.6 + s * 3.4, Y, 11)], ("mesin", 0.82), "lantai", tusuk=0.45, tekuk=0.98, gantung=None)
ruas("v2", "C01", "Tekan", A, 0.5, [(-14.6, Y + 1.6, 12.98), (-14.6, Y + 1.6, 15.2), (-14.6, Y, 15.2)], ("mesin", 0.65), "lantai", tusuk=0.45, tekuk=0.8, gantung=None)
# keluaran katup poros masuk lantai
ruas("v2", "C01", "KeBak", K, 0.17, [(-19.702, Y + 0.75, 14.8), (-19.25, Y + 0.75, 14.8), (-19.25, Y, 14.8)], ("mesin", 0.3), "lantai", tekuk=0.34, gantung=None, label=False)
ruas("v2", "C01", "KeLorong", A, 0.17, [(-20.4, Y + 0.75, 15.1), (-20.4, Y + 0.75, 15.98), (-20.4, Y, 15.98)], ("mesin", 0.26), "lantai", tekuk=0.34, gantung=None)
# pipa kaca ukur: dari pelat ukur, menyusuri dinding timur, menyambung ke pipa turun P-03
ruas("v2", "C01", "Ukur", G, 0.03, [(-3.66, Y + 2.34, 13.6), (-3.82, Y + 2.34, 13.6), (-3.82, Y + 2.34, 12.82), (-3.82, -9.3, 12.82), (-3.82, -9.3, Z3), (-5.6, -9.3, Z3)],
     ("mesin", 0.06), ("tee", 0.12), tekuk=0.09, gantung="tembok")
for i, x in enumerate((-17.5, -12.7)):
    ruas("v2", "C01", "Uap%d" % i, G, 0.055, [(x, Y + 1.22, 6.22), (x, Y, 6.22)], "bebas", "lantai", gantung=None, kerah=0.035)

# ==================================================================== V1 dek C (pompa Blender: hisap x +-5,02, tekan z +4,5, sumbu 1,2 / 1,15)
ruas("v1", "C01", "P03", K, 0.12, [(-25.6, -7.6, 14), (-16.05, -7.6, 14), (-16.05, -7.6, 11), (-16.05, Y + 2.44, 11), (-15.55, Y + 2.44, 11)], "dinding", ("mesin", 0.215), tusuk_akhir=0.26)
ruas("v1", "C01", "Masuk", A, 0.515, [(-25.6, Y + 1.2, 11), (-19.2, Y + 1.2, 11)], "dinding", "bebas", gantung=None, kaki=True, las_ujung=True)
ruas("v1", "C01", "Riser", A, 0.535, [(-14.6, Y + 0.13, 15.5), (-14.6, Y + 1.9, 15.5)], "bebas", "bebas", gantung=None, kecil=(0.3, 0.5), las_tee=((-14.6, Y + 1.15, 15.5), (0, 0, -1), 0.52))
ruas("v1", "C01", "Buang", A, 0.3, [(-14.6, Y + 1.9, 15.5), (-14.6, Y + 2.62, 15.5), (-7.0, Y + 2.62, 15.5), (-7.0, Y + 2.62, 9.765), (-5.0, Y + 2.62, 9.765)], ("mesin", 0.42), "bebas", tekuk=0.6, kecil_akhir=(0.18, 0.35))
ruas("v1", "C01", "BuangKecil", A, 0.18, [(-5.0, Y + 2.62, 9.765), (-3.6, Y + 2.62, 9.765)], "bebas", "dinding", kerah=0.05)
ruas("v1", "C01", "CabangKatup", A, 0.075, [(-8.2, Y + 2.62, 15.5), (-8.2, Y + 1.3, 15.5), (-8.2, Y + 1.3, 15.2), (-8.2, Y + 0.34, 15.2), (-7.292, Y + 0.34, 15.2)], ("tee", 0.3), ("mesin", 0.14), tekuk=0.14, gantung=None)
ruas("v1", "C02", "Buang", A, 0.18, [(-3, Y + 2.62, 9.765), (13, Y + 2.62, 9.765)], "dinding", "dinding", kerah=0.05, gantung="tembok")
ruas("v1", "C03", "Buang", A, 0.18, [(13.6, Y + 2.62, 9.765), (14.25, Y + 2.62, 9.765), (14.25, Y + 2.62, 6.2), (14.25, Y + 1.06, 6.2)], "dinding", ("mesin", 0.29), kerah=0.05, tekuk=0.42, gantung="tembok")

for r in RUAS:      # titik kembar (dipakai untuk catatan) dibuang
    t = [r["titik"][0]]
    for p in r["titik"][1:]:
        if max(abs(p[k] - t[-1][k]) for k in range(3)) > 1e-6:
            t.append(p)
    r["titik"] = t
