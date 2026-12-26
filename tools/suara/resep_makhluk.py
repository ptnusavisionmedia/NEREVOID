"""Resep makhluk: sumber glotis tak teratur + rongga bergerak + lapisan khas tiap jenis."""
from dsp import *
from resep_benda import DAFTAR, bunyi, klek, debuk, seret, denting_kecil, napas_, _langkah, _pukulan_badan, _dentang, saring_sapu, derit_logam, kain

# f0 dasar, skala rongga (kecil = badan besar), serak, dsb.
P = {
    "awak":        dict(f0=104, sk=0.93, sub=0.35, kacau=0.25, jit=0.045, shim=0.28, geram=(31, 0.45), napas=0.55, hf=0.10, lapis=((0.5, 0.80, 0.45),), basah=0.35, bw=1.2),
    "selam_berat": dict(f0=74, sk=0.80, sub=0.45, kacau=0.2, jit=0.035, shim=0.25, geram=(24, 0.5), napas=0.6, hf=0.0, lapis=((0.5, 0.72, 0.5),), basah=0.15, bw=1.2),
    "anakan":      dict(f0=510, sk=1.85, sub=0.30, kacau=0.3, jit=0.07, shim=0.35, geram=(58, 0.6), napas=0.45, hf=0.25, lapis=((1.51, 2.1, 0.4),), basah=0.2, bw=1.5),
    "pemburu":     dict(f0=82, sk=0.70, sub=0.4, kacau=0.18, jit=0.05, shim=0.3, geram=(37, 0.6), napas=0.5, hf=0.12, lapis=((0.5, 0.58, 0.6), (6.3, 1.12, 0.30)), basah=0.15, bw=1.2),
    "induk":       dict(f0=56, sk=0.52, sub=0.5, kacau=0.2, jit=0.05, shim=0.3, geram=(21, 0.55), napas=0.5, hf=0.08, lapis=((0.5, 0.45, 0.7), (1.98, 0.68, 0.45), (8.4, 1.0, 0.16)), basah=0.5, bw=1.1),
    "perayap":     dict(f0=138, sk=1.04, sub=0.45, kacau=0.45, jit=0.07, shim=0.4, geram=(44, 0.65), napas=1.1, hf=0.25, lapis=((0.5, 0.86, 0.35),), basah=0.2, bw=1.4),
    "pendengar":   dict(f0=205, sk=0.98, sub=0.5, kacau=0.5, jit=0.08, shim=0.45, geram=(66, 0.7), napas=0.8, hf=0.2, lapis=((2.9, 1.15, 0.35), (0.5, 0.84, 0.4)), basah=0.1, bw=1.3),
    "penyelam":    dict(f0=118, sk=0.88, sub=0.4, kacau=0.35, jit=0.05, shim=0.35, geram=(52, 0.6), napas=2.6, hf=0.9, lapis=((0.5, 0.75, 0.35),), basah=0.45, bw=1.5),
    "penghantam":  dict(f0=47, sk=0.55, sub=0.45, kacau=0.12, jit=0.035, shim=0.25, geram=(18, 0.55), napas=0.5, hf=0.03, lapis=((0.5, 0.48, 0.7), (1.5, 0.62, 0.4)), basah=0.1, bw=1.1),
}

GERAK = {
    "lihat":  (1.15, [(0, 0.8), (0.25, 1.15), (0.55, 1.62), (0.85, 1.45), (1, 1.05)], [(0, U_), (0.3, O_), (0.6, A_), (1, EH)], [(0, 0), (0.1, 0.35), (0.45, 0.8), (0.7, 1), (0.88, 0.6), (1, 0)]),
    "serang": (0.78, [(0, 1.25), (0.2, 1.95), (0.55, 1.75), (1, 1.0)], [(0, EH), (0.25, A_), (1, O_)], [(0, 0), (0.05, 0.8), (0.25, 1), (0.6, 0.8), (1, 0)]),
    "sakit":  (0.52, [(0, 1.35), (0.15, 1.8), (1, 0.85)], [(0, A_), (0.4, EH), (1, U_)], [(0, 0), (0.05, 1), (0.3, 0.8), (1, 0)]),
    "mati":   (2.3, [(0, 1.5), (0.12, 1.75), (0.4, 1.1), (0.75, 0.62), (1, 0.42)], [(0, A_), (0.3, EH), (0.65, O_), (1, U_)], [(0, 0), (0.04, 1), (0.3, 0.75), (0.55, 0.5), (0.8, 0.32), (1, 0)]),
}


def _pita(r, p, dur, f0, formant, env, kali=1.0, g=1.0, ringan=1.0):
    d = suara(dur, [(t, p["f0"] * kali * v) for t, v in f0], formant, r, env, r.uniform(0.5, 0.62), p["jit"], p["shim"], p["sub"] * ringan, p["kacau"] * ringan,
              p["napas"], p["geram"], p["sk"], p["bw"], 0.05, 1.4, 1.0, p["hf"])
    return g * rms1(d)


def _vokal(r, nama, aksi):
    p = P[nama]; dur, f0, fm, env = GERAK[aksi]
    dur *= r.uniform(0.88, 1.14) * {"induk": 1.55, "penghantam": 1.35, "selam_berat": 1.15, "anakan": 0.62, "pendengar": 0.95}.get(nama, 1.0)
    f0 = [(t, v * r.uniform(0.93, 1.08)) for t, v in f0]
    y = _pita(r, p, dur, f0, fm, env)
    for k, sk, g in p["lapis"]:
        q = dict(p, sk=sk, geram=(p["geram"][0] * r.uniform(0.7, 1.4), p["geram"][1]), jit=p["jit"] * 1.3)
        z = _pita(r, q, dur, f0, fm, env, k, g); m = min(len(y), len(z)); y[:m] += z[:m]
    n = len(y)
    if p["basah"] > 0:                            # dahak: gerbang acak + gelembung kecil
        a = np.clip(1 + p["basah"] * 1.2 * goyang(n, 34, r), 0.1, None)
        e = garis(n, env)
        y = y * a + p["basah"] * 0.55 * rms1(gelembung(n, 230 * e + 1, r, 0.0015, 0.008, 0.15)) * e
    # teriakan nyata menonjol di 2-5 kHz (rongga laring), bukan hanya di dada
    c = 3000 * p["sk"] ** 0.6
    y = saring(y, puncak(c, 0.9, 13) * H(lambda f: 1 + 1.6 / (1 + (1400 / f) ** 2)))
    return jenuh(rms1(y) * 0.36, 1.1)


def _seram(r, nama, dur, laju, hening=0.0):
    """gumam/derak pelan: pita suara nyaris lepas, tiap denyut terdengar"""
    p = dict(P[nama]); p["f0"] = laju; p["kacau"] = 0.5; p["shim"] = 0.5; p["jit"] = 0.12; p["geram"] = (7, 0.5)
    n = N(dur)
    vk = [U_, EH, O_, E_, A_]; q = r.permutation(5); lekuk = r.uniform(0.25, 1.0, 4)      # tiap varian bergumam lain
    y = _pita(r, p, dur, [(t, r.uniform(0.65, 1.4)) for t in (0, 0.25, 0.5, 0.75, 1)], [(0, vk[q[0]]), (0.35, vk[q[1]]), (0.7, vk[q[2]]), (1, U_)],
              [(0, 0)] + [(r.uniform(-0.05, 0.05) + 0.2 * (k + 1), lekuk[k]) for k in range(4)] + [(1, 0)])
    return y[:n]


def _klik_rongga(r, f=1500, g=1.0):
    """klik lidah/langit-langit: letupan hampa + dua resonansi rongga"""
    n = N(0.09)
    x = np.zeros(n); x[:N(0.0006)] = r.standard_normal(N(0.0006)); x[0] += 4
    h = modal(n, np.array([f, f * 1.9, f * 3.1, f * 0.45]) * r.uniform(0.95, 1.05), np.array([0.03, 0.018, 0.012, 0.035]), np.array([1, 0.7, 0.45, 0.5]), r)
    return g * norm(konv(x, h)[:n])


def _deret_klik(r, dur, laju, f, turun=False):
    """derak: jeda antar klik berubah halus, bukan metronom"""
    y = np.zeros(N(dur + 0.12)); t = 0.0; k = 0
    while t < dur:
        u = t / dur; v = np.interp(u, np.linspace(0, 1, len(laju)), laju)
        tumpuk(y, _klik_rongga(r, f * (1 + 0.12 * np.sin(5 * u) + r.uniform(-0.04, 0.04)), r.uniform(0.55, 1.0)), t)
        t += r.uniform(0.75, 1.3) / v; k += 1
    return y


def _tapis_helm(y):
    """suara dari dalam helm kuningan"""
    a = saring(y, lp(1100, 2) * resonan([(210, 4, 1.3), (430, 6, 1.6), (820, 7, 1.0), (1330, 9, 0.35)], 0.35))
    h = modal(N(0.25), np.array([212.0, 431, 655, 823, 1330]), np.array([0.09, 0.08, 0.06, 0.05, 0.03]), np.array([1, 0.9, 0.5, 0.5, 0.2]), acak("helm"))
    return rms1(a) + 0.35 * rms1(konv(rms1(a), h)[:len(a)])


def _katup_napas(r, dur=1.0, masuk=True):
    """regulator selam: desis sempit + gelembung buang"""
    n = N(dur)
    if masuk:
        e = garis(n, [(0, 0), (0.08, 0.8), (0.7, 1), (0.85, 0.2), (1, 0)])
        return 0.5 * warna(n, r, bp(500, 3400, 1) * puncak(1150, 3, 9) * puncak(2300, 4, 6)) * e * (1 + 0.18 * goyang(n, 30, r))
    e = garis(n, [(0, 0), (0.05, 1), (0.6, 0.6), (1, 0)])
    return 0.30 * warna(n, r, bp(160, 1300, 1)) * e + 0.6 * rms1(gelembung(n, 130 * e, r, 0.004, 0.016, 0.2)) * np.sqrt(e)


def _cakar(r, jml, jeda, f=1700, serak=0.3):
    y = np.zeros(N(jml * jeda + 0.3))
    for k in range(jml):
        t = k * jeda + r.uniform(0, jeda * 0.5)
        tumpuk(y, klek(r, r.uniform(f * 0.8, f * 1.3), 0.03, 0.12, 0.16, 0.0003, 14), t, r.uniform(0.4, 1.0))
        tumpuk(y, seret(0.05, r, mode_pelat(2400, 1.6, 20, r, 0.03, 0.4), [(0, 1), (1, 0)], 4000, 0.4), t + 0.004, serak * r.uniform(0.4, 1))
    return y


def _gab(*lap):
    n = max(N(t) + len(x) for x, t, g in lap); y = np.zeros(n)
    for x, t, g in lap: tumpuk(y, x, t, g)
    return y


# ================================================================== ciri tiap jenis
def _diam(r, nama):
    if nama == "awak":
        a = r.uniform(0.6, 1.1); b = r.uniform(1.0, 1.9)
        return _gab((napas_(a, r, True, 1.0, 0.92), 0, 0.30), (_seram(r, nama, b, r.uniform(38, 58)), a * 0.9, 0.5), (napas_(r.uniform(0.5, 0.9), r, False, 1, 0.9), a + b * 0.75, 0.25))
    if nama == "selam_berat":
        return _gab((_katup_napas(r, 1.1, True), 0, 1.0), (_tapis_helm(_seram(r, nama, 1.3, 38)), 0.95, 0.30), (_katup_napas(r, 1.2, False), 1.25, 0.9))
    if nama == "anakan":
        return _gab((_deret_klik(r, 0.45, (26, 44, 30), 2700), 0, 0.6), (_deret_klik(r, 0.35, (34, 22), 3100), 0.62 + r.uniform(0, 0.15), 0.5), (0.30 * _vokal(r, nama, "sakit"), 0.3, 0.45))
    if nama == "pemburu":
        return _gab((napas_(1.2, r, True, 1, 0.66), 0, 0.4), (_seram(r, nama, r.uniform(1.3, 2.0), r.uniform(28, 38)), r.uniform(0.7, 1.0), 0.7), (_deret_klik(r, r.uniform(0.3, 0.7), (15, 24), 900), r.uniform(1.0, 1.8), 0.22))
    if nama == "induk":
        return _gab((napas_(2.0, r, True, 1, 0.48), 0, 0.5), (_seram(r, nama, 2.6, 24), 1.2, 0.8), (rms1(gelembung(N(2.4), 60, r, 0.004, 0.018, 0.2)), 1.2, 0.35))
    if nama == "perayap":
        return _gab((napas_(r.uniform(0.6, 1.0), r, True, 1, 1.1), 0, 0.4), (_deret_klik(r, r.uniform(0.4, 1.0), r.permutation([14, 24, 38, 22]), r.uniform(1050, 1400)), r.uniform(0.5, 0.8), 0.6), (napas_(r.uniform(0.7, 1.1), r, False, 1, 1.0), r.uniform(1.2, 1.6), 0.4), (_cakar(r, int(r.integers(2, 5)), 0.09), r.uniform(1.4, 2.0), 0.12))
    if nama == "pendengar":
        return _gab((_deret_klik(r, 0.55, (9, 26, 42), 1450), 0, 1.0), (_deret_klik(r, 0.8, (40, 20, 9), 1300), 0.85 + r.uniform(0, 0.2), 0.8), (napas_(0.8, r, True, 1, 1.0), 0.5, 0.12))
    if nama == "penyelam":
        n = N(1.6); e = garis(n, [(0, 0), (0.12, 0.9), (0.5, 1), (0.8, 0.4), (1, 0)])
        d = warna(n, r, bp(1900, 9000, 1) * puncak(3300, 3, 8) * puncak(5600, 4, 5)) * e * np.clip(1 + 0.5 * goyang(n, 17, r), 0.1, None)
        return _gab((d, 0, 0.6), (rms1(gelembung(N(1.8), 75, r, 0.002, 0.011, 0.25)), 0.4, 0.5), (_seram(r, nama, 1.2, 42), 0.7, 0.35))
    return _gab((napas_(1.7, r, True, 1, 0.5), 0, 0.5), (_seram(r, nama, 2.0, 27), 1.1, 0.9), (napas_(1.6, r, False, 1, 0.48), 1.9, 0.5))


def _khas(r, nama, aksi, y):
    """lapisan yang membuat jenis langsung dikenali"""
    n = len(y) / SR
    if nama == "selam_berat":
        z = _gab((_tapis_helm(y), 0, 0.42), (_katup_napas(r, 0.8, False), n * 0.6, 0.6))
        if aksi == "serang": z = _gab((z, 0, 1), (seret(0.4, r, mode_pelat(300, 1.6, 30, r, 0.15, 0.4), [(0, 0), (0.5, 1), (1, 0)], 1500), 0.0, 0.25))
        if aksi == "sakit": z = _gab((z, 0, 1), (_dentang(r, 240, 0.6, 0.4, 0.0008, 90, 0.5), 0, 0.7))
        if aksi == "mati": z = _gab((z, 0, 1), (_dentang(r, 130, 0.9, 0.5, 0.002, 52, 1.2), 1.55, 1.3), (klek(r, 700, 0.1, 0.3, 0.8), 1.7, 0.5), (rms1(gelembung(N(1.6), garis(N(1.6), [(0, 160), (1, 5)]), r, 0.004, 0.015)), 1.2, 0.25))
        return z
    if nama == "anakan":
        k = _deret_klik(r, n * 0.8, (44, 60, 30) if aksi != "mati" else (50, 20, 7), 2900)
        return _gab((y, 0, 1), (k, 0.02, 0.35))
    if nama == "pendengar":
        k = _deret_klik(r, 0.35, (20, 55), 1500) if aksi in ("lihat", "serang") else _deret_klik(r, n, (45, 14, 6), 1300)
        return _gab((k, 0, 0.6), (y, 0.28 if aksi == "lihat" else 0.04, 1))
    if nama == "penyelam":
        m = N(n * 1.1); e = garis(m, [(0, 0), (0.06, 1), (0.6, 0.6), (1, 0)])
        d = warna(m, r, bp(2100, 10000, 1) * puncak(3600, 3, 7)) * e * np.clip(1 + 0.4 * goyang(m, 24, r), 0.1, None)
        z = _gab((y, 0, 1), (d, 0, 0.22), (rms1(gelembung(m, 260 * e, r, 0.002, 0.012, 0.2)), 0.05, 0.16))
        return _gab((z, 0, 1), (norm(cebur(0.7, r, 1.5)), 0.02, 0.6)) if aksi in ("serang", "mati") else z
    if nama == "perayap":
        return _gab((y, 0, 1), (_cakar(r, 5, 0.06), 0.05, 0.30)) if aksi in ("serang", "mati") else _gab((y, 0, 1), (_deret_klik(r, n * 0.6, (30, 50), 1300), 0.0, 0.2))
    if nama == "penghantam" and aksi == "serang":
        return _gab((y, 0, 1), (debuk(r, 52, 0.09, 0.6, 0.4, 0.7, 500), n * 0.42, 0.7))
    if nama in ("penghantam", "induk", "pemburu") and aksi == "mati":
        return _gab((y, 0, 1), (debuk(r, 44, 0.16, 1.0, 0.5, 0.9, 700), n * 0.8, 1.2), (debuk(r, 60, 0.09, 0.6, 0.4, 1.0, 900), n * 0.8 + 0.16, 0.6))
    if nama == "awak" and aksi == "mati":
        return _gab((y, 0, 1), (_pukulan_badan(r, 0.5, 66), n * 0.75, 0.8))
    return y


def _kaki(r, nama):
    if nama == "awak":
        a = _langkah(r, "karet", r.uniform(0.12, 0.17)); s = seret(0.22, r, mode_pelat(300, 1.5, 10, r, 0.03, 0.8), [(0, 0), (0.4, 1), (1, 0)], 1800, 1.2)
        b = saring(retak(N(0.2), garis(N(0.2), [(0, 2600), (1, 0)]), r, 1.0), bp(500, 3600, 1))
        return _gab((a, 0, 1), (s, 0.10, 0.22), (norm(b), 0.0, 0.25))
    if nama == "selam_berat":
        return gema(_gab((_dentang(r, 92, 0.6, 0.28, 0.003, 58, 1.2, 40), 0, 1), (klek(r, 700, 0.07, 0.3, 0.9), 0.012, 0.35), (_dentang(r, 120, 0.5, 0.2, 0.003, 76, 1.0, 30), r.uniform(0.13, 0.17), 0.5), (klek(r, 1300, 0.08, 0.2, 0.2), 0.22, 0.12)), "lorong", 0.12, 0.4)
    if nama == "anakan": return _cakar(r, 5, 0.034, 2600, 0.15)
    if nama == "pemburu":
        return gema(_gab((debuk(r, 66, 0.035, 0.35, 0.35, 0.7, 700), 0, 1.0), (_cakar(r, 3, 0.012, 1300, 0.5), 0.0, 0.5), (seret(0.12, r, mode_pelat(700, 1.6, 20, r, 0.05, 0.4), [(0, 1), (1, 0)], 2600), 0.05, 0.14)), "lorong", 0.1, 0.35)
    if nama == "induk":
        n = N(1.0); q = gelembung(n, garis(n, [(0, 380), (0.3, 160), (1, 0)]), r, 0.002, 0.012, 0.2)
        return gema(_gab((debuk(r, 40, 0.13, 0.9, 0.5, 0.8, 500), 0, 1.0), (norm(q), 0.02, 0.4), (kain(0.7, r, ((0.2, 0.1), (0.42, 0.1)), 160, 2200), 0.05, 0.32)), "aula", 0.18, 0.7)
    if nama == "perayap":
        return _gab((_cakar(r, 3, 0.045, 1500, 0.6), 0, 0.7), (debuk(r, 120, 0.02, 0.2, 0.3, 1.0, 1100), 0.01, 0.5), (seret(0.26, r, mode_pelat(420, 1.5, 16, r, 0.05, 0.6), [(0, 0), (0.4, 1), (1, 0)], 1500, 1.2), 0.08, 0.28))
    if nama == "pendengar":
        return _gab((_langkah(r, "karet", r.uniform(0.14, 0.19)), 0, 1.0), (seret(0.16, r, mode_pelat(500, 1.5, 12, r, 0.03, 0.6), [(0, 0), (0.5, 1), (1, 0)], 1300, 1.2), 0.13, 0.15))
    if nama == "penyelam": return _gab((norm(cebur(0.6, r, 1.15)), 0, 1.0), (debuk(r, 95, 0.03, 0.3, 0.3, 0.5, 600), 0, 0.5), (_cakar(r, 2, 0.05, 1500), 0.02, 0.12))
    n = N(1.1); g = saring(retak(n, detik(n, [(0, 0), (0.03, 900), (0.3, 150), (1.1, 0)]), r, 1.1), bp(900, 7000, 1))
    return gema(_gab((debuk(r, 42, 0.075, 1.0, 0.6, 1.3, 900), 0, 0.85), (_dentang(r, 92, 0.9, 0.45, 0.003, 70, 0.5, 70), 0.003, 0.8), (norm(g), 0.01, 0.30)), "lorong", 0.2, 0.6)


def _daftar(nama):
    besar = nama in ("induk", "penghantam", "pemburu")
    bunyi(nama + "_diam", 4, "mk_diam")(lambda r, i: gema(_diam(r, nama), "kecil", 0.12, 0.25))
    for aksi, v in (("lihat", 3), ("serang", 4), ("sakit", 4), ("mati", 3 if nama != "induk" else 2)):
        def fn(r, i, aksi=aksi):
            return gema(_khas(r, nama, aksi, _vokal(r, nama, aksi)), "lorong" if besar else "kecil", 0.18 if besar else 0.12, 0.6 if besar else 0.3)
        bunyi(nama + "_" + aksi, v, "mk_besar" if besar else "makhluk")(fn)
    bunyi(nama + "_langkah", 5 if nama != "induk" else 4, "mk_kaki_berat" if nama in ("induk", "penghantam", "selam_berat") else "mk_kaki")(lambda r, i: _kaki(r, nama))


for _n in P: _daftar(_n)


# ------------------------------------------------------------------ nama lama
@bunyi("geram", 5, "makhluk")
def _(r, i):
    p = P["awak"] if i % 2 else P["pemburu"]
    d = r.uniform(1.0, 1.4)
    y = _pita(r, dict(p, geram=(27, 0.65)), d, [(0, 0.75), (0.4, 1.0), (0.8, 0.85), (1, 0.7)], [(0, U_), (0.5, O_), (1, EH)], [(0, 0), (0.2, 0.7), (0.6, 1), (1, 0)])
    z = _pita(r, dict(p, sk=p["sk"] * 0.8), d, [(0, 0.4), (0.4, 0.5), (1, 0.36)], [(0, U_), (1, O_)], [(0, 0), (0.3, 1), (1, 0)])
    return gema(y + 0.6 * z, "kecil", 0.15, 0.3)


@bunyi("serang", 4, "makhluk")
def _(r, i):
    y = _vokal(r, "awak" if i % 2 else "perayap", "serang"); m = N(0.3)
    w = saring_sapu(derau(m, r), garis(m, [(0, 400), (0.5, 1500), (1, 500)], True), 1.6) * np.hanning(m)
    return gema(_gab((y, 0, 1), (norm(w), 0.05, 0.5), (_pukulan_badan(r, 0.4, 82), 0.22, 0.8)), "kecil", 0.12, 0.3)


@bunyi("klik_pendengar", 4, "makhluk")
def _(r, i): return gema(_deret_klik(r, r.uniform(0.4, 0.6), (11, 30, 40) if i % 2 else (38, 24, 10), 1450), "lorong", 0.2, 0.5)


@bunyi("cakar", 4, "tabrak")
def _(r, i): return gema(_cakar(r, 5, 0.065, 1500, 0.7), "kecil", 0.14, 0.25)
