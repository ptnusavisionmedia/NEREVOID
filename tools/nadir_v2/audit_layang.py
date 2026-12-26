"""Benda melayang di peta kampanye V3 seperti yang dimainkan (lihat audit_layang.gd). Tiap mesh dipecah menjadi pulau (bagian yang
segitiganya bersambung), lalu pulau dirambatkan dari bangunan: yang tidak tersentuh dalam jarak BATAS berarti melayang.
Di dalam satu model (modul atau bahan panggang yang sama) celah sampai BATAS_MODUL diterima: itu tebal bahan, bukan pemasangan.
Juga: ambang pintu yang terhalang benda tetap, dan sinar dari tinggi mata yang lolos ke luar bangunan (dinding/plafon bolong).
pakai: python audit_layang.py <dump tanpa ekstensi> [batas meter=0.01] [rinci]     keluar 1 bila ada yang melayang"""
import json, os, re, sys, time
from multiprocessing import Pool
import numpy as np

sys.stdout.reconfigure(encoding='utf-8')
B = sys.argv[1]
BATAS = float(sys.argv[2]) if len(sys.argv) > 2 else .01
BATAS_MODUL = max(BATAS, .015)
RINCI = "rinci" in sys.argv
ABAI_BAHAN = ("decal", "stain", "streak", "dirt", "crack", "peel", "rustpatch", "bubble", "water", "water_surf", "nv2_air", "nv2_uap", "air_kolam", "sea", "pipa_tetes")
ABAI_NAMA = ("Bolha", "K3_AIR", "Sweep", "Uap", "Partikel")


def sudut_unik(v):
    """nomor titik sesudah titik berjarak < 0,2 mm disatukan"""
    k = np.round(v / 2e-4).astype(np.int64)
    k -= k.min(0)
    m = k.max(0) + 1
    _, inv = np.unique(k[:, 0] * m[1] * m[2] + k[:, 1] * m[2] + k[:, 2], return_inverse=True)
    return inv.reshape(-1)


def pulau(t):
    """nomor pulau tiap segitiga"""
    n = len(t)
    if n <= 12:
        return np.zeros(n, int)
    s = sudut_unik(t.reshape(-1, 3)).reshape(-1, 3)
    lab = np.arange(s.max() + 1)
    while True:                                          # sebar label terkecil + lompat penunjuk
        kecil = lab[s].min(1)
        baru = lab.copy()
        for i in range(3):
            np.minimum.at(baru, s[:, i], kecil)
        for i in range(3):
            np.minimum.at(baru, lab[s[:, i]], kecil)
        while True:
            l2 = baru[baru]
            if (l2 == baru).all():
                break
            baru = l2
        if (baru == lab).all():
            break
        lab = baru
    _, awal, inv = np.unique(lab[s[:, 0]], return_index=True, return_inverse=True)
    return awal[inv.reshape(-1)]                         # nomor = segitiga pertamanya: urutan pulau sama untuk benda sejenis


def titik_segitiga(p, t):
    """jarak titik p[i] ke segitiga t[i]"""
    a, ab, ac = t[:, 0], t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    n = np.cross(ab, ac)
    nn = np.einsum("ij,ij->i", n, n)
    ok = nn > 1e-18
    nn = np.where(ok, nn, 1)
    q = p - a
    w = np.einsum("ij,ij->i", np.cross(ab, q), n) / nn
    v = np.einsum("ij,ij->i", np.cross(q, ac), n) / nn
    d = np.where(ok & (v >= 0) & (w >= 0) & (v + w <= 1), np.abs(np.einsum("ij,ij->i", q, n)) / np.sqrt(nn), np.inf)
    for i, j in ((0, 1), (1, 2), (2, 0)):
        e, r = t[:, j] - t[:, i], p - t[:, i]
        k = np.clip(np.einsum("ij,ij->i", r, e) / np.maximum(np.einsum("ij,ij->i", e, e), 1e-14), 0, 1)
        d = np.minimum(d, np.linalg.norm(r - k[:, None] * e, axis=1))
    return d


def ruas_ruas(p1, q1, p2, q2):
    d1, d2, r = q1 - p1, q2 - p2, p1 - p2
    dot = lambda x, y: np.einsum("ij,ij->i", x, y)
    a, e, f = np.maximum(dot(d1, d1), 1e-14), np.maximum(dot(d2, d2), 1e-14), dot(d2, r)
    c, b = dot(d1, r), dot(d1, d2)
    den = a * e - b * b
    s = np.where(den > 1e-14, np.clip((b * f - c * e) / np.where(den > 1e-14, den, 1), 0, 1), 0)
    t = (b * s + f) / e
    s = np.where(t < 0, np.clip(-c / a, 0, 1), np.where(t > 1, np.clip((b - c) / a, 0, 1), s))
    t = np.clip(t, 0, 1)
    return np.linalg.norm(p1 + s[:, None] * d1 - p2 - t[:, None] * d2, axis=1)


def tembus(p, q, t):
    """ruas p-q memotong segitiga t"""
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    a, b = np.einsum("ij,ij->i", p - t[:, 0], n), np.einsum("ij,ij->i", q - t[:, 0], n)
    ok = (a * b <= 0) & (np.abs(a - b) > 1e-14)
    x = p + (a / np.where(ok, a - b, 1))[:, None] * (q - p)
    s = [np.einsum("ij,ij->i", np.cross(t[:, j] - t[:, i], x - t[:, i]), n) for i, j in ((0, 1), (1, 2), (2, 0))]
    return ok & (s[0] >= 0) & (s[1] >= 0) & (s[2] >= 0)


def jarak(ta, tc, batas):
    """jarak terkecil dua kumpulan segitiga, berhenti begitu <= batas; inf bila lebih dari batas"""
    la, ha, lc, hc = ta.min(1) - batas, ta.max(1) + batas, tc.min(1), tc.max(1)
    lo, hi = np.maximum(la.min(0), lc.min(0)), np.minimum(ha.max(0), hc.max(0))
    if (lo > hi).any():
        return np.inf
    a = np.nonzero(((la <= hi) & (ha >= lo)).all(1))[0]
    c = np.nonzero(((lc <= hi) & (hc >= lo)).all(1))[0]
    if not len(a) or not len(c):
        return np.inf
    best = np.inf
    langkah = max(1, 400000 // len(c))
    for i in range(0, len(a), langkah):
        ai = a[i:i + langkah]
        m = np.ones((len(ai), len(c)), bool)
        for k in range(3):
            m &= (la[ai, k][:, None] <= hc[c, k]) & (ha[ai, k][:, None] >= lc[c, k])
        x, y = np.nonzero(m)
        for j in range(0, len(x), 20000):
            A, C = ta[ai[x[j:j + 20000]]], tc[c[y[j:j + 20000]]]
            for u in range(3):
                v = (u + 1) % 3
                if tembus(A[:, u], A[:, v], C).any() or tembus(C[:, u], C[:, v], A).any():
                    return 0.0
            for u in range(3):
                best = min(best, titik_segitiga(A[:, u], C).min(), titik_segitiga(C[:, u], A).min())
            if best > batas:
                for u in range(3):
                    for v in range(3):
                        best = min(best, ruas_ruas(A[:, u], A[:, (u + 1) % 3], C[:, v], C[:, (v + 1) % 3]).min())
            if best <= batas:
                return best
    return best if best <= batas else np.inf


def pasangan(lo, hi, batas):
    """semua pasangan pulau yang kotaknya bertumpuk (sapuan sepanjang sumbu x)"""
    ur = np.argsort(lo[:, 0])
    L, H = lo[ur] - batas, hi[ur]
    ujung = np.searchsorted(L[:, 0], H[:, 0], side="right")
    I, K = [], []
    for i in range(len(ur)):
        j = i + 1 + np.nonzero(((L[i + 1:ujung[i], 1:] <= H[i, 1:]) & (H[i + 1:ujung[i], 1:] >= L[i, 1:])).all(1))[0]
        if len(j):
            I.append(np.full(len(j), i)); K.append(j)
    return ur[np.concatenate(I)], ur[np.concatenate(K)]


def _buka(b):
    global _P, _O
    _P, _O = np.load(b + ".t.npy", mmap_mode="r"), np.load(b + ".o.npy")


def _uji(p):
    return jarak(np.array(_P[_O[p[0]]:_O[p[0] + 1]]), np.array(_P[_O[p[1]]:_O[p[1] + 1]]), p[2]) <= p[2]


def ambang(T, info, st, lo, hi, J):
    """benda tetap di dalam lubang pintu (lebar - 60 cm, tanpa daun, palang, karang yang memang menutup pintu, dan tangga, tinggi 0,15..2,0 m, 50 cm di kedua sisi)"""
    keluar = []
    for nm, bid, c, g, y, w, h in J.get("bukaan", []):
        a = np.array([g - .5, y + .15, c - w / 2 + .3]) if bid == "x" else np.array([c - w / 2 + .3, y + .15, g - .5])
        b = np.array([g + .5, y + min(2.0, h - .1), c + w / 2 - .3]) if bid == "x" else np.array([c + w / 2 - .3, y + min(2.0, h - .1), g + .5])
        for i in np.nonzero(((lo < b) & (hi > a)).all(1))[0]:
            t = T[i]
            j, bh = J["benda"][info[i]][:2]
            if "/daun/" in j or bh in ("i_k3_palang", "i_k3_karang") or j.rsplit("/", 1)[-1].startswith(("Degrau", "Longarina")):
                continue
            if st[i] == "" and ((t.min(1) < b) & (t.max(1) > a)).all(1).any():
                keluar.append((nm, J["benda"][info[i]][0].split("/", 2)[-1], np.maximum(lo[i], a), np.minimum(hi[i], b)))
    return keluar


if __name__ == "__main__":
    t0 = time.time()
    P = np.fromfile(B + ".bin", np.float32).reshape(-1, 3).astype(np.float64)
    J = json.load(open(B + ".json", encoding="utf8"))
    R = {k: np.array(v) for k, v in J["ruang"].items()}
    T, info = [], []
    for im, (jalur, bahan, modul, keadaan, asal, a, b, bening) in enumerate(J["benda"]):
        nama = jalur.rsplit("/", 1)[-1]
        if b - a < 3 or bahan in ABAI_BAHAN or nama.startswith(ABAI_NAMA) or "/Exterior" in jalur or "/Eksterior" in jalur:
            continue
        t = P[a:b].reshape(-1, 3, 3)
        lb = pulau(t)
        ur = np.argsort(lb, kind="stable")
        for bag in np.split(ur, np.nonzero(np.diff(lb[ur]))[0] + 1):
            T.append(t[bag])
            info.append(im)
    n = len(T)
    lo = np.array([t.min((0, 1)) for t in T]); hi = np.array([t.max((0, 1)) for t in T])
    st = np.array([J["benda"][i][3] for i in info], object)
    ruang = np.full(n, "", object)
    c = (lo + hi) / 2
    for k, r in R.items():
        ruang[((c >= r[:3] - .35) & (c <= r[3:] + .35)).all(1)] = k
    print("mesh %d, pulau %d (%.0f dtk)" % (len(set(info)), n, time.time() - t0), flush=True)
    induk = np.arange(n)
    # model = modul atau bahan panggang (p_, p3_, i_): sesudah Batch menggabung mesh hanya bahan yang tersisa
    model = np.array([(J["benda"][i][1] if re.match(r"p\d?_|i_", J["benda"][i][1]) else J["benda"][i][2]) or "" for i in info], object)

    def cari(x):
        while induk[x] != x:
            induk[x] = induk[induk[x]]
            x = induk[x]
        return x

    # bangunan (dinding, lantai, plafon yang memuat bidang batas ruang) = satu kelompok sejak awal
    ukur = np.sort(hi - lo, axis=1)
    akar = -1
    for i in np.nonzero((ukur[:, 1] > 2.0) & (ruang != "") & (st == ""))[0]:
        r = R[ruang[i]]
        if min(abs(lo[i] - r[:3]).min(), abs(hi[i] - r[:3]).min(), abs(lo[i] - r[3:]).min(), abs(hi[i] - r[3:]).min()) < .02:
            if akar < 0:
                akar = i
            induk[cari(i)] = cari(akar)
    # kapal: isi kabin, kabel dan tulisan di dalam lambung satu benda dengan lambungnya
    q = [i for i in range(n) if "/sub_mini/" in J["benda"][info[i]][0]]
    for i in q[1:]:
        induk[cari(i)] = cari(q[0])
    # pasangan yang paling mungkin bersentuhan diuji dulu; sisanya gugur begitu sudah sekelompok
    I, K = pasangan(lo, hi, BATAS_MODUL)
    batas_p = np.where((model[I] == model[K]) & (model[I] != ""), BATAS_MODUL, BATAS)
    dekat = (np.maximum(lo[I], lo[K]) - np.minimum(hi[I], hi[K])).max(1) <= batas_p
    I, K, batas_p = I[dekat], K[dekat], batas_p[dekat]
    tumpuk = np.clip(np.minimum(hi[I], hi[K]) - np.maximum(lo[I], lo[K]), 0, None).sum(1) / np.minimum(ukur[I].sum(1), ukur[K].sum(1)).clip(.01)
    ur = np.argsort(-tumpuk, kind="stable")
    I, K, batas_p = I[ur], K[ur], batas_p[ur]
    print("pasangan %d (%.0f dtk)" % (len(I), time.time() - t0), flush=True)
    np.save(B + ".t.npy", np.concatenate(T).astype(np.float64)); np.save(B + ".o.npy", np.cumsum([0] + [len(t) for t in T]))
    pool = Pool(3, _buka, (B,))
    # kunci cetakan: benda sejenis (modul yang sama) bersentuhan di tempat yang sama, cukup diuji sekali
    modul = np.array([J["benda"][i][2] or "" for i in info], object)
    dasar = {im: re.sub(r"\d*__", "__", J["benda"][im][0].rsplit("/", 1)[-1]) + ":%d" % (J["benda"][im][6] - J["benda"][im][5]) for im in set(info)}
    urut, no = [], 0
    for i in range(n):
        no = no + 1 if i and info[i] == info[i - 1] else 0
        urut.append((dasar[info[i]], no))
    sama = np.nonzero(st[I] == st[K])[0]                 # benda tetap dengan benda tetap, keadaan dengan keadaan yang sama
    ingat, jatah = {}, 1
    while True:
        kel = np.array([cari(i) for i in range(n)])
        a, b = np.minimum(kel[I[sama]], kel[K[sama]]), np.maximum(kel[I[sama]], kel[K[sama]])
        beda = a != b
        sama, a, b = sama[beda], a[beda], b[beda]
        if not len(sama):
            break
        ke = np.sort(np.unique(a * n + b, return_index=True)[1])      # pasangan terbaik tiap dua kelompok,
        pilih = np.zeros(len(ke), bool)                               # paling banyak `jatah` untuk tiap kelompok
        for q in (a[ke], b[ke]):
            ur = np.argsort(q, kind="stable")
            awal = np.r_[0, np.nonzero(np.diff(q[ur]))[0] + 1]
            pilih[ur[np.arange(len(ur)) - np.repeat(awal, np.diff(np.r_[awal, len(ur)])) < jatah]] = True
        ke, jatah = ke[pilih], jatah * 2
        kunci = [((modul[i].split("@")[0], urut[i], urut[k]) if modul[i] and modul[i] == modul[k] else (i, k)) for i, k in zip(I[sama[ke]], K[sama[ke]])]
        baru = {}
        for q, i, k, bt in zip(kunci, I[sama[ke]], K[sama[ke]], batas_p[sama[ke]]):
            if q not in ingat and q not in baru:
                baru[q] = (i, k, bt)
        ingat.update(zip(baru, pool.map(_uji, baru.values(), 200)))
        for q, x in zip(kunci, sama[ke]):
            if ingat[q]:
                induk[cari(I[x])] = cari(K[x])
        sama = np.delete(sama, ke)
        if RINCI:
            print("  putaran: %d uji, sisa %d (%.0f dtk)" % (len(baru), len(sama), time.time() - t0), flush=True)
    pool.terminate(); pool.join()
    for x in (".t.npy", ".o.npy"):
        os.remove(B + x)
    print("disatukan (%.0f dtk)" % (time.time() - t0), flush=True)
    # bagian yang bisa hilang boleh bertumpu pada benda tetap, tidak sebaliknya
    kel = np.array([cari(i) for i in range(n)])
    aman = {cari(akar)}
    lepas = []
    for x in np.nonzero(((st[I] == "") != (st[K] == "")))[0]:
        a, b = (I[x], K[x]) if st[I[x]] else (K[x], I[x])
        if kel[a] not in aman and kel[b] in aman and jarak(T[a], T[b], batas_p[x]) <= batas_p[x]:
            aman.add(kel[a])
    sambung = np.isin(kel, list(aman))
    print("tersambung %d dari %d pulau (%.0f dtk)" % (sambung.sum(), n, time.time() - t0), flush=True)
    hasil = []
    for g in [np.nonzero(kel == k)[0] for k in np.unique(kel[~sambung & (ruang != "")])]:
        a, b = lo[g].min(0), hi[g].max(0)
        celah = np.inf
        for batas in (.05, .5):                          # jarak ke benda tersambung terdekat
            for i in g[np.argsort(-ukur[g, 2])[:6]]:
                for j in np.nonzero(sambung & ((lo <= hi[i] + batas) & (hi >= lo[i] - batas)).all(1))[0]:
                    if batas < .1 or len(T[j]) < 4000:
                        celah = min(celah, jarak(T[i], T[j], batas))
            if celah < np.inf:
                break
        nm = sorted({"%s[%s]%s%s" % (J["benda"][info[i]][0].split("/", 2)[-1], J["benda"][info[i]][1], " " + J["benda"][info[i]][2] if J["benda"][info[i]][2] else "", " <" + st[i] + ">" if st[i] else "") for i in g})
        hasil.append((ruang[g[0]] or "?", celah, a, b, nm, len(g)))
    hasil.sort(key=lambda h: (h[0], h[4][0]))
    for r, celah, a, b, nm, jml in hasil:
        print("  %-4s celah %s  pusat (%.2f, %.2f, %.2f) ukuran %.2f x %.2f x %.2f  %d pulau: %s" % (r, "%5.1f cm" % (celah * 100) if celah < 9 else "> 50 cm",
              *((a + b) / 2), *(b - a), jml, "; ".join(nm if RINCI else nm[:3])))
    print("RINGKASAN benda melayang: %d kelompok dari %d pulau, batas %.0f mm: %s" % (len(hasil), n, BATAS * 1000, "GAGAL" if hasil else "LULUS"), flush=True)
    halang = ambang(T, info, st, lo, hi, J)
    for nm, j, a, b in halang:
        print("  ambang %-10s x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f  %s" % (nm, a[0], b[0], a[1], b[1], a[2], b[2], j))
    print("RINGKASAN ambang pintu: %d benda menghalangi %d bukaan: %s" % (len(halang), len(J.get("bukaan", [])), "GAGAL" if halang else "LULUS"), flush=True)
    lubang = J.get("lolos", [])                          # dihitung audit_layang.gd (TriangleMesh)
    for k, jml, o, d in lubang:
        print("  %-4s %d sinar lolos dari (%.1f, %.1f, %.1f), arah %s" % (k, jml, *o, "; ".join("%.2f,%.2f,%.2f" % tuple(x) for x in d)))
    print("RINGKASAN dinding bolong: %d titik pandang (%.0f dtk): %s" % (len(lubang), time.time() - t0, "GAGAL" if lubang else "LULUS"))
    sys.exit(1 if hasil or halang or lubang else 0)
