"""Ganti bunyi sintesis dengan rekaman CC0 / domain publik (ASSET/SUARA/unduhan).
pakai: python tools/suara/rekaman.py [pola ...]      daftar sumber ditulis ke tools/suara/rekaman_sumber.tsv
Nama, jumlah varian, panjang, dan kenyaringan mengikuti resep sintesis. Jalankan sesudah buat_suara.py."""
import sys, os, glob, fnmatch, zlib
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from dsp import *
import buat_suara as B

SUMBER = os.path.normpath(os.path.join(HERE, "..", "..", "..", "ASSET", "SUARA", "unduhan"))
_cache = {}
dipakai = {}          # berkas keluar -> himpunan sumber
_kini = None


def muat(pola):
    """pola glob nama berkas sumber (awalan nomor urut unduhan diabaikan)"""
    f = sorted(glob.glob(os.path.join(SUMBER, "*", "[0-9][0-9][0-9]_" + pola)))
    if not f: raise FileNotFoundError(pola)
    out = []
    for p in f:
        if p not in _cache:
            x = B.baca(p)                        # ffmpeg: laju asli
            sr = int(B.subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=sample_rate", "-of", "csv=p=0", p], capture_output=True).stdout.decode().strip().strip(","))
            if x.ndim == 2: x = x.mean(1)
            if sr != SR:
                x = np.frombuffer(B.subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout, "<f4").astype(float)
            _cache[p] = x / (np.max(np.abs(x)) + 1e-9)
        out.append((p, _cache[p]))
    return out


def catat(p):
    if _kini: dipakai.setdefault(_kini, set()).add(os.path.relpath(p, SUMBER).replace("\\", "/"))


def selubung(x, h=480):
    n = len(x) // h
    return np.sqrt(np.mean(x[:n * h].reshape(n, h) ** 2, 1) + 1e-12)


def kejadian(pola, amb=-24, celah=0.15, minim=0.02):
    """potongan bunyi terpisah, urut menurut berkas lalu waktu"""
    out = []
    for p, x in muat(pola):
        d = 20 * np.log10(selubung(x)); a = d > np.percentile(d, 99.7) + amb
        i, n = 0, len(d)
        while i < n:
            if not a[i]: i += 1; continue
            j, k, diam = i, i, 0
            while k < n and diam < celah * 100:
                if a[k]: j, diam = k, 0
                else: diam += 1
                k += 1
            if (j - i) / 100 >= minim:
                out.append((p, x[max(0, i * 480 - N(0.008)):min(len(x), (j + 9) * 480)], float(d[i:j + 1].max())))
            i = k
    return out


def langkah_tunggal(pola, panjang, amb=-16, jarak=0.3):
    """satu hentakan per potongan, untuk rekaman langkah/detak yang beruntun"""
    out = []
    for p, x in muat(pola):
        e = selubung(x); d = 20 * np.log10(e); ambang = np.percentile(d, 99) + amb
        ix = [i for i in range(2, len(d) - 2) if d[i] > ambang and e[i] == e[max(0, i - 12):i + 13].max()]
        lalu = -999
        for i in ix:
            if i - lalu < jarak * 100: continue
            lalu = i
            a = i
            while a > 0 and i - a < 8 and d[a - 1] > d[i] - 22: a -= 1
            s = x[max(0, a * 480 - N(0.008)):a * 480 + N(panjang)].copy()
            if len(s) > N(0.1): out.append((p, s, float(d[i])))
    return out


def pilih(daftar, i, n=None):
    """ambil varian ke-i dari potongan terkeras, disebar rata"""
    if not daftar: raise ValueError("tidak ada potongan untuk " + str(_kini))
    k = sorted(range(len(daftar)), key=lambda j: -daftar[j][2])[:max(n or 0, len(daftar) * 2 // 3, 1)]
    k.sort()
    p, x, _ = daftar[k[(i * max(1, len(k) // max(n or 1, 1))) % len(k)]]
    catat(p)
    return x.copy()


def nada(x, f):
    """f>1 lebih tinggi & pendek, f<1 lebih berat & panjang"""
    if f == 1: return x
    if f > 1: x = saring(x, lp(21000 / f, 4))
    return np.interp(np.arange(0, len(x) - 1, f), np.arange(len(x)), x)


def pangkas(x, d, ekor=0.25):
    n = N(d)
    if len(x) <= n: return x
    x = x[:n].copy(); m = min(n, N(d * ekor))
    x[-m:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, m))) ** 1.3
    return x


def campur(d, *lapis):
    """lapis = (isyarat, mulai_detik, penguatan)"""
    out = np.zeros(N(d))
    for x, t, g in lapis:
        tumpuk(out, norm(x), t, g)
    return out


def ulang(pola, d, mulai=0.0, silang=1.0, urut=0):
    """potongan sepanjang d detik yang sambungannya mulus"""
    p, x = muat(pola)[urut]; catat(p)
    n, s = N(d), N(silang)
    while len(x) < n + s + N(0.1):
        k = min(N(silang), len(x) // 4); w = np.linspace(0, np.pi / 2, k)
        x = np.concatenate([x[:-k], x[-k:] * np.cos(w) + x[:k] * np.sin(w), x[k:]])
    # cari titik mulai yang paling rata supaya sambungan gelung tidak terdengar
    e = selubung(x, 4800); m = (n + s) // 4800
    def cela(k):
        b = 20 * np.log10(e[k:k + m])
        return abs(b[:6].mean() - b[-6:].mean()) * 3 + b.std() if len(b) == m else 1e9
    awal = N(mulai) // 4800
    calon = range(max(0, awal - 40), max(1, awal + 41))
    a = min(N(mulai), len(x) - n - s)
    if len(e) > m: a = min(min(calon, key=cela) * 4800, len(x) - n - s)
    y = x[a:a + n + s].copy()
    w = np.linspace(0, np.pi / 2, s)
    kepala = y[n:] * np.cos(w) + y[:s] * np.sin(w)
    y = y[:n]; y[:s] = kepala
    return y


def stereo(x, geser=0.011):
    k = N(geser)
    return np.stack([x, 0.6 * x + 0.4 * np.roll(x, k)], 1)


def waktu_asli(nama, varian, i):
    """waktu hentakan pada bunyi sintesis (agar isi ulang tetap seirama dengan animasi)"""
    d = B.DAFTAR[nama]
    berkas = nama if d["varian"] == 1 else "%s_%d" % (nama, i + 1)
    x = B.baca(os.path.join(B.KELUAR, berkas + ".ogg"))
    if x.ndim == 2: x = x.mean(1)
    return len(x) / SR, x


# ------------------------------------------------------------------ resep
R = {}


def resep(*nama):
    def pasang(fn):
        for n in nama: R[n] = fn
        return fn
    return pasang


# senjata
def tembakan(pola, d, amb=-30):
    k = kejadian(pola, amb, 0.6)
    keras = [e for e in k if e[2] > max(v[2] for v in k) - 9]
    def f(i, n):
        p, x, _ = keras[i % len(keras)]; catat(p)
        y = pangkas(x.copy(), d, 0.35)
        if i >= len(keras): y = nada(y, 0.96)
        return y
    return f


@resep("tembak_p9")
def _(nama, i, r): return stereo(tembakan("X_3*P.wav", 1.05)(i, 5), 0.004)
@resep("tembak_ar7")
def _(nama, i, r): return stereo(np.concatenate([tembakan(["C_28P.wav", "D_32P.wav"][i // 3], 0.95)(i % 3, 3)]), 0.004)
@resep("tembak_sg4")
def _(nama, i, r): return stereo(jenuh(norm(nada(tembakan("O_17P.wav", 2.2)(i % 2, 2), 1.0 if i < 2 else 0.95)), 1.8), 0.005)
@resep("tembak")
def _(nama, i, r): return tembakan(["D_24P.wav", "C_29P.wav"][i // 2], 1.15)(i % 2, 2)
@resep("tembak_tb1")
def _(nama, i, r):
    k = sorted(kejadian("WEAPBow_Cross*.wav", -26, 0.12, 0.25), key=lambda e: -e[2])
    s = pilih(k[:6], i, 4)
    return stereo(campur(0.85, (pangkas(s, 0.8), 0, 1.0), (nada(pilih(kejadian("R16-26-Water*.wav"), 0), 1.6)[:N(0.5)], 0.02, 0.18)), 0.004)


def isi(nama, i, potongan):
    """taruh potongan rekaman di saat-saat hentakan bunyi lama"""
    d = B.DAFTAR[nama]
    dur, x = waktu_asli(nama, d["varian"], i)
    e = selubung(x); t = []
    for j in np.argsort(-e):
        if all(abs(j - k) > 30 for k in t) and e[j] > e.max() * 0.2: t.append(int(j))
        if len(t) == len(potongan): break
    t = sorted(t) or [0]
    while len(t) < len(potongan): t.append(min(int(dur * 100) - 20, t[-1] + 45))
    return campur(dur, *[(p, max(0, a * 0.01 - 0.02), g) for (p, g), a in zip(potongan, sorted(t))])


def klik_(pola, i, amb=-24): return pangkas(pilih(kejadian(pola, amb, 0.12), i, 3), 0.6)


@resep("isi_p9")
def _(nama, i, r): return isi(nama, i, [(klik_("X_11.wav", 0), 0.8), (klik_("X_15.wav", 0), 1.0), (klik_("X_18.wav", 0), 0.9)])
@resep("isi_ulang")
def _(nama, i, r): return isi(nama, i, [(klik_("X_18.wav", 0), 0.8), (klik_("D_20.wav", 0), 1.0), (klik_("X_11.wav", 0), 0.9)])
@resep("isi_ar7")
def _(nama, i, r): return isi(nama, i, [(klik_("D_13.wav", 0), 0.8), (klik_("D_16.wav", 0), 1.0), (klik_("D_4.wav", 0), 0.9), (klik_("D_5.wav", 0), 1.0)])
@resep("isi_sg4")
def _(nama, i, r): return pangkas(pilih(kejadian("BLLTShel_Loading*.wav", -22, 0.12), i, 4), 0.5)
@resep("isi_tb1")
def _(nama, i, r):
    k = "WEAPBow_Cross*.wav"
    a = kejadian(k, -26, 0.12, 0.2)
    return isi(nama, i, [(pangkas(a[0][1], 0.5), 0.9), (pangkas(a[2 + i][1], 0.6), 1.0), (pangkas(a[4 + i][1], 0.5), 0.8)])
@resep("pompa_sg4")
def _(nama, i, r):
    x = muat(["O_6.wav", "O_7.wav", "O_8.wav"][i])[0]; catat(x[0])
    k = kejadian(os.path.basename(x[0])[4:], -24, 0.2)
    return campur(0.7, *[(pangkas(s[1], 0.4), 0.02 + 0.28 * j, 1.0) for j, s in enumerate(k[:2])])
@resep("kosong")
def _(nama, i, r): return pangkas(klik_(["X_18.wav", "D_16.wav", "O_8.wav"][i], 0), 0.09)

# tumbukan
@resep("peluru_besi")
def _(nama, i, r): return pangkas(pilih(kejadian("BLLTRico*.wav", -20, 0.3, 0.2), i, 5), 0.55, 0.5)
@resep("peluru_daging")
def _(nama, i, r):
    return campur(0.43, (pilih(kejadian("impactPunch_heavy_*.ogg"), i, 5), 0, 1.0), (saring(nada(pilih(kejadian("slime_0*.ogg"), i, 5), 1.15), hp(500, 2)), 0.008, 1.1), (pilih(kejadian("splash_1*.ogg"), i, 5), 0.015, 0.5))
@resep("kena_kepala")
def _(nama, i, r):
    return campur(0.5, (saring(pilih(kejadian("impactPunch_heavy_*.ogg"), i + 1, 4), hp(350, 2)), 0, 0.8), (saring(pilih(kejadian("impactPlank_medium_*.ogg"), i, 4), hp(500, 2)), 0, 0.7),
                  (pilih(kejadian("splash_1*.ogg"), i, 4), 0.02, 1.0))
@resep("pisau_kena")
def _(nama, i, r):
    return campur(0.42, (pilih(kejadian("knifeSlice*.ogg"), i), 0, 0.8), (pilih(kejadian("impactPunch_medium_*.ogg"), i, 4), 0.03, 0.8),
                  (pilih(kejadian("slime_1*.ogg"), i, 4), 0.04, 0.45))
@resep("percik")
def _(nama, i, r): return pangkas(jenuh(norm(pilih(kejadian("splash_0*.ogg"), i, 4)), 2.5), 0.85)

# tubuh pemain
@resep("sakit")
def _(nama, i, r):
    k = [e for e in kejadian("*Grunts*.wav", -18, 0.2, 0.1) if len(e[1]) < N(0.7)]
    return pangkas(pilih(k, i, 4), 0.3)
@resep("kena_1stperson")
def _(nama, i, r):
    k = [e for e in kejadian("*Grunts*.wav", -18, 0.2, 0.15) if len(e[1]) < N(0.9)]
    return stereo(campur(1.0, (pilih(kejadian("impactPunch_heavy_*.ogg"), i + 2, 4), 0, 1.0), (pilih(k, i + 4, 4), 0.06, 0.7)))
@resep("lari_napas")
def _(nama, i, r): return ulang("*Panting*.wav", 7.8, 0.5, 0.6)
@resep("detak_jantung")
def _(nama, i, r):
    k = langkah_tunggal("HMNHart*.wav", 0.6, -10, 0.7)
    return campur(5.0, *[(pangkas(pilih(k, j % 3 + 1, 4), 0.62, 0.4), 0.15 + j * 0.833, 1.0) for j in range(6)])
@resep("detak")
def _(nama, i, r): return pangkas(pilih(langkah_tunggal("HMNHart*.wav", 0.6, -10, 0.7), i * 3 + 1, 4), 0.75)

# langkah
def jejak(pola, d, amb=-16):
    def f(nama, i, r):
        return pangkas(pilih(langkah_tunggal(pola, d, amb), i, B.DAFTAR[nama]["varian"]), d, 0.45)
    return f


R["langkah"] = jejak("footstep_concrete_*.ogg", 0.5, -20)
R["langkah_karet"] = jejak("footstep_carpet_*.ogg", 0.4, -20)
R["langkah_lantai"] = jejak("R10-05-Footsteps*.wav", 0.36)
R["langkah_besi"] = jejak("R10-43-Footsteps*.wav", 0.5)
R["langkah_kisi"] = jejak("R10-56-Footsteps*.wav", 0.42)


@resep("langkah_air")
def _(nama, i, r):
    a = pilih(langkah_tunggal("R10-31-Walking*.wav", 0.7, -14, 0.6), i, 6)
    return pangkas(a, 0.7, 0.5)


# pintu dan benda dunia
def dari(daftar, dur, ekor=0.25):
    """daftar = [(pola, indeks_kejadian, nada)] per varian"""
    def f(nama, i, r):
        pola, k, fn = daftar[i % len(daftar)]
        ev = kejadian(pola, -34, 0.6)
        panjang = [e for e in ev if len(e[1]) > N(min(dur, 0.7))] or ev
        p, x, _ = panjang[k % len(panjang)]; catat(p)
        return pangkas(nada(x.copy(), fn), dur, ekor)
    return f


R["pintu_geser"] = dari([("R09-05-Sliding*.wav", 0, 1.0), ("R18-37-Sliding*.wav", 0, 1.0), ("DOORSlid*.wav", 0, 1.0)], 2.3)
R["pintu_berat"] = dari([("R19-29-Banging*.wav", 0, 0.92), ("DOORMetl*.wav", 6, 0.9), ("DOORPrisn_Jail*.wav", 11, 0.85)], 3.0)
R["pintu"] = dari([("R09-01-Metal*.wav", 1, 1.0), ("DOORMetl*.wav", 0, 1.0), ("DOORMetl*.wav", 9, 1.0)], 1.9)
R["pintu_kunci"] = dari([("DOORPrisn_Shaking*.wav", 0, 1.0), ("DOORPrisn_Shaking*.wav", 2, 1.0), ("DOORPrisn_Shaking*.wav", 3, 1.0)], 0.75)
R["buka_kunci"] = dari([("MECHLock*.wav", 0, 1.0), ("MECHLock*.wav", 7, 1.0), ("MECHLock*.wav", 12, 1.0)], 0.9)
R["palang"] = dari([("METLImpt_Metal*.wav", 0, 0.8), ("METLImpt_Metal*.wav", 2, 0.75)], 1.6, 0.4)
R["tuas"] = dari([("MECHClik*.wav", 0, 0.8), ("MECHClik*.wav", 1, 0.85), ("METLMvmt_Metallic*.wav", 0, 1.2)], 0.72)
R["sakelar"] = dari([("MECHSwtch*.wav", 2, 1.0), ("MECHSwtch*.wav", 3, 1.0), ("MECHSwtch*.wav", 6, 1.0)], 0.35)
R["katup"] = dari([("*Valve Squeaks*.wav", 0, 0.7), ("*Valve Squeaks*.wav", 8, 0.55)], 2.6)
R["derit"] = dari([("R16-30-Large*.wav", 0, 0.8), ("METLFric_Sliding*.wav", 0, 0.7), ("R16-34-Banging*.wav", 2, 0.75),
                   ("METLMvmt-GIRDERS*.wav", 0, 0.9), ("METLFric_Sliding*.wav", 5, 0.6)], 4.3, 0.4)
R["gesek"] = dari([("METLFric_Sliding*.wav", 2, 1.0), ("METLFric_Sliding*.wav", 4, 1.0), ("METLFric_Sliding*.wav", 7, 0.9), ("METLFric_Sliding*.wav", 9, 1.1)], 1.75)
R["dentum"] = dari([("METLImpt_Metal*.wav", 1, 0.5), ("METLImpt_Metal*.wav", 3, 0.45), ("METLImpt_Metal*.wav", 4, 0.55), ("R16-34-Banging*.wav", 0, 0.6)], 1.5, 0.5)
R["percik_listrik"] = dari([("ELECArc*.wav", 0, 1.0), ("ELECArc*.wav", 2, 1.0), ("ELECArc*.wav", 4, 1.0), ("ELECArc*.wav", 6, 1.0), ("ELECArc*.wav", 8, 1.0)], 0.65, 0.5)


@resep("retakan_lambung")
def _(nama, i, r): return pangkas(ulang("METLMvmt-GIRDERS*.wav", 4.4, [2, 19, 37][i], 0.05), 4.1, 0.35)
@resep("listrik_nyala")
def _(nama, i, r):
    return campur(3.6, (pangkas(muat("ELECSprk*.wav")[0][1][N(0.2 + i):], 1.2), 0, 0.8), (muat("MOTRComb*.wav")[0][1][N(2 + 3 * i):N(5.6 + 3 * i)], 0.3, 0.8))
@resep("tetes")
def _(nama, i, r): return pangkas(pilih(langkah_tunggal("WATRDrip*.wav", 0.95, -14, 1.0), i, 6), 0.95, 0.5)
@resep("cairan")
def _(nama, i, r): return pangkas(muat("R13-57-Heavy*.wav")[0][1][N(1 + 4 * i):], 2.2, 0.4)
@resep("turbin_nyala")
def _(nama, i, r):
    p, x = muat("MOTRComb*.wav")[0]; catat(p)
    return pangkas(x[N(0.4):], 7.8, 0.3)
@resep("lift_tiba")
def _(nama, i, r):
    p, x = muat("*Elevator*.wav")[0]; catat(p)
    return pangkas(x[N(11.0):], 2.5, 0.3)
@resep("luncur")
def _(nama, i, r):
    p, x = muat("BOATSub_Submarine ballast tubes blowing out_*.wav")[0]; catat(p)
    return stereo(pangkas(x, 8.4, 0.35))
@resep("palka_kapal")
def _(nama, i, r):
    p, x = muat("DOORMetl*.wav")[0]; catat(p)
    return campur(3.4, (x[N(0.8):N(3.6)], 0, 1.0), (pilih(kejadian("R19-29-Banging*.wav"), 0), 1.6, 0.7))


# gelung mesin & latar
def gelung(pola, d, mulai=1.0, silang=1.5):
    return lambda nama, i, r: ulang(pola, d, mulai, silang)


R["turbin"] = gelung("MOTRTurb*.wav", 9.0)
R["lift_jalan"] = gelung("MOTRTurb*.wav", 8.0, 12.0, 2.0)
R["mesin_kapal"] = gelung("BOATSub_Submarine propeller*.wav", 8.0, 0.2, 1.2)
R["naik"] = gelung("R23-05-Water*.wav", 8.0, 1.0, 2.0)
R["air_kuras"] = gelung("R13-57-Heavy*.wav", 8.0, 0.5, 1.5)
R["uap"] = gelung("WATRStm_Steam or air*.wav", 6.0, 2.0)
R["motor"] = gelung("MACHInd_Generator*.wav", 6.0, 3.0)
R["pompa"] = gelung("R16-26-Water*.wav", 7.2, 9.0, 1.0)


def latar(*lapis):
    """lapis = (pola, mulai, penguatan, lowpass)"""
    def f(nama, i, r):
        out = 0
        for pola, mulai, g, potong in lapis:
            y = ulang(pola, 48.0, mulai, 4.0)
            y = saring(y, lp(potong, 2), True)
            out = out + g * rms1(y)
        return stereo(out, 0.023)
    return f


R["latar_mesin"] = latar(("MACHInd_Generator*.wav", 0, 1.0, 5000), ("*Scdsc*.mp3" if False else "Sdsc01*.mp3", 3, 0.35, 8000))
R["latar_hanggar"] = latar(("MACHHvac*.wav", 0, 0.7, 3000), ("Sdsc01*.mp3", 10, 0.6, 8000))
R["latar_bengkel"] = latar(("MACHInd_Generator*.wav", 5, 0.45, 900), ("MACHHvac*.wav", 8, 0.6, 2500))
R["latar_aman"] = latar(("BOATSub_Submarine control room*.wav", 2, 1.0, 3500))
R["latar_karantina"] = latar(("Sdsc01*.mp3", 0, 1.0, 7000), ("R23-05-Water*.wav", 1, 0.3, 700))
R["latar_hunian"] = latar(("Sdsc01*.mp3", 20, 1.0, 2500), ("MACHHvac*.wav", 3, 0.3, 600))
R["latar_dok"] = latar(("R23-05-Water*.wav", 2, 0.8, 2500), ("BOATMisc-CREAKS_Boat creaking_CS*.wav", 0, 0.5, 4000), ("Sdsc01*.mp3", 30, 0.5, 6000))

# barang
def barang(*susunan):
    """susunan = (pola, mulai, penguatan, nada)"""
    def f(nama, i, r):
        d = B.DAFTAR[nama]
        lapis = []
        for k, (pola, t, g, fn) in enumerate(susunan):
            ev = kejadian(pola, -30, 0.2)
            p, x, _ = ev[(i + k) % len(ev)]; catat(p)
            lapis.append((nada(x, fn), t, g))
        dur = {"ambil": 0.55, "perban": 1.9}.get(nama, 1.2)
        x = campur(dur, *lapis)
        return stereo(x, 0.006) if d["stereo"] else x
    return f


R["ambil"] = barang(("cloth*.ogg", 0, 0.8, 1.0), ("metalClick.ogg", 0.12, 0.6, 1.0))
R["ambil_peluru"] = barang(("BLLTShel_Loading*.wav", 0, 1.0, 1.0), ("handleCoins*.ogg", 0.3, 0.35, 0.8))
R["ambil_obat"] = barang(("cloth*.ogg", 0, 0.7, 1.0), ("handleSmallLeather*.ogg", 0.2, 1.0, 1.0), ("metalLatch.ogg", 0.6, 0.45, 1.3))
R["ambil_kunci"] = barang(("keys_0*.ogg", 0, 1.0, 1.0), ("keys_0*.ogg", 0.3, 0.7, 1.05))
R["ambil_dokumen"] = barang(("bookFlip*.ogg", 0, 1.0, 1.0), ("bookPlace*.ogg", 0.5, 0.7, 1.0))
R["ambil_pita"] = barang(("switch_0*.ogg", 0, 0.8, 1.0), ("handleSmallLeather*.ogg", 0.15, 0.8, 1.0), ("metalClick.ogg", 0.55, 0.5, 0.9))
R["ambil_senjata"] = barang(("drawKnife*.ogg", 0, 0.45, 0.8), ("D_13.wav", 0.25, 1.0, 1.0), ("D_5.wav", 0.55, 0.9, 1.0))
R["perban"] = barang(("cloth*.ogg", 0, 1.0, 0.8), ("cloth*.ogg", 0.55, 0.9, 0.9), ("clothBelt*.ogg", 1.1, 0.7, 1.0))

# makhluk: rekaman hewan (laut & reptil air) berlapis lendir/gelembung
ALIGATOR = "CREADino_Large alligator growls*.wav"
DESIS = "CREADino_Large alligator hiss*.wav"
BUAYA = "nri-AlligatorEVER1.mp3"
SINGA = "ANMLWcat_Lion*.wav"
GERAM_DALAM = "CREAMnstr_Deep*.wav"
JERIT = "CREAMnstr_Half*.wav"
ANJING_LAUT = "ANMLAqua_Seal call*.wav"
ANJING_PELABUHAN = "Phvi-roar*.wav"
BABI = "R01-40-Pigs*.wav"
BABI_JERIT = "R01-69-Long*.wav"
WALRUS = "PointLayWalrus*.mp3"
WALRUS_KAWAN = "Large_20walrus*.mp3"

# jenis: (nada dasar, {suara: [sumber]}, lapisan basah, penguatan lapisan)
JENIS = {
    "anakan":       (1.45, [ANJING_LAUT, BABI], [BABI_JERIT, BABI], "bug_*.ogg", 0.35),
    "awak":         (0.9, [WALRUS, BABI], [ANJING_LAUT, BABI_JERIT], "slime_0*.ogg", 0.4),
    "perayap":      (1.25, [DESIS, BUAYA], [DESIS, JERIT], "bug_*.ogg", 0.45),
    "pendengar":    (1.0, [ANJING_PELABUHAN, ANJING_LAUT], [ANJING_LAUT, ANJING_PELABUHAN], "bubble_0*.ogg", 0.3),
    "pemburu":      (0.85, [SINGA, ALIGATOR], [SINGA, JERIT], "slime_1*.ogg", 0.3),
    "penghantam":   (0.7, [GERAM_DALAM, WALRUS_KAWAN], [GERAM_DALAM, ALIGATOR], "bubble_0*.ogg", 0.35),
    "penyelam":     (0.95, [WALRUS, ANJING_PELABUHAN], [WALRUS_KAWAN, ALIGATOR], "bubble_0*.ogg", 0.5),
    "selam_berat":  (0.62, [WALRUS_KAWAN, BUAYA], [ALIGATOR, GERAM_DALAM], "bubble_0*.ogg", 0.55),
    "induk":        (0.6, [GERAM_DALAM, BUAYA], [JERIT, GERAM_DALAM], "slime_0*.ogg", 0.45),
}


def potongan_hewan(pola, d, k):
    """potongan sepanjang <= d detik mulai dari hentakan ke-k yang cukup keras"""
    p, x = muat(pola)[0]; catat(p)
    e = selubung(x); ambang = e.max() * 0.22
    awal = [j for j in range(len(e) - 5) if e[j] > ambang and (j == 0 or e[j - 1] <= ambang)]
    pisah = []
    for j in awal:
        if not pisah or j - pisah[-1] > max(30, d * 70): pisah.append(j)
    if not pisah: pisah = [int(np.argmax(e))]
    j = pisah[k % len(pisah)]
    s = x[max(0, j * 480 - N(0.01)):j * 480 + N(d)].copy()
    return s


def suara_makhluk(nama, i, r):
    jenis, apa = nama.rsplit("_", 1)
    dasar, tenang, garang, basah, gb = JENIS[jenis]
    dur, _ = waktu_asli(nama, B.DAFTAR[nama]["varian"], i)
    fn = dasar * {"diam": 0.95, "lihat": 1.0, "serang": 1.08, "sakit": 1.2, "mati": 0.8}[apa] * (1 + 0.05 * (i - 1.5) / 1.5)
    sumber = tenang if apa == "diam" else garang
    a = potongan_hewan(sumber[0], dur * fn, i + {"diam": 0, "lihat": 1, "serang": 2, "sakit": 3, "mati": 4}[apa])
    b = potongan_hewan(sumber[1], dur * fn * 0.9, i + 2)
    c = pilih(kejadian(basah), i, 4)
    x = campur(dur, (pangkas(nada(a, fn), dur), 0, 1.0), (pangkas(nada(b, fn * 0.93), dur * 0.9), dur * 0.06, 0.6), (nada(c, min(1.1, dasar)), dur * 0.12, gb * (3.5 if apa == "diam" else 1.0)))
    if apa == "mati": x *= np.linspace(1, 0.35, len(x))
    if apa in ("serang", "sakit"): x = jenuh(norm(x), 1.6)
    return pangkas(x, dur, 0.3)


def kaki_makhluk(nama, i, r):
    jenis = nama.rsplit("_", 1)[0]
    dur, _ = waktu_asli(nama, B.DAFTAR[nama]["varian"], i)
    berat = {"anakan": 1.6, "perayap": 1.35, "pendengar": 1.1, "awak": 1.0, "penyelam": 0.9, "pemburu": 0.85, "selam_berat": 0.65, "penghantam": 0.55, "induk": 0.45}[jenis]
    dentam = "impactSoft_heavy_*.ogg" if berat < 1 else "impactSoft_medium_*.ogg"
    x = campur(dur, (nada(pilih(kejadian(dentam), i, 5), min(1.3, berat)), 0, 1.0), (nada(pilih(kejadian("slime_[01]*.ogg"), i + 3, 5), min(1.4, berat)), 0.015, 0.55),
               (nada(pilih(kejadian("sfx100v2_footstep_wet_0*.ogg"), i), min(1.3, berat)), 0.0, 0.5))
    return pangkas(x, dur, 0.4)


for j in JENIS:
    for apa in ("diam", "lihat", "serang", "sakit", "mati"):
        R[j + "_" + apa] = suara_makhluk
    R[j + "_langkah"] = kaki_makhluk


# ------------------------------------------------------------------ bangun
def bangun(nama, i):
    global _kini
    d = B.DAFTAR[nama]
    _kini = nama if d["varian"] == 1 else "%s_%d" % (nama, i + 1)
    x = R[nama](nama, i, np.random.default_rng(zlib.crc32(_kini.encode())))
    if d["stereo"] and x.ndim == 1: x = stereo(x)
    if not d["stereo"] and x.ndim == 2: x = x.mean(1)
    sasar, puncak_, mutu = B.KELAS[d["kelas"]]
    if not d["loop"]:
        m = min(N(0.09), len(x) // 3); k = np.linspace(1, 0, m) ** 2
        x = x.copy(); x[-m:] *= k if x.ndim == 1 else k[:, None]
    x = rampung(x, sasar, puncak_, d["loop"])
    assert np.all(np.isfinite(x)) and np.max(np.abs(x)) > 0.02, "senyap atau tidak hingga"
    jalur = os.path.join(B.KELUAR, _kini + ".ogg")
    for _ in range(4):
        B.tulis(jalur, x, mutu)
        p = np.max(np.abs(B.baca(jalur)))
        if p <= db(-1.1): break
        x = pembatas(x, np.max(np.abs(x)) * db(-1.2) / p)


if __name__ == "__main__":
    pola = sys.argv[1:] or ["*"]
    gagal = n = 0
    for nama in sorted(R):
        if nama not in B.DAFTAR or not any(fnmatch.fnmatch(nama, p) for p in pola): continue
        for i in range(B.DAFTAR[nama]["varian"]):
            try:
                bangun(nama, i); n += 1
            except Exception as e:
                gagal += 1; print("GAGAL", nama, i, type(e).__name__, e)
    tsv = os.path.join(HERE, "rekaman_sumber.tsv")
    lama = {}
    if os.path.exists(tsv):
        lama = dict(l.rstrip("\n").split("\t", 1) for l in open(tsv, encoding="utf-8") if "\t" in l)
    lama.update({k: "; ".join(sorted(v)) for k, v in dipakai.items()})
    open(tsv, "w", encoding="utf-8", newline="\n").write("".join("%s\t%s\n" % kv for kv in sorted(lama.items())))
    print("%d berkas dari rekaman, gagal %d; nama sintesis tersisa %d" % (n, gagal, len(set(B.DAFTAR) - set(R))))
    sys.exit(1 if gagal else 0)
