"""Bahan makhluk (Cycles, dipanggang). Atribut titik 'm' (0..1) berasal dari Medan.tanda."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "perabot_hd"))
import hp
from hp import N, srgb


def _m(n):
    return n.node("ShaderNodeAttribute", attribute_name="m").outputs["Fac"]


def _lekuk(n):
    """(rusuk, cekungan) dari kelengkungan mesh rapat"""
    p = n.node("ShaderNodeNewGeometry").outputs["Pointiness"]
    return n.ramp(p, 0.505, 0.60), n.ramp(n.math("SUBTRACT", 1.0, p), 0.505, 0.60)


def _retak(n, skala, tebal, liuk=0.35, vec=None):
    c = n.koordinat()
    geser = n.node("ShaderNodeTexNoise")
    n.link(c, geser.inputs["Vector"])
    geser.inputs["Scale"].default_value = skala * 0.7
    geser.inputs["Detail"].default_value = 4
    ad = n.node("ShaderNodeVectorMath", operation="MULTIPLY_ADD")
    n.link(geser.outputs["Color"], ad.inputs[0])
    ad.inputs[1].default_value = (liuk,) * 3
    n.link(c, ad.inputs[2])
    vr = n.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
    n.link(ad.outputs[0], vr.inputs["Vector"])
    vr.inputs["Scale"].default_value = skala
    return n.math("SUBTRACT", 1.0, n.ramp(vr.outputs[0], 0.0, tebal))


def _sel(n, skala):
    vr = n.node("ShaderNodeTexVoronoi", feature="F1")
    n.link(n.koordinat(), vr.inputs["Vector"])
    vr.inputs["Scale"].default_value = skala
    return vr.outputs["Distance"]


def _nyala(n, warna, kuat):
    n.isi(n.bsdf.inputs["Emission Color"], warna)
    n.isi(n.bsdf.inputs["Emission Strength"], kuat)


def kulit(nm, dasar, lebam, urat, halus=0.42, s=1.0):
    n = N(nm)
    rus, cek = _lekuk(n)
    d = srgb(dasar)
    w = n.campur(n.ramp(n.noise(9 * s, 6), 0.35, 0.68), d, tuple(c * 0.62 for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(4.5 * s, 7, 0.7), 0.52, 0.7), 0.75), w, srgb(lebam))
    ur = n.math("MULTIPLY", _retak(n, 13 * s, 0.07), n.ramp(n.noise(5 * s), 0.42, 0.62))
    w = n.campur(n.math("MULTIPLY", ur, 0.6), w, srgb(urat))
    kt = n.math("MULTIPLY", n.ramp(n.noise(15 * s, 9, 0.75), 0.5, 0.68), 0.6)       # lumpur dan ganggang kering
    w = n.campur(kt, w, srgb(0x2A2A20))
    w = n.campur(n.math("MULTIPLY", _m(n), 0.92), w, srgb(0x15100F))
    w = n.campur(n.math("MULTIPLY", cek, 0.75), w, srgb(0x1C1D22))
    w = n.campur(n.math("MULTIPLY", n.celah(0.06 / s), 0.7), w, srgb(0x0F0E10))
    w = n.campur(n.math("MULTIPLY", rus, 0.3), w, tuple(min(1, c * 1.5 + 0.03) for c in d[:3]) + (1,))
    r = n.math("ADD", n.math("MULTIPLY", n.noise(26 * s, 5), 0.35), halus - 0.15)
    nor = n.bump(n.noise(320 * s, 3), 0.22, 0.0014 / s)
    nor = n.bump(n.noise(70 * s, 6, 0.7), 0.35, 0.004 / s, nor)
    nor = n.bump(ur, 0.3, 0.002 / s, nor)
    return n.pakai(w, r, 0.0, nor)


def kain(nm, hx, anyam=150, basah=0.62):
    n = N(nm)
    rus, cek = _lekuk(n)
    d = srgb(hx)
    b = n.ramp(n.noise(3.1, 7, 0.65), 0.38, 0.62)
    w = n.campur(b, d, tuple(c * 0.38 for c in d[:3]) + (1,))
    # garis garam di batas basah dan kering
    gr = n.math("MULTIPLY", n.math("PINGPONG", n.math("MULTIPLY", b, 2.0, False), 1.0), n.ramp(n.noise(17, 6), 0.45, 0.7))
    w = n.campur(n.math("MULTIPLY", gr, 0.28), w, srgb(0xA9AFA6))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(7, 9, 0.72), 0.48, 0.68), 0.85), w, srgb(0x1B1712))
    lel = n.ramp(n.noise(11, 5, 0.6, n.koordinat((1, 1, 0.12))), 0.56, 0.74)
    w = n.campur(n.math("MULTIPLY", lel, 0.5), w, srgb(0x141816))
    w = n.campur(n.math("MULTIPLY", _m(n), 0.9), w, srgb(0x0D0C0C))
    w = n.campur(n.math("MULTIPLY", rus, 0.45), w, tuple(min(1, c * 1.7 + 0.03) for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", cek, 0.7), w, srgb(0x0C0D0D))
    w = n.campur(n.math("MULTIPLY", n.celah(0.05), 0.75), w, srgb(0x080808))
    r = n.math("SUBTRACT", n.math("ADD", n.math("MULTIPLY", n.noise(14), 0.25), 0.68), n.math("MULTIPLY", b, basah * 0.6))
    nor = n.bump(n.noise(48, 5), 0.3, 0.004)
    for smb in "XZ":
        g = n.node("ShaderNodeTexWave", bands_direction=smb)
        n.link(n.koordinat(), g.inputs["Vector"])
        g.inputs["Scale"].default_value = anyam
        nor = n.bump(g.outputs["Fac"], 0.22, 0.0012, nor)
    return n.pakai(w, r, 0.0, nor)


def karang(nm, dasar, ujung, pendar=0x2FE0C8, kuat=0.55, s=1.0):
    n = N(nm)
    rus, cek = _lekuk(n)
    m = _m(n)
    d = srgb(dasar)
    w = n.campur(n.ramp(n.noise(16 * s, 7), 0.35, 0.65), d, tuple(c * 0.5 for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", m, 0.85), w, srgb(ujung))
    w = n.campur(n.math("MULTIPLY", rus, 0.35), w, srgb(0xD9CDBB))
    w = n.campur(n.math("MULTIPLY", cek, 0.8), w, srgb(0x1D1216))
    w = n.campur(n.math("MULTIPLY", n.celah(0.03 / s), 0.75), w, srgb(0x120B0E))
    pol = n.math("SUBTRACT", 1.0, n.ramp(_sel(n, 95 * s), 0.12, 0.42))
    nor = n.bump(pol, 0.6, 0.003 / s)
    nor = n.bump(n.noise(60 * s, 6, 0.7), 0.5, 0.004 / s, nor)
    if kuat:
        _nyala(n, srgb(pendar), n.math("MULTIPLY", n.math("MULTIPLY", n.ramp(m, 0.55, 1.0), n.math("ADD", n.math("MULTIPLY", pol, 0.7), 0.25)), kuat))
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(30 * s), 0.35), 0.32), 0.0, nor)


def tulang(nm, dasar=0x9A8E74, s=1.0):
    n = N(nm)
    rus, cek = _lekuk(n)
    d = srgb(dasar)
    w = n.campur(n.ramp(n.noise(6 * s, 8, 0.7), 0.35, 0.68), d, srgb(0x6E5F48))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(11 * s, 9, 0.75), 0.46, 0.66), 0.75), w, srgb(0x332C24))
    rt = n.math("MULTIPLY", _retak(n, 10 * s, 0.022, 0.5), n.ramp(n.noise(4 * s), 0.4, 0.55))
    w = n.campur(n.math("MULTIPLY", rt, 0.85), w, srgb(0x17110D))
    w = n.campur(n.math("MULTIPLY", rus, 0.5), w, srgb(0xE2D8BE))
    w = n.campur(n.math("MULTIPLY", cek, 0.8), w, srgb(0x21180F))
    w = n.campur(n.math("MULTIPLY", n.celah(0.05 / s), 0.75), w, srgb(0x140E0A))
    w = n.campur(n.math("MULTIPLY", _m(n), 0.9), w, srgb(0x1A1C20))
    nor = n.bump(n.noise(42 * s, 8, 0.7), 0.45, 0.004 / s)
    nor = n.bump(n.math("SUBTRACT", 1.0, rt), 0.7, 0.003 / s, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(20 * s), 0.35), 0.25), 0.0, nor)


def licin(nm, dasar, terang, s=1.0, pendar=None):
    """kulit gelap basah pemburu/induk"""
    n = N(nm)
    rus, cek = _lekuk(n)
    m = _m(n)
    w = n.campur(n.ramp(n.noise(5 * s, 7, 0.68), 0.36, 0.66), srgb(dasar), srgb(terang))
    ur = n.math("MULTIPLY", _retak(n, 11 * s, 0.08), n.ramp(n.noise(4 * s), 0.38, 0.6))
    w = n.campur(n.math("MULTIPLY", ur, 0.55), w, srgb(0x4A2A33))
    w = n.campur(n.math("MULTIPLY", rus, 0.55), w, srgb(0x8A9490))
    w = n.campur(n.math("MULTIPLY", cek, 0.85), w, srgb(0x07090B))
    w = n.campur(n.math("MULTIPLY", n.celah(0.08 / s), 0.6), w, srgb(0x050607))
    r = n.math("ADD", n.math("MULTIPLY", n.noise(22 * s, 6), 0.4), 0.14)
    if pendar:
        _nyala(n, srgb(pendar), n.math("MULTIPLY", m, 0.5))
        w = n.campur(n.math("MULTIPLY", m, 0.6), w, srgb(pendar))
    else:
        w = n.campur(n.math("MULTIPLY", m, 0.9), w, srgb(0x0A0708))
    nor = n.bump(n.noise(230 * s, 3), 0.25, 0.0016 / s)
    nor = n.bump(n.math("SUBTRACT", 1.0, n.ramp(_sel(n, 60 * s), 0.0, 0.7)), 0.35, 0.003 / s, nor)
    nor = n.bump(ur, 0.45, 0.003 / s, nor)
    return n.pakai(w, r, 0.0, nor)


def mata(nm, hx=0xBFC9BE, pendar=0x9FE8DC, kuat=0.16):
    n = N(nm)
    w = n.campur(n.ramp(n.noise(120, 4), 0.4, 0.7), srgb(hx), srgb(0x6E7F7C))
    w = n.campur(n.math("MULTIPLY", _m(n), 0.8), w, srgb(0x46565A))
    _nyala(n, srgb(pendar), kuat)
    return n.pakai(w, 0.08)


def rambut(nm, hx=0x14110F):
    n = N(nm)
    rus, cek = _lekuk(n)
    w = n.campur(n.math("MULTIPLY", rus, 0.8), srgb(hx), srgb(0x4C443B))
    w = n.campur(n.math("MULTIPLY", cek, 0.8), w, srgb(0x040404))
    nor = n.bump(n.noise(60, 5, 0.6, n.koordinat((5, 5, 0.5))), 0.7, 0.003)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(40, 4), 0.35), 0.32), 0.0, nor)


def tembaga(nm):
    """kuningan/tembaga laut tua: patina hijau di cekungan"""
    n = N(nm)
    rus, cek = _lekuk(n)
    w = n.campur(n.ramp(n.noise(7, 6), 0.35, 0.7), srgb(0x7A5228), srgb(0x4A3018))
    pat = n.math("MAXIMUM", n.math("MULTIPLY", n.celah(0.05), 1.0), n.ramp(n.noise(5, 9, 0.72), 0.50, 0.62))
    w = n.campur(n.math("MULTIPLY", pat, 0.85), w, n.campur(n.ramp(n.noise(40), 0.4, 0.7), srgb(0x2F5A50), srgb(0x6E9A88)))
    w = n.campur(n.math("MULTIPLY", rus, 0.75), w, srgb(0xC89A5A))
    lel = n.ramp(n.noise(13, 5, 0.6, n.koordinat((1, 1, 0.1))), 0.58, 0.72)
    w = n.campur(n.math("MULTIPLY", lel, 0.5), w, srgb(0x16201D))
    r = n.math("ADD", n.math("MULTIPLY", pat, 0.35), n.math("ADD", n.math("MULTIPLY", n.noise(30), 0.2), 0.24))
    return n.pakai(w, r, n.math("SUBTRACT", 0.9, n.math("MULTIPLY", pat, 0.75)), n.bump(n.noise(80, 6, 0.7), 0.35, 0.003))


def kaca_helm(nm):
    """jendela helm: cahaya redup dari dalam, retak, siluet wajah (m)"""
    n = N(nm)
    rt = _retak(n, 13, 0.055, 0.12)
    ko = n.ramp(n.noise(18, 7, 0.7), 0.38, 0.72)
    w = n.campur(ko, srgb(0x4A5A48), srgb(0x20261E))
    w = n.campur(rt, w, srgb(0x080808))
    t = n.math("MULTIPLY", n.math("SUBTRACT", 1.0, n.math("MULTIPLY", rt, 0.95)), n.math("SUBTRACT", 1.0, n.math("MULTIPLY", ko, 0.55)))
    t = n.math("MULTIPLY", t, n.math("SUBTRACT", 1.0, n.math("MULTIPLY", _m(n), 0.93)))
    _nyala(n, n.campur(n.ramp(n.noise(9), 0.35, 0.7), srgb(0xF0B45C), srgb(0xC87428)), n.math("MULTIPLY", t, 0.75))
    return n.pakai(w, 0.12, 0.0, n.bump(rt, 0.5, 0.002))


def inti(nm, s=1.0):
    n = N(nm)
    rus, cek = _lekuk(n)
    ur = _retak(n, 5.5 * s, 0.13, 0.4)
    al = n.ramp(n.noise(4 * s, 6), 0.3, 0.7)
    w = n.campur(al, srgb(0x8E2A12), srgb(0xD8641C))
    w = n.campur(n.math("MULTIPLY", ur, 0.8), w, srgb(0x2A0A08))
    t = n.math("ADD", n.math("MULTIPLY", al, 0.55), 0.35)
    t = n.math("MULTIPLY", t, n.math("SUBTRACT", 1.0, n.math("MULTIPLY", ur, 0.8)))
    t = n.math("MULTIPLY", t, n.math("SUBTRACT", 1.0, n.math("MULTIPLY", cek, 0.6)))
    _nyala(n, n.campur(al, srgb(0xE83C10), srgb(0xFFB040)), t)
    return n.pakai(w, 0.2, 0.0, n.bump(n.math("SUBTRACT", 1.0, ur), 0.6, 0.02))


def lampu(nm, hx, kuat):
    n = N(nm)
    _nyala(n, srgb(hx), kuat)
    return n.pakai(tuple(c * 0.5 for c in srgb(hx)[:3]) + (1,), 0.2)


def selaput(nm, dasar, terang, pendar, kuat=0.35, s=1.0):
    """selaput tipis berurat (telinga, sirip): m = pendar"""
    n = N(nm)
    rus, cek = _lekuk(n)
    m = _m(n)
    w = n.campur(n.ramp(n.noise(8 * s, 7, 0.68), 0.34, 0.68), srgb(dasar), srgb(terang))
    ur = _retak(n, 24 * s, 0.10, 0.25)
    w = n.campur(n.math("MULTIPLY", ur, 0.6), w, srgb(0x3A1418))
    w = n.campur(n.math("MULTIPLY", rus, 0.45), w, srgb(0xD8B888))
    w = n.campur(n.math("MULTIPLY", cek, 0.75), w, srgb(0x1A0C0A))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(5 * s, 8, 0.7), 0.54, 0.7), 0.6), w, srgb(0x241C16))
    _nyala(n, srgb(pendar), n.math("MULTIPLY", n.math("MULTIPLY", m, n.math("SUBTRACT", 1.0, n.math("MULTIPLY", ur, 0.85))), kuat))
    nor = n.bump(n.noise(120 * s, 4), 0.25, 0.002 / s)
    nor = n.bump(ur, 0.5, 0.003 / s, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(24 * s), 0.3), 0.22), 0.0, nor)


def lambung(nm, hx, s=1.0):
    """pelat lambung kapal: cat terkelupas, karat berlapis, garam"""
    n = N(nm)
    rus, cek = _lekuk(n)
    d = srgb(hx)
    ct = n.campur(n.ramp(n.noise(4 * s, 6), 0.35, 0.65), d, tuple(c * 0.5 for c in d[:3]) + (1,))
    kr = n.campur(n.ramp(n.noise(18 * s, 8, 0.7), 0.35, 0.65), srgb(0x5A2A14), srgb(0x2A1710))
    kr = n.campur(n.math("MULTIPLY", n.ramp(n.noise(45 * s, 5), 0.5, 0.7), 0.6), kr, srgb(0x8A4A20))
    pc = n.math("ADD", n.ramp(n.noise(6 * s, 10, 0.74), 0.46, 0.53), n.math("MULTIPLY", rus, 0.8))
    w = n.campur(pc, ct, kr)
    lel = n.ramp(n.noise(12 * s, 6, 0.6, n.koordinat((1, 1, 0.09))), 0.54, 0.70)
    w = n.campur(n.math("MULTIPLY", lel, 0.65), w, srgb(0x2C150B))
    w = n.campur(n.math("MULTIPLY", n.ramp(rus, 0.75, 1.0), 0.55), w, srgb(0x8C8880))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(9 * s, 9, 0.75), 0.58, 0.7), 0.5), w, srgb(0x9FA49A))
    w = n.campur(n.math("MULTIPLY", cek, 0.8), w, srgb(0x0D0907))
    w = n.campur(n.math("MULTIPLY", n.celah(0.06 / s), 0.8), w, srgb(0x0B0807))
    w = n.campur(n.math("MULTIPLY", _m(n), 0.85), w, srgb(0xB08A1C))
    r = n.math("ADD", n.math("MULTIPLY", pc, 0.28), n.math("ADD", n.math("MULTIPLY", n.noise(20 * s), 0.25), 0.34))
    nor = n.bump(n.noise(60 * s, 8, 0.72), 0.5, 0.004 / s)
    nor = n.bump(n.math("SUBTRACT", 1.0, pc), 0.6, 0.003 / s, nor)
    return n.pakai(w, r, n.math("MULTIPLY", n.ramp(rus, 0.75, 1.0), 0.6), nor)


def _atas(n):
    """0 = menghadap bawah, 1 = menghadap atas (pose ikat)"""
    s = n.node("ShaderNodeSeparateXYZ")
    n.link(n.node("ShaderNodeNewGeometry").outputs["Normal"], s.inputs[0])
    return n.math("ADD", n.math("MULTIPLY", s.outputs[2], 0.5, False), 0.5)


def satwa(nm, atas, bawah, noda, s=1.0, pola="bercak", daging=0x7E2A2C, pendar=None, kuat=0.5, kasar=0.13, sisik=0.0, padat=0.85, batas=(0.18, 0.62)):
    """kulit hewan laut basah: punggung gelap, perut pucat, pola, lendir. m = daging terbuka (insang, mulut) atau pendar"""
    n = N(nm)
    rus, cek = _lekuk(n)
    m = _m(n)
    a = srgb(atas)
    w = n.campur(n.ramp(n.noise(6 * s, 7, 0.68), 0.34, 0.68), a, tuple(c * 0.55 for c in a[:3]) + (1,))
    pt = n.ramp(n.math("ADD", _atas(n), n.math("MULTIPLY", n.math("SUBTRACT", n.noise(5 * s, 5), 0.5, False), 0.55, False)), *batas)
    w = n.campur(pt, srgb(bawah), w)
    if pola == "bercak":
        p = n.ramp(n.noise(8 * s, 6, 0.62), 0.50, 0.575)
    elif pola == "totol":
        p = n.math("SUBTRACT", 1.0, n.ramp(n.math("ADD", _sel(n, 15 * s), n.math("MULTIPLY", n.noise(22 * s), 0.25)), 0.34, 0.46))
    elif pola == "cincin":
        d = n.math("ADD", _sel(n, 9 * s), n.math("MULTIPLY", n.noise(20 * s), 0.18))
        p = n.math("MULTIPLY", n.ramp(d, 0.22, 0.30), n.math("SUBTRACT", 1.0, n.ramp(d, 0.36, 0.46)))
    elif pola == "loreng":
        g = n.node("ShaderNodeTexWave", bands_direction="Y")
        n.link(n.koordinat(), g.inputs["Vector"])
        g.inputs["Scale"].default_value, g.inputs["Distortion"].default_value, g.inputs["Detail Scale"].default_value = 2.6 * s, 5.0, 1.6
        p = n.ramp(g.outputs["Fac"], 0.48, 0.62)
    else:
        p = 0.0
    if pola != "polos":
        w = n.campur(n.math("MULTIPLY", p, padat), w, srgb(noda))
    ur = n.math("MULTIPLY", _retak(n, 12 * s, 0.07), n.ramp(n.noise(4 * s), 0.40, 0.62))
    w = n.campur(n.math("MULTIPLY", ur, 0.35), w, srgb(0x3A2430))
    w = n.campur(n.math("MULTIPLY", rus, 0.38), w, tuple(min(1, c * 1.5 + 0.05) for c in srgb(bawah)[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", cek, 0.8), w, srgb(0x08090B))
    w = n.campur(n.math("MULTIPLY", n.celah(0.07 / s), 0.6), w, srgb(0x07080A))
    w = n.campur(n.math("MULTIPLY", m, 0.92), w, n.campur(n.ramp(n.noise(26 * s, 5), 0.35, 0.65), srgb(daging), tuple(c * 0.45 for c in srgb(daging)[:3]) + (1,)))
    if pendar:                                        # cincin: polanya sendiri yang menyala
        _nyala(n, srgb(pendar), n.math("MULTIPLY", n.math("MULTIPLY", p, n.ramp(n.noise(3 * s), 0.42, 0.6)) if pola == "cincin" else m, kuat))
    r = n.math("ADD", n.math("MULTIPLY", n.noise(18 * s, 5), 0.30), kasar - 0.05)
    nor = n.bump(n.noise(210 * s, 3), 0.22, 0.0016 / s)
    if sisik:
        nor = n.bump(n.math("SUBTRACT", 1.0, n.ramp(_sel(n, 85 * s), 0.10, 0.62)), sisik, 0.003 / s, nor)
    else:
        nor = n.bump(n.noise(60 * s, 6, 0.7), 0.35, 0.004 / s, nor)
    nor = n.bump(ur, 0.35, 0.003 / s, nor)
    return n.pakai(w, r, 0.0, nor)


def kitin(nm, dasar, tua, terang, s=1.0, pola=True, kasar=0.24, perut=None):
    """cangkang krustasea basah: butir, bercak, rusuk pucat, celah hitam"""
    n = N(nm)
    rus, cek = _lekuk(n)
    w = n.campur(n.ramp(n.noise(5 * s, 8, 0.7), 0.36, 0.64), srgb(dasar), srgb(tua))
    if perut:
        w = n.campur(n.ramp(_atas(n), 0.12, 0.46), srgb(perut), w)
    if pola:
        d = n.math("ADD", _sel(n, 17 * s), n.math("MULTIPLY", n.noise(30 * s), 0.25))
        w = n.campur(n.math("MULTIPLY", n.math("SUBTRACT", 1.0, n.ramp(d, 0.24, 0.38)), 0.55), w, srgb(terang))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(11 * s, 9, 0.74), 0.55, 0.70), 0.55), w, srgb(0x2A2C1E))       # ganggang
    w = n.campur(n.math("MULTIPLY", rus, 0.6), w, srgb(terang))
    w = n.campur(n.math("MULTIPLY", cek, 0.85), w, srgb(0x0E0808))
    w = n.campur(n.math("MULTIPLY", n.celah(0.05 / s), 0.75), w, srgb(0x0A0606))
    w = n.campur(n.math("MULTIPLY", _m(n), 0.92), w, srgb(0x120D0C))
    bt = n.math("SUBTRACT", 1.0, n.ramp(_sel(n, 75 * s), 0.08, 0.42))
    nor = n.bump(n.noise(150 * s, 5, 0.7), 0.35, 0.002 / s)
    nor = n.bump(bt, 0.45, 0.0035 / s, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(16 * s, 6), 0.34), kasar - 0.08), 0.0, nor)


def bening(nm, pangkal, ujung, pendar=0.03, s=1.0):
    """gigi bening seperti kaca, gusi gelap di celah"""
    n = N(nm)
    rus, cek = _lekuk(n)
    w = n.campur(n.ramp(n.noise(30 * s, 5), 0.35, 0.7), srgb(ujung), srgb(pangkal))
    w = n.campur(n.math("MULTIPLY", n.celah(0.03 / s), 0.75), w, srgb(0x3A1416))
    _nyala(n, srgb(ujung), pendar)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(40 * s), 0.12), 0.06), 0.0, n.bump(n.noise(60 * s, 4, 0.6, n.koordinat((1, 1, 0.2))), 0.25, 0.002))



def pijar(nm, tepi, tengah, kuat, s=1.0):
    """jaringan bening bercahaya dari dalam: urat gelap, inti terang"""
    n = N(nm)
    a = n.ramp(n.noise(22 * s, 4), 0.36, 0.66)
    ur = _retak(n, 30 * s, 0.10, 0.2)
    w = n.campur(a, srgb(tepi), srgb(tengah))
    _nyala(n, w, n.math("MULTIPLY", n.math("SUBTRACT", 1.0, n.math("MULTIPLY", ur, 0.75)), kuat))
    return n.pakai(n.campur(ur, w, srgb(0x0C1A18)), 0.1, 0.0, n.bump(ur, 0.4, 0.002))


DAFTAR = {
    "kulit_hanyut": lambda k: kulit(k, 0x7D8A6E, 0x3D3A46, 0x2A3A30, 0.34),
    "kulit_pucat": lambda k: kulit(k, 0xA29E94, 0x57424E, 0x4A3444, 0.44, 1.0),
    "kulit_badak": lambda k: kulit(k, 0x77705F, 0x40343A, 0x3A2A28, 0.5, 0.6),
    "telinga": lambda k: selaput(k, 0x4A3328, 0x80604A, 0x9A2A1C, 0.10),
    "sirip": lambda k: selaput(k, 0x1E2C34, 0x4A6468, 0x40D8C8, 0.7),
    "licin_selam": lambda k: licin(k, 0x26333E, 0x5A6C76, 1.3, 0x40D8C8),
    "neoprena": lambda k: kain(k, 0x17191B, 260, 0.9),
    "jaring": lambda k: kain(k, 0x4E5A46, 60, 0.6),
    "perban": lambda k: kain(k, 0x8E8468, 180, 0.5),
    "lambung": lambda k: lambung(k, 0x33414A),
    "lambung_b": lambda k: lambung(k, 0x5A5C54),
    "mata_bara": lambda k: mata(k, 0xC8A060, 0xFF7A20, 0.6),
    "kulit_a": lambda k: kulit(k, 0x7E8E8A, 0x3C3B4C, 0x2B3348),
    "kulit_b": lambda k: kulit(k, 0x74857F, 0x35404A, 0x263A42),
    "kulit_c": lambda k: kulit(k, 0x909C97, 0x4C4356, 0x343A58),
    "gigi": lambda k: tulang(k, 0x9C8C68, 4.0),
    "mata": mata,
    "rambut": rambut,
    "rambut_c": lambda k: rambut(k, 0x1E1712),
    "wearpak": lambda k: kain(k, 0x7C4422),
    "teknisi": lambda k: kain(k, 0x2B3A50),
    "rompi": lambda k: kain(k, 0x8B8347, 90),
    "jas": lambda k: kain(k, 0x99917A),
    "medis": lambda k: kain(k, 0x2F524D),
    "celana": lambda k: kain(k, 0x35393C),
    "kanvas_selam": lambda k: kain(k, 0x7C6E4C, 95, 0.5),
    "tali": lambda k: kain(k, 0x2B2A26, 70, 0.4),
    "masker": lambda k: kain(k, 0x8FA8A6, 220),
    "sepatu": lambda k: kain(k, 0x1E1C1A, 30, 0.75),
    "karang": lambda k: karang(k, 0x6A413C, 0xC4A890),
    "karang_b": lambda k: karang(k, 0x4A3F46, 0xA8988C),
    "teritip": lambda k: tulang(k, 0xA9A595, 2.5),
    "tulang": tulang,
    "tulang_induk": lambda k: tulang(k, 0xA79A80, 0.32),
    "cangkang": lambda k: tulang(k, 0x6E665C, 0.4),
    "cangkang_kecil": lambda k: tulang(k, 0x54382F, 1.6),
    "licin": lambda k: licin(k, 0x1D2322, 0x46504C, 1.0, 0x35D8D0),
    "licin_kecil": lambda k: licin(k, 0x3A2A28, 0x6B5148, 1.8, 0x35D8D0),
    "licin_induk": lambda k: licin(k, 0x23292E, 0x4F5558, 0.35, 0x35D8D0),
    "karang_induk": lambda k: karang(k, 0x54403C, 0xB8A48C, 0x2FE0C8, 0.6, 0.35),
    "mata_induk": lambda k: mata(k, 0xC8A060, 0xFF9A30, 0.8),
    "gigi_induk": lambda k: tulang(k, 0xA8966E, 0.6),
    "tabung": lambda k: hp.m_cat(k, 0xC48F12, 1.35),
    "helm": lambda k: hp.m_cat(k, 0xA87C18, 1.7),
    "tembaga": tembaga,
    "kaca_helm": kaca_helm,
    "inti": lambda k: inti(k, 0.5),
    "lampu_merah": lambda k: lampu(k, 0xFF4A20, 0.95),
    # --- makhluk laut
    "kulit_sungut": lambda k: satwa(k, 0x2C2A2C, 0x5E4A44, 0x120F12, 1.0, "bercak", 0x5E1C20, kasar=0.10),
    "kulit_gurita": lambda k: satwa(k, 0x4C2A30, 0x8E7468, 0x2A5C8C, 1.0, "cincin", 0x7A3430, 0x2E9BFF, 0.42, kasar=0.11, padat=0.85),
    "kulit_belut": lambda k: satwa(k, 0x4E4A22, 0x9A8C50, 0x16160E, 0.9, "totol", 0x8C2A2C, kasar=0.12, padat=0.92),
    "kulit_gua": lambda k: satwa(k, 0x6E5460, 0xB89890, 0x241824, 1.2, "totol", 0xA8323A, kasar=0.10, padat=0.8),
    "kulit_hiu": lambda k: satwa(k, 0x3E4A54, 0xB4B6AC, 0x222A32, 0.8, "bercak", 0x9A2A2C, kasar=0.18, sisik=0.25, padat=0.7, batas=(0.30, 0.52)),
    "kulit_viper": lambda k: satwa(k, 0x232C38, 0x5E7480, 0x0C1018, 1.0, "loreng", 0x7A2432, kasar=0.12, sisik=0.75, padat=0.7),
    "kulit_umang": lambda k: satwa(k, 0x7A4436, 0xB08468, 0x3A1E1E, 1.0, "totol", 0x9A3A34, kasar=0.14, padat=0.7),
    "kulit_induk": lambda k: satwa(k, 0x2E3A44, 0x7A6C68, 0x141A22, 0.33, "bercak", 0x9A2E34, 0x35D8D0, 0.5, kasar=0.12, padat=0.75),
    "daging": lambda k: satwa(k, 0x6E262A, 0x84403C, 0x3A0E14, 1.6, "bercak", kasar=0.08, padat=0.6),
    "daging_induk": lambda k: satwa(k, 0x8A3034, 0xA04A44, 0x4A1218, 0.45, "bercak", kasar=0.08, padat=0.6),
    "batil": lambda k: satwa(k, 0xC6A894, 0xD8BEA8, 0x8A5A54, 2.0, "bercak", kasar=0.12, padat=0.4),
    "kitin_kepiting": lambda k: kitin(k, 0x6E2C1E, 0x34161A, 0xC08A5A, 1.0, perut=0xA88A66),
    "kitin_belut": lambda k: kitin(k, 0x5A3A22, 0x2A1A14, 0xB89858, 1.2),
    "kitin_udang": lambda k: kitin(k, 0x2C5A44, 0x16302E, 0xC8904A, 0.8, perut=0x9A6A40),
    "kitin_udang_b": lambda k: kitin(k, 0x9A3A1E, 0x5A1E1A, 0xE0B070, 0.8),
    "kitin_umang": lambda k: kitin(k, 0x7A3424, 0x3C1A1C, 0xC49A72, 1.0, perut=0xA88468),
    "kitin_kecil": lambda k: kitin(k, 0x5E4438, 0x2C2022, 0xB09478, 1.8, perut=0x9A8470),
    "sirip_sungut": lambda k: selaput(k, 0x241C20, 0x5E4038, 0x58D0E8, 0.10),
    "sirip_belut": lambda k: selaput(k, 0x3E3A1C, 0x7E7038, 0x9A7A20, 0.0),
    "sirip_gua": lambda k: selaput(k, 0x4A1E2A, 0x96525A, 0xFF5A40, 0.12),
    "sirip_hiu": lambda k: selaput(k, 0x2A343C, 0x54626A, 0x40D8C8, 0.25),
    "sirip_viper": lambda k: selaput(k, 0x161E2A, 0x34485A, 0x4AA8FF, 0.16),
    "sirip_udang": lambda k: selaput(k, 0x1E5A58, 0xB05A34, 0xFF5A30, 0.25),
    "gigi_kaca": lambda k: bening(k, 0x9A9A8A, 0xD8E0D8, 0.04),
    "gigi_kaca_induk": lambda k: bening(k, 0x9A9A8A, 0xD8E0D8, 0.05, 0.4),
    "fotofor": lambda k: lampu(k, 0x3AB8FF, 0.95),
    "fotofor_hijau": lambda k: lampu(k, 0x48FFC0, 0.85),
    "umpan": lambda k: pijar(k, 0x1E8C78, 0x9CFFD8, 0.85),
    "mata_hitam": lambda k: lampu(k, 0x0B090B, 0.05),
}


def ambil(spec):
    if spec in DAFTAR:
        if spec not in hp._MAT:
            hp._MAT[spec] = DAFTAR[spec]("mk_" + spec)
        return hp._MAT[spec]
    return hp.mat(spec)
