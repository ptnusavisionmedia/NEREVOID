"""Ukur dan periksa semua berkas suara; keluar 1 bila ada pelanggaran.
pakai: python tools/suara/periksa_suara.py [pola ...] [--lembar]      --lembar: spektrogram ke ASSET/SUARA/lembar_*.png"""
import sys, os
sys.dont_write_bytecode = True
os.environ.setdefault("OPENBLAS_NUM_THREADS", "2")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fnmatch
from multiprocessing.pool import ThreadPool
from buat_suara import KELUAR, KELAS, DAFTAR, baca
from dsp import *

LEMBAR = os.path.normpath(os.path.join(KELUAR, "..", "..", "..", "..", "ASSET", "SUARA"))
NADA_BOLEH = {"bip", "tetes", "alarm", "tujuan_baru", "simpan", "bab_baru", "bunuh", "detak_jantung", "detak", "dengung", "latar_aman", "akhir", "drone", "lift_tiba"}
BATAS_MB = 15.0


def spektro(m, nfft=1024, hop=256):
    if len(m) < nfft: m = np.pad(m, (0, nfft - len(m)))
    k = (len(m) - nfft) // hop + 1
    ix = np.arange(nfft)[None] + hop * np.arange(k)[:, None]
    return np.abs(np.fft.rfft(m[ix] * np.hanning(nfft), axis=1)) ** 2


def ukur(b):
    nama = b[:-4]; dasar = nama if nama in DAFTAR else nama.rsplit("_", 1)[0]
    d = DAFTAR[dasar]; x = baca(os.path.join(KELUAR, b)); m = x if x.ndim == 1 else x.mean(1)
    a = np.abs(x) if x.ndim == 1 else np.abs(x).max(1); n = len(a); s = []
    u = dict(nama=nama, dasar=dasar, dur=n / SR, kan=1 if x.ndim == 1 else 2, puncak=20 * np.log10(a.max() + 1e-9), rms=20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9),
             dc=float(np.max(np.abs(np.mean(x, 0)))), keras=keras(x, 3.0 if d["loop"] else 0.2), x=m, loop=d["loop"])
    S = spektro(m); f = np.fft.rfftfreq(1024, 1 / SR); P = S.sum(0) + 1e-15
    u["sentroid"] = float((P * f).sum() / P.sum())
    u["datar"] = float(np.exp(np.mean(np.log(P[4:340]))) / np.mean(P[4:340]))                      # 1 = derau putih
    F = np.abs(np.fft.rfft(m * np.hanning(n))) ** 2; ff = np.fft.rfftfreq(n, 1 / SR); k = np.argmax(F)
    u["nada"] = float(F[(ff > ff[k] * 0.985 - 1) & (ff < ff[k] * 1.015 + 1)].sum() / F.sum())      # bagian energi satu puncak
    e = np.sqrt(np.convolve(m ** 2, np.ones(480) / 480, "same"))[::240]; u["gerak"] = float(np.std(e) / (np.mean(e) + 1e-9))
    pk = np.argmax(e); u["serang"] = pk * 5.0
    if u["puncak"] > -0.999: s.append("puncak %.2f dBFS" % u["puncak"])
    if u["dc"] > 0.003: s.append("DC %.4f" % u["dc"])
    if (u["kan"] == 2) != d["stereo"]: s.append("jumlah kanal salah")
    if u["puncak"] < -24: s.append("terlalu lirih")
    if u["nada"] > 0.55 and dasar not in NADA_BOLEH: s.append("mirip nada polos %.2f" % u["nada"])
    if u["datar"] > 0.72: s.append("mirip derau putih %.2f" % u["datar"])
    if d["loop"]:
        df = np.abs(np.diff(m)); j = abs(m[0] - m[-1]); t = np.quantile(df, 0.999)
        u["sambung"] = j / (t + 1e-9)             # musik: pukulan jatuh tepat di ketukan pertama, batas lebih longgar
        if u["sambung"] > (3 if d["kelas"] == "musik" else 1.5): s.append("klik di sambungan %.1fx" % u["sambung"])
        w = N(0.12); q = np.concatenate([m[-w:], m[:w]]); dd = np.abs(np.diff(q, 3)); tengah = dd[w - 120:w + 120].max(); lain = np.quantile(np.abs(np.diff(m, 3)), 0.9998)
        if tengah > 2.0 * lain + 1e-4: s.append("sentakan di sambungan %.1fx" % (tengah / lain))
        r = [np.sqrt(np.mean(z ** 2)) for z in (m[-w * 4:], m[:w * 4])]
        if abs(20 * np.log10(r[0] / r[1])) > (99 if d["kelas"] in ("musik", "napas", "jantung", "alarm") or dasar in ("latar_aman", "akhir") else 7): s.append("kenyaringan ujung berbeda %.1f dB" % (20 * np.log10(r[0] / r[1])))
        if d["kelas"] in ("latar", "musik") and not 38 <= u["dur"] <= 62: s.append("panjang latar %.1f" % u["dur"])
    else:
        if a[0] > 0.02 or a[-1] > 0.006: s.append("klik di ujung %.3f/%.3f" % (a[0], a[-1]))
        if np.max(a[-N(0.002):]) > 0.02 * a.max() + 0.002: s.append("ekor terpotong")
    u["salah"] = s
    return u


def lembar(data, berkas, kol=6):
    import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
    b = -(-len(data) // kol); fig, ax = plt.subplots(b * 2, kol, figsize=(kol * 3.1, b * 2.5), gridspec_kw={"height_ratios": [1, 2.4] * b}, squeeze=False)
    for q in ax.ravel(): q.axis("off")
    for i, u in enumerate(data):
        A, B = ax[i // kol * 2][i % kol], ax[i // kol * 2 + 1][i % kol]; m = u["x"]; n = len(m); c = 500; k = max(1, n // c); z = m[:n // k * k].reshape(-1, k)
        A.fill_between(range(len(z)), z.min(1), z.max(1), lw=0, color="#d8662f"); A.set_xlim(0, len(z)); A.set_ylim(-1, 1)
        A.set_title("%s  %.2fs  %.0fHz  n%.2f" % (u["nama"], u["dur"], u["sentroid"], u["nada"]), fontsize=7, pad=1)
        S = spektro(m, 2048, max(128, n // 500)); f = np.fft.rfftfreq(2048, 1 / SR); g = np.geomspace(35, 20000, 160)
        L = 10 * np.log10(np.stack([np.interp(g, f, s) for s in S], 1) + 1e-10); B.imshow(L, origin="lower", aspect="auto", cmap="magma", vmin=L.max() - 75, vmax=L.max())
        for h in (100, 1000, 10000): B.axhline(np.interp(h, g, range(160)), color="w", lw=0.25, alpha=0.6)
    fig.subplots_adjust(0.004, 0.004, 0.996, 0.985, 0.03, 0.12); fig.savefig(os.path.join(LEMBAR, berkas), dpi=95); plt.close(fig)


if __name__ == "__main__":
    arg = [a for a in sys.argv[1:] if not a.startswith("--")] or ["*"]
    ada = sorted(f for f in os.listdir(KELUAR) if f.endswith(".ogg"))
    sah = [n + ".ogg" if d["varian"] == 1 else "%s_%d.ogg" % (n, i + 1) for n, d in DAFTAR.items() for i in range(d["varian"])]
    salah = 0
    if arg == ["*"]:
        for f in sah:
            if f not in ada: print("GAGAL hilang", f); salah += 1
    pilih = [f for f in ada if f in sah and any(fnmatch.fnmatch(f[:-4], p) for p in arg)]
    with ThreadPool(4) as p: H_ = p.map(ukur, pilih)
    urut = {n: i for i, n in enumerate(DAFTAR)}; H_.sort(key=lambda u: (urut[u["dasar"]], u["nama"]))
    print("%-22s %6s %2s %6s %6s %6s %7s %5s %5s %5s" % ("nama", "dtk", "k", "puncak", "rms", "keras", "sentro", "nada", "datar", "gerak"))
    for u in H_:
        print("%-22s %6.2f %2d %6.1f %6.1f %6.1f %7.0f %5.2f %5.2f %5.2f %s" % (u["nama"], u["dur"], u["kan"], u["puncak"], u["rms"], u["keras"], u["sentroid"], u["nada"], u["datar"], u["gerak"], "GAGAL " + "; ".join(u["salah"]) if u["salah"] else ""))
        salah += len(u["salah"])
    # kenyaringan antar varian harus rapat
    kel = {}
    for u in H_: kel.setdefault(u["dasar"], []).append(u["keras"])
    for k, v in kel.items():
        if max(v) - min(v) > 3.0: print("GAGAL beda kenyaringan varian %s %.1f dB" % (k, max(v) - min(v))); salah += 1
    mb = sum(os.path.getsize(os.path.join(KELUAR, f)) for f in ada) / 1e6
    if mb > BATAS_MB: print("GAGAL ukuran", mb); salah += 1
    if "--lembar" in sys.argv:
        os.makedirs(LEMBAR, exist_ok=True); k = 30
        for i in range(0, len(H_), k): lembar(H_[i:i + k], "lembar_%02d.png" % (i // k + 1) if arg == ["*"] else "uji_%02d.png" % (i // k + 1))
    print("RINGKASAN periksa_suara: %d berkas, %d nama, %.2f MB, pelanggaran %d" % (len(H_), len(kel), mb, salah))
    sys.exit(1 if salah else 0)
