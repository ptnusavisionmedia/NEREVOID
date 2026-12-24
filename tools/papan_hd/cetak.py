"""Mencetak semua muka papan ke satu atlas: warna, cahaya, dan kekasaran + pola layar konsol.
python tools/papan_hd/cetak.py <catat_v1.json> <catat_v2.json> <bentuk.json> <folder keluaran> <Inter.ttf> <Mono.ttf> [foto_hanggar.jpg]"""
import json, math, re, sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ruang

C1, C2, BTK, OUT, INTER, MONO = sys.argv[1:7]
FOTO = sys.argv[7] if len(sys.argv) > 7 else ""
SS = 2                                       # gambar dua kali ukuran lalu dikecilkan
_f = {}


def F(px, w=700, mono=False):
    k = (max(6, int(px)), w, mono)
    if k not in _f:
        f = ImageFont.truetype(MONO if mono else INTER, k[0])
        if not mono:
            f.set_variation_by_axes([32 if k[0] > 40 else 14, w])
        _f[k] = f
    return _f[k]


# ------------------------------------------------------------------ huruf + lambang
LAMBANG = "▲▼◂▸▶→◎▣◯▭◍═•▾"


def panah(d, x, y, s, arah, c, batang=True):
    """panah penunjuk arah (berbatang) dalam kotak s x s berpusat (x, y)"""
    p = [(-.42, -.13), (.02, -.13), (.02, -.40), (.46, 0), (.02, .40), (.02, .13), (-.42, .13)] if batang else [(-.32, -.42), (.42, 0), (-.32, .42)]
    a = {"kanan": 0, "bawah": 90, "kiri": 180, "atas": 270}[arah] * math.pi / 180
    d.polygon([(x + s * (u * math.cos(a) - v * math.sin(a)), y + s * (u * math.sin(a) + v * math.cos(a))) for u, v in p], fill=c)


def lambang(d, ch, x, y, s, c):
    r = s * .42
    t = max(2, int(s * .10))
    if ch in "▲▼◂▸▾":
        panah(d, x, y, s, {"▲": "atas", "▼": "bawah", "▾": "bawah", "◂": "kiri", "▸": "kanan"}[ch], c)
    elif ch in "▶→":
        panah(d, x, y, s, "kanan", c, ch == "→")
    elif ch in "◯◎◍":
        d.ellipse((x - r, y - r, x + r, y + r), outline=c, width=t)
        if ch == "◎":
            for k in range(4):
                a = k * math.pi / 4 + .3
                d.line((x - r * math.cos(a), y - r * math.sin(a), x + r * math.cos(a), y + r * math.sin(a)), fill=c, width=max(1, t // 2))
            d.ellipse((x - r * .3, y - r * .3, x + r * .3, y + r * .3), fill=c)
        elif ch == "◍":
            d.rectangle((x - r * .62, y - r * .1, x + r * .62, y + r * .5), fill=c)
    elif ch == "▣":
        d.rectangle((x - r, y - r, x + r, y + r), outline=c, width=t)
        d.rectangle((x - r * .45, y - r * .45, x + r * .45, y + r * .45), fill=c)
    elif ch == "▭":
        d.rectangle((x - r * 1.1, y - r * .65, x + r * 1.1, y + r * .65), outline=c, width=t)
    elif ch == "═":
        for o in (-.2, .2):
            d.rectangle((x - s * .5, y + s * o - t / 2, x + s * .5, y + s * o + t / 2), fill=c)
    elif ch == "•":
        q = s * .11
        d.ellipse((x - q, y - q, x + q, y + q), fill=c)


def pecah(t):
    return [p for p in re.split("([" + LAMBANG + "])", t) if p != ""]


def lebar(t, px, w=700):
    f = F(px, w)
    return sum(px * (.5 if p == "•" else 1.0) if p in LAMBANG else f.getlength(p) for p in pecah(t))


def tulis(d, x, y, t, px, c, w=700, ank="m"):
    """tulisan satu baris; (x, y) = titik jangkar mendatar dan tengah huruf besar"""
    L = lebar(t, px, w)
    x -= {"l": 0, "m": L / 2, "r": L}[ank]
    f = F(px, w)
    for p in pecah(t):
        if p in LAMBANG:
            s = px * (.5 if p == "•" else 1.0)
            lambang(d, p, x + s / 2, y, px * .92, c)
            x += s
        else:
            d.text((x, y + px * .364), p, font=f, fill=c, anchor="ls")
            x += f.getlength(p)
    return L


def muat(baris, w, h, rapat=1.22, tebal=700, maks=1e9):
    px = min(h / (rapat * (len(baris) - 1) + .82), maks)
    m = max(lebar(b, 100, tebal) for b in baris) / 100
    return max(6, int(min(px, w / m)))


# ------------------------------------------------------------------ usang
rng = np.random.default_rng(7)


def fbm(n, okt, awal=4):
    a = np.zeros((n, n), np.float32)
    s = 0
    for o in range(okt):
        k = awal * 2 ** o
        g = rng.random((k, k)).astype(np.float32)
        q = n // k                                     # bungkus dua petak di semua sisi supaya tanpa sambungan
        im = Image.fromarray(np.pad(g, 2, mode="wrap")).resize((n + 4 * q, n + 4 * q), Image.BICUBIC)
        a += np.asarray(im)[2 * q:2 * q + n, 2 * q:2 * q + n] * .5 ** o
        s += .5 ** o
    a /= s
    return (a - a.min()) / (a.max() - a.min())


AWAN, BINTIK = fbm(1024, 6, 4), fbm(1024, 5, 32)
_g = Image.new("L", (1024, 1024), 0)
_d = ImageDraw.Draw(_g)
for _ in range(210):
    x, y, a, l = rng.random() * 1024, rng.random() * 1024, rng.normal(0, .5), rng.random() ** 2 * 170 + 8
    _d.line((x, y, x + l * math.cos(a), y + l * math.sin(a)), fill=int(60 + rng.random() * 150), width=1)
GORES = np.asarray(_g, np.float32) / 255


def usang(rgb, cahaya, kasar, kadar, ppm, dasar=(118, 122, 122)):
    """goresan, cat terkelupas di tepi, kotoran di bawah dan sudut; kembalikan (warna, cahaya, kasar)"""
    h, w = rgb.shape[:2]
    oy, ox = rng.integers(0, 1024, 2)
    iy, ix = (np.arange(h) + oy) % 1024, (np.arange(w) + ox) % 1024
    aw, bt, go = AWAN[np.ix_(iy, ix)], BINTIK[np.ix_(iy, ix)], GORES[np.ix_(iy, ix)]
    X, Y = np.arange(w)[None], np.arange(h)[:, None]
    tepi = np.minimum(np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y)) / ppm      # meter dari tepi
    kelupas = np.clip((bt + .55 * np.exp(-tepi / .012) - 1.05 + .10 * (kadar - 1)) * 14, 0, 1) * min(1, kadar)
    kotor = np.clip((aw - .42) * 1.5, 0, 1) * .34 * kadar + np.exp(-tepi / .02) * .25 * kadar + (Y / h) ** 3 * .16 * kadar
    g = go * .5 * kadar
    out = rgb * (1 - kotor[..., None] * np.array([.75, .82, .92]))
    out = out * (1 - g[..., None] * .5) + g[..., None] * .5 * 150
    out = out * (1 - kelupas[..., None]) + np.array(dasar, np.float32) * (.55 + .45 * aw[..., None]) * kelupas[..., None]
    cah = cahaya * (1 - np.clip(kelupas + g * .5 + kotor * .75, 0, 1))[..., None]
    kas = np.clip(kasar + kotor * .5 + g * .18 - .10 * kelupas, .05, 1)
    return out, cah, kas


# ------------------------------------------------------------------ kanvas satu muka
class K:
    def __init__(s, w, h, ppm):
        s.ppm = ppm
        s.W, s.H = max(8, round(w * ppm)), max(8, round(h * ppm))
        s.im = Image.new("RGB", (s.W * SS, s.H * SS))
        s.em = Image.new("RGB", (s.W * SS, s.H * SS))
        s.d, s.e = ImageDraw.Draw(s.im), ImageDraw.Draw(s.em)
        s.w, s.h = s.W * SS, s.H * SS

    def dua(s, f, *a, c, e=.0, **kw):
        """gambar yang sama ke warna dan cahaya (cahaya = warna x e)"""
        f(s.d, *a, c, **kw) if f in (tulis, panah) else None
        if e > 0:
            f(s.e, *a, tuple(int(v * e) for v in c), **kw)

    def teks(s, x, y, t, px, c, e=0.0, w=700, ank="m"):
        tulis(s.d, x, y, t, px, c, w, ank)
        if e > 0:
            tulis(s.e, x, y, t, px, tuple(int(v * e) for v in c), w, ank)

    def kotak(s, r, c=None, e=0.0, garis=None, t=1, bulat=0):
        s.d.rounded_rectangle(r, bulat, fill=c, outline=garis, width=t)
        q = c or garis
        if e > 0 and q:
            z = tuple(int(v * e) for v in q)
            s.e.rounded_rectangle(r, bulat, fill=z if c else None, outline=None if c else z, width=t)
        elif c:
            s.e.rounded_rectangle(r, bulat, fill=(0, 0, 0))

    def garis(s, p, c, t=1, e=0.0):
        s.d.line(p, fill=c, width=int(t), joint="curve")
        if e > 0:
            s.e.line(p, fill=tuple(int(v * e) for v in c), width=int(t), joint="curve")

    def bahaya(s, r, k, e=.12):
        """garis bahaya kuning-hitam miring di dalam kotak r, lebar garis k"""
        x0, y0, x1, y1 = map(int, r)
        a = Image.new("L", (max(1, x1 - x0), max(1, y1 - y0)), 0)
        da = ImageDraw.Draw(a)
        n = -a.height
        while n < a.width + k:
            da.polygon([(n, a.height), (n + a.height, 0), (n + a.height + k, 0), (n + k, a.height)], fill=255)
            n += 2 * k
        for im, c, b in ((s.im, (222, 164, 22), (20, 20, 20)), (s.em, (int(222 * e), int(164 * e), 3), (0, 0, 0))):
            im.paste(b, (x0, y0, x0 + a.width, y0 + a.height))
            im.paste(c, (x0, y0), a)

    def selesai(s, kasar, kadar, skala_cahaya=1.0, dasar=(118, 122, 122)):
        a = np.asarray(s.im.resize((s.W, s.H), Image.LANCZOS), np.float32)
        e = np.asarray(s.em.resize((s.W, s.H), Image.LANCZOS), np.float32) * skala_cahaya
        if np.isscalar(kasar):
            kasar = np.full((s.H, s.W), kasar, np.float32)
        return usang(a, e, kasar, kadar, s.ppm, dasar)


def rgb(hexa):
    return tuple(int(hexa[i:i + 2], 16) for i in (0, 2, 4))


def redup(c, k):
    return tuple(int(v * k) for v in c)


DEK = {"A": (150, 196, 234), "B": (242, 176, 74), "C": (112, 214, 190)}
GELAP = (25, 29, 33)
POSFOR = .30                                 # cat berpendar: tetap terbaca saat lampu mati, tidak menyilaukan


# ------------------------------------------------------------------ gaya papan
def segitiga_awas(s, x, y, r, c, latar):
    p = [(x, y - r), (x + r * .98, y + r * .74), (x - r * .98, y + r * .74)]
    s.d.polygon(p, fill=c); s.e.polygon(p, fill=redup(c, POSFOR))
    for d, l in ((s.d, latar), (s.e, (0, 0, 0))):
        d.polygon([(x - r * .12, y - r * .42), (x + r * .12, y - r * .42), (x + r * .06, y + r * .22), (x - r * .06, y + r * .22)], fill=l)
        d.ellipse((x - r * .1, y + r * .34, x + r * .1, y + r * .54), fill=l)


def pelat(t, w, h, col):
    s = K(w, h, min(max(118 / h, 240), 480))
    s.kotak((0, 0, s.w, s.h), GELAP)
    m = s.h * .09                                                          # tepi bebas (baut di sudut)
    br = [b.strip() for b in t.split("\n")]
    kode = re.match(r"^(A0\d\w?|B0\d\w?|C0\d\w?|AB|BC)$", br[0]) if len(br) == 2 else None
    satu = re.match(r"^([ABC]0\d\w?)  +(.+)$", br[0]) if len(br) == 1 else None
    awas = col[0] > 225 and col[1] < 130
    if kode or satu:
        k, nama = (br[0], br[1]) if kode else satu.groups()
        c = col if awas else DEK["A" if k == "AB" else ("B" if k == "BC" else k[0])]
        lb = lebar(k, s.h * .42, 800) + s.h * .36
        s.kotak((0, 0, lb, s.h), c, POSFOR)
        px = muat([k], lb * .78, s.h * .50, tebal=800)
        kecil = s.h > .3 * s.ppm * SS
        s.teks(lb / 2, s.h * (.46 if kecil else .5), k, px, (16, 18, 20), w=800)
        if kecil:
            s.teks(lb / 2, s.h * .83, {"AB": "TANGGA", "BC": "TANGGA"}.get(k, "DEK " + k[0]), s.h * .115, (16, 18, 20), w=700)
        x0 = lb + s.h * .26
        ruas, tg = s.w - x0 - s.h * .20, s.h * (.46 if kecil else .62)
        pilihan = [[nama]] + [[" ".join(nama.split()[:i]), " ".join(nama.split()[i:])] for i in range(1, len(nama.split()))]
        br = max(pilihan, key=lambda q: muat(q, ruas, tg if len(q) == 1 else s.h * (.54 if kecil else .74), 1.16))
        px = muat(br, ruas, tg if len(br) == 1 else s.h * (.54 if kecil else .74), 1.16)
        y = s.h * (.40 if kecil else .5)
        for i, b in enumerate(br):
            s.teks(x0, y + (i - (len(br) - 1) / 2) * px * 1.16, b, px, (232, 236, 236) if not awas else col, POSFOR, ank="l")
        if kecil:
            s.garis([(x0, s.h * .71), (s.w - s.h * .22, s.h * .71)], redup(c, .75), max(2, s.h * .012), POSFOR * .7)
            s.teks(x0, s.h * .82, "STASIUN NADIR", s.h * .095, redup((232, 236, 236), .72), POSFOR * .6, 500, "l")
        return s.selesai(.42, 1.0)
    if len(br) == 2 and len(br[1]) > 24:                                   # keterangan panjang dipecah per butir
        br = br[:1] + [b.strip() for b in re.split("   +", br[1])]
    x0, x1 = m * 1.6, s.w - m * 1.6
    if awas:
        b = min(s.h * .34, s.w * .07)
        s.bahaya((0, 0, b, s.h), s.h * .16)
        s.bahaya((s.w - b, 0, s.w, s.h), s.h * .16)
        x0, x1 = b + s.h * .14, s.w - b - s.h * .14
        if s.w > s.h * 4.2 or len(br) > 1:
            r = min(s.h * .30, s.w * .06)
            segitiga_awas(s, x0 + r, s.h * .52, r, (236, 176, 30), GELAP)
            x0 += r * 2 + s.h * .16
    else:
        s.kotak((m * .75, m * .75, s.w - m * .75, s.h - m * .75), garis=redup(col, .55), t=max(2, int(s.h * .014)), e=POSFOR * .5, bulat=int(s.h * .05))
    arah = {"▲": "atas", "▼": "bawah", "▾": "bawah", "◂": "kiri", "▸": "kanan"}
    if len(br) == 1 and not awas:
        b = br[0]
        for ujung in (0, -1):
            if len(b) > 2 and b[ujung] in arah and s.w > s.h * 2.6:
                q = s.h - m * 3
                bx = x0 + m * .1 if ujung == 0 else x1 - q
                s.kotak((bx, m * 1.5, bx + q, s.h - m * 1.5), col, POSFOR, bulat=int(s.h * .04))
                panah(s.d, bx + q / 2, s.h / 2, q * .8, arah[b[ujung]], GELAP)
                panah(s.e, bx + q / 2, s.h / 2, q * .8, arah[b[ujung]], (0, 0, 0))
                b = (b[1:] if ujung == 0 else b[:-1]).strip()
                if ujung == 0:
                    x0 = bx + q + s.h * .10
                else:
                    x1 = bx - s.h * .10
                break
        br = [re.sub("  +", "  ", b)]
    px = muat(br, (x1 - x0) * .95, s.h * (.46 if len(br) == 1 else .70 if len(br) == 2 else .80), 1.26)
    for i, b in enumerate(br):
        s.teks((x0 + x1) / 2, s.h / 2 + (i - (len(br) - 1) / 2) * px * 1.26, b, px, col if i == 0 or awas else tuple(int(v * .5 + 116) for v in col), POSFOR, 700 if i == 0 else 600)
    return s.selesai(.42, 1.0)


def stensil(t, w, h, col):
    s = K(w, h, 330)
    s.kotak((0, 0, s.w, s.h), (44, 47, 47))
    s.bahaya((0, s.h * .80, s.w, s.h), s.h * .15)
    x0 = s.h * .16
    if re.search("AWAS|JANGAN|TEKANAN|KIMIA|TERTUTUP|DITUTUP", t):
        segitiga_awas(s, s.h * .48, s.h * .42, s.h * .25, (232, 172, 30), (44, 47, 47))
        x0 = s.h * .86
    px = muat([t], s.w - x0 - s.h * .2, s.h * .40, tebal=800)
    s.teks((x0 + s.w - s.h * .14) / 2, s.h * .41, t, px, col, POSFOR * .8, 800)
    return s.selesai(.58, 1.7)


def dek(t, w, h, col):
    s = K(w, h, 300)
    s.kotak((0, 0, s.w, s.h), (30, 35, 39))
    br = [b.strip() for b in t.split("\n")]
    m = s.h * .06
    s.kotak((m, m, s.w - m, s.h - m), garis=redup(col, .5), t=max(2, int(s.h * .008)), e=.1, bulat=int(m * .5))
    if len(br) == 1:
        px = muat(br, s.w * .74, s.h * .42, tebal=800)
        s.teks(s.w / 2, s.h * .44, br[0], px, col, POSFOR, 800)
        s.teks(s.w / 2, s.h * .79, "KEDALAMAN", s.h * .11, redup(col, .75), .12, 600)
        return s.selesai(.5, 1.5)
    a, b = br[0].split(" ")
    q = s.h * .56
    s.kotak((m * 2, m * 2, m * 2 + q * 1.02, m * 2 + q), col, POSFOR, bulat=int(m * .5))
    s.teks(m * 2 + q * .51, m * 2 + q * .5, b, q * .92, (22, 25, 28), w=850)
    x = m * 2 + q * 1.02 + s.h * .10
    s.teks(x, m * 2 + q * .5, a, muat([a], s.w - x - m * 3, q * .74, tebal=800), col, POSFOR, 800, "l")
    s.garis([(m * 2, s.h * .725), (s.w - m * 2, s.h * .725)], redup(col, .6), s.h * .008, .1)
    b2 = re.sub("  +", "  ", br[1])
    s.teks(m * 2.2, s.h * .835, b2, muat([b2], s.w - m * 5, s.h * .155, tebal=700), (226, 230, 228), POSFOR, 700, "l")
    return s.selesai(.5, 1.5)


def mistar(t, w, h, col):
    s = K(w, h, 300)
    s.kotak((0, 0, s.w, s.h), (206, 206, 194))
    pm = s.h / 3.0                                                          # atas = -10,5 m, bawah = -13,5 m
    for i in range(0, 31):
        y = i * pm / 10
        besar = (105 + i) % 10 == 0
        s.kotak((s.w * (.42 if besar else (.62 if (105 + i) % 5 == 0 else .74)), y - pm * .008, s.w * .93, y + pm * .008), (24, 28, 30))
        if i < 30 and i % 2 == 0:
            s.kotak((s.w * .93, y, s.w, y + pm / 10), (170, 40, 26))
    for i, b in enumerate(t.split("\n")):
        y = (.5 + i) * pm
        s.teks(s.w * .06, y - pm * .10, b, muat([b], s.w * .62, pm * .12, tebal=800), (24, 28, 30), w=800, ank="l")
    return s.selesai(.55, 1.8, dasar=(110, 84, 60))


def tag(t, w, h, col):
    s = K(w, h, min(max(96 / h * len(t.split("\n")) ** .5, 420), 1300))
    terang = sum(col) < 200
    latar = (188, 188, 176) if terang else (23, 25, 28)
    s.kotak((0, 0, s.w, s.h), latar)
    tl = redup(col, 1) if terang else col
    s.kotak((s.h * .06, s.h * .06, s.w - s.h * .06, s.h * .94), garis=redup(tl, .6), t=max(2, int(s.h * .02)), e=0 if terang else .1, bulat=int(s.h * .06))
    br = [re.sub("  +", "  ", b.strip()) for b in t.split("\n")]
    pin = .034 * s.ppm * SS
    px = muat(br, s.w - pin * 1.7, s.h * (.46 if len(br) == 1 else .68), 1.25)
    for i, b in enumerate(br):
        s.teks(s.w / 2, s.h / 2 + (i - (len(br) - 1) / 2) * px * 1.25, b, px, tl, 0 if terang else .34, 700)
    return s.selesai(.38, .7)


def nomor(t, w, h, col):
    s = K(w, h, 260)
    s.kotak((0, 0, s.w, s.h), (52, 58, 60))
    s.kotak((s.w * .05, s.w * .05, s.w * .95, s.h - s.w * .05), garis=redup(col, .8), t=int(s.w * .016), e=.12, bulat=int(s.w * .03))
    if t == "▲":
        r = s.w * .34
        p = [(s.w / 2, s.h / 2 - r), (s.w / 2 + r * 1.05, s.h / 2 + r * .8), (s.w / 2 - r * 1.05, s.h / 2 + r * .8)]
        s.d.polygon(p, fill=col); s.e.polygon(p, fill=redup(col, .22))
    else:
        s.teks(s.w / 2, s.h / 2, t, s.h * .86, col, .22, 800)
    return s.selesai(.6, 2.0, dasar=(96, 70, 48))


def led(t, w, h, col):
    s = K(w, h, min(max(84 / h * len(t.split("\n")) ** .5, 340), 1300))
    if sum(col) < 200:
        col = (255, 190, 60)
    s.kotak((0, 0, s.w, s.h), (7, 9, 10))
    br = [re.sub("  +", "  ", b.strip()) for b in t.split("\n")]
    px = muat(br, s.w - s.h * .36, s.h * (.50 if len(br) == 1 else .72), 1.25)
    for i, b in enumerate(br):
        s.teks(s.w / 2, s.h / 2 + (i - (len(br) - 1) / 2) * px * 1.25, b, px, col, 1.0, 700)
    halo = np.asarray(s.em.filter(ImageFilter.GaussianBlur(px * .16)), np.float32) * .55
    s.em = Image.fromarray(np.clip(np.asarray(s.em, np.float32) * .95 + halo + np.array(col) * .025, 0, 255).astype(np.uint8))
    s.im = Image.eval(s.im, lambda v: int(v * .5))
    return s.selesai(.16, .35, .92)


def lantai(t, w, h, col):
    s = K(w, h, 230)
    masuk = "MASUK" in t
    c = (104, 26, 20) if masuk else (22, 92, 78)
    s.kotak((0, 0, s.w, s.h), c)
    l = .024 * s.ppm * SS                                                   # bintil antiselip tiap 2,4 cm
    for j in range(int(s.h / l) + 1):
        for i in range(int(s.w / l) + 1):
            x, y = (i + (j % 2) * .5) * l, j * l
            s.d.ellipse((x - l * .2, y - l * .2, x + l * .2, y + l * .2), fill=tuple(min(255, int(v * 1.28)) for v in c))
    m = s.h * .07
    s.kotak((m, m, s.w - m, s.h - m), garis=(226, 232, 226), t=int(s.h * .028), e=.14, bulat=int(m * .6))
    px = muat([t], s.w - s.h * .5, s.h * .50, tebal=800)
    s.teks(s.w / 2, s.h / 2, t, px, (236, 240, 234), .24, 800)
    return s.selesai(.72, 2.3, dasar=(74, 78, 76))


def tanda_pipa(t, w, h, col):
    s = K(w, h, 620)
    s.kotak((0, 0, s.w, s.h), (226, 164, 26))
    for y in (.10, .84):
        s.kotak((0, s.h * y, s.w, s.h * (y + .055)), (20, 20, 20))
    s.teks(s.w / 2, s.h * .5, t, muat([t], s.w * .74, s.h * .42, tebal=850), (18, 18, 18), w=850)
    return s.selesai(.5, 1.6)


# ------------------------------------------------------------------ denah
def bidang(R, ids, kotak):
    """pemeta koordinat dunia -> piksel yang mengepaskan ruang `ids` ke dalam kotak"""
    x0, x1 = min(R[i]["x"] for i in ids), max(R[i]["x"] + R[i]["w"] for i in ids)
    z0, z1 = min(R[i]["z"] for i in ids), max(R[i]["z"] + R[i]["d"] for i in ids)
    k = min((kotak[2] - kotak[0]) / (x1 - x0), (kotak[3] - kotak[1]) / (z1 - z0))
    ox = (kotak[0] + kotak[2] - k * (x1 - x0)) / 2 - x0 * k
    oz = (kotak[1] + kotak[3] - k * (z1 - z0)) / 2 - z0 * k
    return (lambda x, z: (ox + x * k, oz + z * k)), k


def denah_evakuasi(v):
    R, L, P = ruang.baca(v)
    s = K(2.1 - .072, 1.4 - .072, 760)
    kertas, tinta, hijau, merah = (222, 221, 208), (30, 34, 38), (14, 110, 72), (186, 34, 26)
    s.kotak((0, 0, s.w, s.h), kertas)
    s.kotak((0, 0, s.w, s.h * .125), hijau)
    s.teks(s.w * .022, s.h * .064, "DENAH EVAKUASI", s.h * .064, (246, 248, 244), w=800, ank="l")
    s.teks(s.w * .978, s.h * .046, "DEK A", s.h * .042, (246, 248, 244), w=800, ank="r")
    s.teks(s.w * .978, s.h * .092, "STASIUN NADIR  •  KEDALAMAN 0 M DEK", s.h * .019, (214, 232, 222), w=600, ank="r") if False else s.teks(s.w * .978, s.h * .092, "STASIUN NADIR", s.h * .021, (214, 232, 222), w=600, ank="r")
    ids = [i for i in R if i[0] == "A" and i != "A00" and i != "AB"] + ["AB"]
    p, k = bidang(R, ids, (s.w * .025, s.h * .165, s.w * .975, s.h * .70))
    t = max(4, int(k * .34))
    isi = {"AB": (190, 224, 204), "A01": (190, 224, 204), "A02": (244, 232, 178)}
    for i in ids:
        r = R[i]
        a, b = p(r["x"], r["z"]), p(r["x"] + r["w"], r["z"] + r["d"])
        s.d.rectangle((a[0], a[1], b[0], b[1]), fill=isi.get(i, (240, 239, 230)), outline=tinta, width=t)
    ab = R["AB"]
    for n in range(9):                                                       # anak tangga
        a, b = p(ab["x"] + .5, ab["z"] + 2 + n * .62), p(ab["x"] + ab["w"] - .5, ab["z"] + 2 + n * .62)
        s.d.line((a, b), fill=(96, 120, 108), width=max(2, t // 4))
    for a, b, at, lb, j in L:
        if a not in ids or b not in ids or j == "window":
            continue
        q = ruang.titik_bukaan(R, a, b, at)
        x, z, ar = q
        u = (lb / 2, .75) if ar == "x" else (.75, lb / 2)
        c0, c1 = p(x - u[0], z - u[1]), p(x + u[0], z + u[1])
        s.d.rectangle((*c0, *c1), fill=(240, 239, 230))
        for sg in (-1, 1):                                                   # kusen
            e = p(x + (sg * u[0] if ar == "x" else 0), z + (sg * u[1] if ar == "z" else 0))
            g = (t * .7, k * .62) if ar == "x" else (k * .62, t * .7)
            s.d.rectangle((e[0] - g[0], e[1] - g[1], e[0] + g[0], e[1] + g[1]), fill=tinta)
    # rute dari pos jaga: pintu barat ke dok, pintu timur ke tangga AB
    pt = {frozenset((a, b)): ruang.titik_bukaan(R, a, b, at)[:2] for a, b, at, lb, j in L if j == "pintu" and a in R and b in R and ruang.titik_bukaan(R, a, b, at)}
    g = lambda a, b: pt[frozenset((a, b))]
    anda = (-18.43 if v == "v2" else -21.2, 15.0)
    d1, d2, d3, d4, d5, d6 = g("A01", "A02"), g("A02", "A03a"), g("A03a", "A03"), g("A03", "A04"), g("A04", "A05a"), g("A05a", "A05b")
    d7 = g("A05b", "AB")
    rute1 = [anda, (anda[0], d1[1]), d1, (-31.6, d1[1])]
    rute2 = [anda, (anda[0], d2[1]), d2, (d3[0], d2[1]), (d4[0], d2[1]), d4, (d4[0], d5[1]), d5, (d6[0], d5[1]), d6, (d6[0], d7[1]), d7, (ab["x"] + 1.5, d7[1])]
    for rute in (rute1, rute2):
        q = [p(*a) for a in rute]
        for a, b in zip(q, q[1:]):
            n = math.dist(a, b)
            if n < 2:
                continue
            u = ((b[0] - a[0]) / n, (b[1] - a[1]) / n)
            s.d.line((a, b), fill=hijau, width=int(k * .34))
            o = k * 1.6
            while o < n - k * .5:
                c = (a[0] + u[0] * o, a[1] + u[1] * o)
                ar = ("kanan" if u[0] > 0 else "kiri") if abs(u[0]) > abs(u[1]) else ("bawah" if u[1] > 0 else "atas")
                panah(s.d, *c, k * 1.15, ar, hijau, False)
                o += k * 3.4
        ar = "kiri" if rute is rute1 else "kanan"
        panah(s.d, *q[-1], k * 1.7, ar, hijau, False)
    for a, b, x, z in P:                                                     # alat keselamatan, tepat seperti di peta
        if a not in ids:
            continue
        r = R[a]
        x, z = min(max(x, r["x"] + .75), r["x"] + r["w"] - .75), min(max(z, r["z"] + .75), r["z"] + r["d"] - .75)
        ikon(s, *p(x, z), k * 1.05, b)
    nm = {"A01": (0, -4.2), "A02": (-.2, -2.6), "A03": (0, 3.1), "A04": (.5, -3.0), "A03r": (0, .1), "A05a": (0, -2.3), "AB": (0, 5.6)}
    alias = {"A01": "DOK", "AB": "TANGGA AB", "A05a": "KORIDOR TIMUR"}
    for i in ids:
        if i not in nm:
            continue
        r = R[i]
        cx, cz = r["x"] + r["w"] / 2 + nm[i][0], r["z"] + r["d"] / 2 + nm[i][1]
        n = alias.get(i, r["nama"])
        px = min(k * .98, muat([n], (r["w"] - 1.8) * k, k * 9))
        if r["d"] < 4 or i == "AB":
            s.teks(*p(cx, cz), n, k * .74, tinta, w=700)
        else:
            x, y = p(cx, cz)
            s.teks(x, y - px * .62, i, px * .72, (96, 100, 100), w=600)
            s.teks(x, y + px * .42, n, px, tinta, w=750)
    x, y = p(*anda)
    for r, c in ((1.0, (250, 250, 244)), (.8, merah), (.34, (250, 250, 244))):
        s.d.ellipse((x - k * r, y - k * r, x + k * r, y + k * r), fill=c)
    # keterangan di bawah
    y0 = s.h * .735
    s.garis([(s.w * .022, y0), (s.w * .978, y0)], tinta, 3)
    s.d.ellipse((s.w * .026, y0 + s.h * .030, s.w * .026 + s.h * .034, y0 + s.h * .064), fill=merah)
    s.d.ellipse((s.w * .026 + s.h * .011, y0 + s.h * .041, s.w * .026 + s.h * .023, y0 + s.h * .053), fill=(250, 250, 244))
    s.teks(s.w * .056, y0 + s.h * .047, "ANDA DI SINI", s.h * .030, merah, w=800, ank="l")
    panah(s.d, s.w * .036, y0 + s.h * .100, s.h * .036, "kanan", hijau)
    s.teks(s.w * .056, y0 + s.h * .100, "RUTE KELUAR", s.h * .024, tinta, w=650, ank="l")
    for n, (b, n2) in enumerate((("fire_ext", "PEMADAM API"), ("med_box", "KOTAK P3K"))):
        ikon(s, s.w * .036, y0 + s.h * (.150 + n * .047), s.h * .034, b)
        s.teks(s.w * .056, y0 + s.h * (.150 + n * .047), n2, s.h * .024, tinta, w=650, ank="l")
    s.garis([(s.w * .262, y0 + s.h * .028), (s.w * .262, s.h * .965)], (150, 150, 140), 2)
    s.teks(s.w * .280, y0 + s.h * .040, "TITIK KUMPUL", s.h * .024, hijau, w=800, ank="l")
    for n, (a, b) in enumerate((("1", "DOK A01"), ("2", "HANGGAR C03 lewat TANGGA AB"))):
        q = y0 + s.h * (.090 + n * .054)
        s.kotak((s.w * .280, q - s.h * .019, s.w * .280 + s.h * .038, q + s.h * .019), hijau, bulat=6)
        s.teks(s.w * .280 + s.h * .019, q, a, s.h * .028, (246, 248, 244), w=800)
        s.teks(s.w * .310, q, b, s.h * .024, tinta, w=650, ank="l")
    s.teks(s.w * .280, y0 + s.h * .200, "Tutup pintu kedap setelah lewat.", s.h * .021, (70, 74, 74), w=500, ank="l")
    s.garis([(s.w * .640, y0 + s.h * .028), (s.w * .640, s.h * .965)], (150, 150, 140), 2)
    for n, b in enumerate(("1  Bunyikan alarm terdekat.", "2  Pakai baju selam bila air masuk.", "3  Berkumpul dan hitung enam awak.", "4  Jangan kembali untuk barang.")):
        s.teks(s.w * .656, y0 + s.h * (.036 + n * .043), b, s.h * .0215, tinta, w=600, ank="l")
    q = 5 * k                                                                 # skala 5 m dan utara
    s.garis([(s.w * .905 - q, s.h * .972), (s.w * .905, s.h * .972)], tinta, 5)
    for n in (0, .5, 1):
        s.garis([(s.w * .905 - q * n, s.h * .961), (s.w * .905 - q * n, s.h * .972)], tinta, 4)
    s.teks(s.w * .905 - q / 2, s.h * .946, "5 m", s.h * .018, tinta, w=600)
    x, y, r = s.w * .952, y0 + s.h * .175, s.h * .034
    s.d.ellipse((x - r, y - r, x + r, y + r), outline=tinta, width=3)
    s.d.polygon([(x, y - r * .9), (x + r * .42, y + r * .5), (x, y + r * .2), (x - r * .42, y + r * .5)], fill=tinta)
    s.teks(x, y - r * 1.5, "U", s.h * .026, tinta, w=800)
    a, e, kas = s.selesai(.16, .55, dasar=(196, 194, 180))                     # .16: lembar akrilik di atas kertas
    return a, e, np.clip(kas, .1, .4)


def ikon(s, x, y, u, b):
    r = u / 2
    c = (190, 36, 28) if b == "fire_ext" else (20, 118, 78)
    s.d.rounded_rectangle((x - r, y - r, x + r, y + r), r * .22, fill=c, outline=(250, 250, 244), width=max(1, int(u * .07)))
    w = (250, 250, 244)
    if b == "fire_ext":
        s.d.rounded_rectangle((x - r * .30, y - r * .28, x + r * .30, y + r * .72), r * .18, fill=w)
        s.d.rectangle((x - r * .12, y - r * .56, x + r * .12, y - r * .2), fill=w)
        s.d.line((x, y - r * .52, x + r * .56, y - r * .34, x + r * .56, y + r * .1), fill=w, width=max(2, int(u * .09)))
    else:
        s.d.rectangle((x - r * .18, y - r * .62, x + r * .18, y + r * .62), fill=w)
        s.d.rectangle((x - r * .62, y - r * .18, x + r * .62, y + r * .18), fill=w)


# ------------------------------------------------------------------ layar
SG, SA, SR, SB = (74, 226, 142), (250, 178, 62), (246, 74, 58), (104, 186, 226)


def layar_dasar(s):
    s.kotak((0, 0, s.w, s.h), (5, 13, 19), .55)
    g = int(.05 * s.ppm * SS)
    for x in range(0, s.w, g):
        s.garis([(x, 0), (x, s.h)], (12, 30, 40), 1, .5)
    for y in range(0, s.h, g):
        s.garis([(0, y), (s.w, y)], (12, 30, 40), 1, .5)


def layar_akhir(s, kadar=.35, terang=1.0):
    e = np.asarray(s.em, np.float32)
    halo = np.asarray(s.em.filter(ImageFilter.GaussianBlur(5 * SS)), np.float32)
    s.em = Image.fromarray(np.clip(e * .86 + halo * .34, 0, 255).astype(np.uint8))
    s.im = Image.eval(s.im, lambda v: int(v * .28))
    a, em, kas = s.selesai(.15, kadar, terang)
    em *= (.90 + .10 * (np.arange(s.H) % 3 != 0))[:, None, None]
    X, Y = np.linspace(-1, 1, s.W)[None], np.linspace(-1, 1, s.H)[:, None]
    em *= (1 - .22 * np.clip(X ** 4 + Y ** 4, 0, 1))[..., None]
    return a, em, kas


def skema(v):
    R, L, P = ruang.baca(v)
    s = K(3.5 - .164, 2.1 - .164, 480)
    layar_dasar(s)
    s.kotak((0, 0, s.w, s.h * .088), (12, 40, 54), .8)
    s.teks(s.w * .018, s.h * .046, "STASIUN NADIR - SKEMA DEK", s.h * .044, (220, 240, 246), .95, 700, "l")
    s.teks(s.w * .982, s.h * .046, "STATUS LANGSUNG", s.h * .022, SB, .8, 600, "r")
    st = {"A01": ("DOK", "GAGAL", SR), "A04": ("KONTROL", "AKTIF", SG), "AB": ("TANGGA AB", "", SG), "B01": ("BENGKEL", "", SA), "B03": ("LAB", "TERKUNCI", SR),
          "B04": ("ARSIP", "", SA), "B05": ("GUDANG", "", SA), "C01": ("POMPA", "", SG), "C02": ("DRAINASE", "TERGENANG", SA), "C03": ("HANGGAR", "", SG), "BC": ("TANGGA BC", "", SA)}
    sembunyi = {"A00", "A03s", "B06", "B06T", "C05", "A03n"}
    k = s.w * .70 / (83 + 38 * .34)
    ky = k * .50
    pusat = {}
    for n, dk in enumerate("ABC"):
        oy = s.h * (.135 + n * .262)
        z0 = {"A": 1, "B": -3, "C": 2}[dk]
        p = lambda x, z, oy=oy, z0=z0: (s.w * .120 + (x + 34) * k + (24 - (z - z0)) * k * .34, oy + (z - z0) * ky)
        al = [p(-35, z0 - .6), p(41, z0 - .6), p(41, z0 + 21.6), p(-35, z0 + 21.6)]
        s.garis(al + al[:1], (26, 66, 84), 2, .7)
        s.teks(s.w * .018, oy + s.h * .070, "DEK", s.h * .024, SB, .8, 600, "l")
        s.teks(s.w * .018, oy + s.h * .120, dk, s.h * .078, (214, 236, 244), .95, 800, "l")
        for i, r in R.items():
            if i in sembunyi or not (i[0] == dk or (i == "BC" and dk in "BC") or (i == "AB" and dk in "AB")) or (i == "BC" and dk == "A") or (len(i) == 3 and i[0] != dk):
                continue
            c = st.get(i, ("", "", (52, 104, 124)))[2]
            q = [p(r["x"], r["z"]), p(r["x"] + r["w"], r["z"]), p(r["x"] + r["w"], r["z"] + r["d"]), p(r["x"], r["z"] + r["d"])]
            for d, f in ((s.d, .30), (s.e, .30 if i in st else .16)):
                d.polygon(q, fill=redup(c, f))
            for b in range(3, 0, -1):                                          # tebal dinding depan
                s.garis([(q[3][0], q[3][1] + b * 3), (q[2][0], q[2][1] + b * 3)], redup(c, .45), 3, .6)
            s.garis(q + q[:1], c, 4 if i in st else 2, .95 if i in st else .6)
            pusat[(i, dk)] = (sum(a[0] for a in q) / 4, sum(a[1] for a in q) / 4, abs(q[1][0] - q[0][0]))
    for i, a, b in (("AB", "A", "B"), ("BC", "B", "C")):                       # poros tangga antardek
        x0, y0, _ = pusat[(i, a)]; x1, y1, _ = pusat[(i, b)]
        for t in range(0, 20, 2):
            f, g = t / 20, (t + 1.1) / 20
            s.garis([(x0 + (x1 - x0) * f, y0 + (y1 - y0) * f), (x0 + (x1 - x0) * g, y0 + (y1 - y0) * g)], SB, 5, .8)
    for (i, dk), (x, y, w) in pusat.items():
        if i not in st or i in ("AB", "BC"):
            continue
        n, ket, c = st[i]
        px = min(s.h * .027, muat([n], max(w * .92, s.h * .11), s.h))
        u = 1.5 if i == "C02" else .62                                          # ruang tipis: tulisan di atas dan bawahnya
        s.teks(x, y - (px * u if ket else 0), n, px, (236, 246, 246), 1, 750)
        if ket:
            s.teks(x, y + px * u, ket, px * .82, c, 1, 700)
    x0, x1 = s.w * .845, s.w * .982                                            # daftar status
    s.kotak((x0, s.h * .125, x1, s.h * .885), (7, 24, 32), .7, bulat=8)
    s.kotak((x0, s.h * .125, x1, s.h * .885), garis=(30, 78, 98), t=3, e=.7, bulat=8)
    s.teks(x0 + s.w * .010, s.h * .158, "RUANG", s.h * .022, SB, .9, 700, "l")
    for n, i in enumerate(("A01", "A04", "AB", "B01", "B03", "B04", "B05", "BC", "C01", "C02", "C03")):
        nm, ket, c = st[i]
        y = s.h * (.206 + n * .0605)
        s.d.ellipse((x0 + s.w * .010, y - s.h * .010, x0 + s.w * .010 + s.h * .020, y + s.h * .010), fill=c)
        s.e.ellipse((x0 + s.w * .010, y - s.h * .010, x0 + s.w * .010 + s.h * .020, y + s.h * .010), fill=c)
        s.teks(x0 + s.w * .028, y - (s.h * .011 if ket else 0), nm, s.h * .0225, (216, 234, 238), .9, 600, "l")
        if ket:
            s.teks(x0 + s.w * .028, y + s.h * .014, ket, s.h * .018, c, .95, 700, "l")
    y0, y1 = s.h * .918, s.h * .978
    s.kotak((s.w * .018, y0, s.w * .600, y1), (7, 24, 32), .7, bulat=8)
    s.teks(s.w * .030, (y0 + y1) / 2, "A ke B: TANGGA AB   •   B ke C: TANGGA BC", s.h * .025, (196, 222, 232), .85, 600, "l")
    s.kotak((s.w * .612, y0, s.w * .982, y1), redup(SG, .30), 1, bulat=8)
    s.kotak((s.w * .612, y0, s.w * .982, y1), garis=SG, t=4, e=1, bulat=8)
    s.teks(s.w * .797, (y0 + y1) / 2, "KAPAL INSPEKSI: TERSEDIA", s.h * .030, (216, 255, 230), 1, 750)
    return layar_akhir(s, .3, .74)


def hanggar(judul, w, h, bawah, k2):
    R, L, P = ruang.baca("v2")
    s = K(w, h, 760)
    layar_dasar(s)
    s.kotak((0, 0, s.w, s.h * .125), (12, 40, 54), .8)
    s.teks(s.w * .025, s.h * .064, judul, s.h * .062, (220, 240, 246), .95, 700, "l")
    s.teks(s.w * .975, s.h * .064, "C03", s.h * .054, SB, .9, 700, "r")
    p, k = bidang({"C": {"x": 11.6, "z": 1.4, "w": 28.6, "d": 23.2}}, ["C"], (s.w * .03, s.h * .15, s.w * .97, s.h * (.86 if bawah else .97)))
    def kt(x, z, a, b, c, f=.22, t=4, e=.95):
        q = (*p(x, z), *p(x + a, z + b))
        s.d.rectangle(q, fill=redup(c, f)); s.e.rectangle(q, fill=redup(c, f))
        s.garis([(q[0], q[1]), (q[2], q[1]), (q[2], q[3]), (q[0], q[3]), (q[0], q[1])], c, t, e)
    r = R["C03"]
    kt(r["x"], r["z"], r["w"], r["d"], SB, .13, 6)
    for x, z, a, b in ((12.6, 10, 2, 2), (17.7, 21, 1.8, 2)):                   # bukaan
        q = (*p(x, z), *p(x + a, z + b)); s.d.rectangle(q, fill=(8, 24, 32)); s.e.rectangle(q, fill=(5, 16, 22))
    s.garis([p(26.6, 8.5), p(26.6, 15.5)], (120, 150, 160), 8, .7)               # rel
    for x in (24.4, 28.8):
        kt(x - .6, 10.4, 1.2, 1.2, (120, 150, 160), .4, 3, .6)
    kt(17.7, 21.4, 1.8, 1.2, SA, .8)
    x, y = p(18.6, 23.3); s.teks(x, y + k * .1, "PALKA", k * 1.25, SA, 1, 750)
    kt(38.5, 10.0, 1.0, 2.3, SG, .8)
    x, y = p(38.0, 11.1); s.teks(x, y, "PANEL", k * 1.25, SG, 1, 750, "r")
    kt(22.8, 18.8, 2.4, 1.4, (232, 240, 240), .75)
    x, y = p(25.7, 19.5); s.teks(x, y, "PETI 2", k * 1.25, (232, 240, 240), 1, 750, "l")
    if k2:
        for x, z, l in ((26.6, 3.6, "═"), (32, 20.6, "▲")):
            a, b = p(x, z); s.teks(a, b, "K-2 " + l, k * 1.1, SB, 1, 700)
    a, b = p(14.6, 11); panah(s.d, a, b, k * 1.7, "kanan", SB); panah(s.e, a, b, k * 1.7, "kanan", SB)
    a, b = p(37.6, 3.6); s.teks(a, b, "U ▲", k * 1.1, (170, 200, 210), .8, 600)
    if bawah:
        s.teks(s.w / 2, s.h * .925, bawah, muat([bawah], s.w * .92, s.h * .05), (196, 222, 232), .9, 650)
    return layar_akhir(s, .4, .72)


def kamera():
    s = K(1.08, .68, 760)
    if FOTO and os.path.exists(FOTO):                                          # bingkai dari gim sendiri, dijadikan rekaman pudar
        im = Image.open(FOTO).convert("L")
        r = s.w / s.h
        a = im.height * r
        im = im.crop((int((im.width - a) / 2), 0, int((im.width + a) / 2), im.height)).resize((s.w, s.h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(3 * SS))
        g = np.asarray(im, np.float32) / 255
        g = np.clip((g - g.min()) / (np.percentile(g, 99.5) - g.min()), 0, 1) ** .8
        g = np.clip(g + rng.normal(0, .05, g.shape), 0, 1)[..., None]
        for y in (.31, .312, .74):
            o = int(y * s.h); g[o:o + 6] = np.roll(g[o:o + 6], 40, 1) * 1.5
        z = np.clip(g * np.array([120, 205, 196]) + np.array([4, 12, 14]), 0, 255).astype(np.uint8)
        s.im.paste(Image.fromarray(z)); s.em.paste(Image.fromarray((z * .7).astype(np.uint8)))
        s.d, s.e = ImageDraw.Draw(s.im), ImageDraw.Draw(s.em)
    else:
        layar_dasar(s)
    pu = (226, 240, 236)
    s.teks(s.w * .035, s.h * .075, "KAMERA MUAT", s.h * .060, pu, 1, 700, "l")
    s.d.ellipse((s.w * .775, s.h * .055, s.w * .775 + s.h * .042, s.h * .055 + s.h * .042), fill=SR); s.e.ellipse((s.w * .775, s.h * .055, s.w * .775 + s.h * .042, s.h * .055 + s.h * .042), fill=SR)
    s.teks(s.w * .815, s.h * .077, "REKAMAN", s.h * .042, pu, 1, 650, "l")
    s.teks(s.w * .035, s.h * .925, "C03 HANGGAR", s.h * .046, pu, .9, 600, "l")
    for sx in (0, 1):
        for sy in (0, 1):
            x, y, l = s.w * (.03 if not sx else .97), s.h * (.15 if not sy else .86), s.h * .06
            s.garis([(x + (l if not sx else -l), y), (x, y), (x, y + (l if not sy else -l))], pu, 4, .8)
    return layar_akhir(s, .45, .80)


def status_dok():
    s = K(1.1 - .062, .9 - .062, 520)
    s.kotak((0, 0, s.w, s.h), (58, 64, 66))
    Y = lambda y: s.h / 2 - y * s.ppm * SS
    X = lambda x: s.w / 2 + x * s.ppm * SS
    u = s.ppm * SS
    s.kotak((X(-.46), Y(.405), X(.46), Y(.340)), (22, 25, 28), bulat=6)
    s.teks(X(-.43), Y(.372), "STATUS DOK A01", .036 * u, (206, 224, 232), .22, 700, "l")
    for i, n in enumerate(("RADIO", "DOK", "KAPAL INSPEKSI")):
        y = .27 - i * .27 if i else .24
        y = .27 - i * .27
        s.kotak((X(-.46), Y(y + .066), X(.46), Y(y - .070 if i != 0 else y - .070)), (22, 25, 28), bulat=8)
        s.kotak((X(-.475) + .0 * u, Y(y + .058), X(-.365), Y(y - .058)), (10, 11, 12), bulat=8)
        s.teks(X(-.30), Y(y), n, min(.064 * u, muat([n], .70 * u, 1e9)), (190, 222, 240), .26, 700, "l")
    s.garis([(X(-.46), Y(.135)), (X(.46), Y(.135))], (36, 40, 42), 3)
    s.garis([(X(-.46), Y(-.135)), (X(.46), Y(-.135))], (36, 40, 42), 3)
    return s.selesai(.46, 1.3)


def bengkel():
    s = K(2.0 - .072, 1.3 - .072, 460)
    s.kotak((0, 0, s.w, s.h), (28, 33, 37))
    s.kotak((0, 0, s.w, s.h * .21), (242, 176, 74), .26)
    s.teks(s.w * .035, s.h * .107, "BENGKEL", s.h * .125, (20, 22, 24), w=800, ank="l")
    s.teks(s.w * .965, s.h * .107, "B", s.h * .15, (20, 22, 24), w=850, ank="r")
    s.garis([(s.w / 2, s.h * .27), (s.w / 2, s.h * .93)], (86, 94, 98), 3)
    pu, am = (206, 214, 214), (250, 186, 70)
    cx, cy, r = s.w * .255, s.h * .52, s.h * .20
    s.kotak((cx - r, cy - r, cx + r, cy + r), (92, 100, 104), .10, bulat=12)
    s.kotak((cx - r, cy - r, cx + r, cy + r), garis=pu, t=8, e=.26, bulat=12)
    for i in range(3):
        x = cx + (i - 1) * r * .56
        s.kotak((x - r * .19, cy - r * .66, x + r * .19, cy + r * .66), am, .36, bulat=6)
    s.kotak((cx - r * .3, cy + r, cx + r * .3, cy + r * 1.16), pu, .2)
    cx = s.w * .745
    for d, c in ((s.d, am), (s.e, redup(am, .34))):
        d.ellipse((cx - r * 1.05, cy - r * 1.05, cx + r * 1.05, cy + r * 1.05), outline=c, width=int(r * .20))
        for i in range(3):
            a = i * math.pi / 3 + .52
            d.line((cx - r * .95 * math.cos(a), cy - r * .95 * math.sin(a), cx + r * .95 * math.cos(a), cy + r * .95 * math.sin(a)), fill=c, width=int(r * .13))
        d.ellipse((cx - r * .24, cy - r * .24, cx + r * .24, cy + r * .24), fill=c)
    for x, t in ((.255, "MODUL B02"), (.745, "RODA C01")):
        s.teks(s.w * x, s.h * .865, t, s.h * .078, (230, 236, 238), POSFOR, 750)
    return s.selesai(.3, 1.1)


def gambar(n, w, h):
    if n.startswith("denah_v"):
        return denah_evakuasi(n[-2:])
    if n.startswith("skema_v"):
        return skema(n[-2:])
    if n == "muat_denah":
        return hanggar("DENAH HANGGAR", w, h, "BD: PALKA  •  T: PANEL  •  S: PETI 2", False)
    if n == "umpan_denah":
        return hanggar("DENAH HANGGAR", w, h, "", True)
    if n == "muat_kamera":
        return kamera()
    if n == "status_dok":
        return status_dok()
    if n == "bengkel":
        return bengkel()
    s = K(w, h, 200)
    s.kotak((0, 0, s.w, s.h), (30, 34, 38))
    return s.selesai(.5, 1.2)


def swatch(nm):
    c, kas, kadar = {"cat_tepi": ((46, 51, 54), .50, 1.5), "baut": ((150, 152, 150), .34, 1.3), "baja": ((128, 134, 136), .36, 1.3), "karet": ((19, 20, 21), .62, .7),
                     "alu": ((164, 169, 170), .30, .9), "kuning": ((214, 156, 28), .46, 1.7), "merah": ((168, 32, 24), .4, 1), "hijau": ((40, 190, 110), .4, .4)}[nm]
    s = K(.4, .4, 240)
    s.kotak((0, 0, s.w, s.h), c, .5 if nm == "hijau" else 0)
    if nm in ("alu", "baja"):
        a = np.asarray(s.im, np.float32) * (1 + rng.normal(0, .035, (s.h, 1)))[..., None]
        s.im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    return s.selesai(kas, kadar)


# ------------------------------------------------------------------ atlas
if __name__ == "__main__":
    daftar = {}
    for c in (C1, C2):
        daftar.update(json.load(open(c, encoding="utf8")))
    muka = {}
    G = {"pelat": pelat, "stensil": stensil, "dek": dek, "mistar": mistar, "tag": tag, "nomor": nomor, "led": led, "lantai": lantai, "pipa": tanda_pipa}
    for k in sorted(daftar):
        e = daftar[k]
        w, h = float(e["w"]), float(e["h"])
        muka[("c", k)] = gambar(e["teks"], w, h) if e["gaya"] == "gambar" else G[e["gaya"]](e["teks"], w, h, rgb(e["col"]))
    for n in ("cat_tepi", "baut", "baja", "karet", "alu", "kuning", "merah", "hijau"):
        muka[("w", n)] = swatch(n)
    W, TEP = 4096, 6                                                          # susun rak; tepi 6 px agar mipmap tidak bocor
    x = y = rak = 0
    pos = {}
    for k, (a, _, _) in sorted(muka.items(), key=lambda q: (-q[1][0].shape[0], q[0])):
        h, w = a.shape[:2]
        if x + w + 2 * TEP > W:
            x, y, rak = 0, y + rak, 0
        pos[k] = (x + TEP, y + TEP, w, h)
        x += w + 2 * TEP
        rak = max(rak, h + 2 * TEP)
    H = y + rak
    H = (H + 255) // 256 * 256
    print("isi atlas %d x %d, terpakai %d baris, %d muka" % (W, H, y + rak, len(pos)))
    A, E_, O = np.zeros((H, W, 3), np.uint8), np.zeros((H, W, 3), np.uint8), np.full((H, W), 128, np.uint8)
    hasil = {"cetak": {}, "warna": {}, "bentuk": json.load(open(BTK))}
    for k, (px, py, w, h) in pos.items():
        a, e, o = muka[k]
        q = lambda m: np.pad(np.clip(m, 0, 255).astype(np.uint8), ((TEP, TEP), (TEP, TEP)) + ((0, 0),) * (m.ndim - 2), mode="edge")
        s = np.s_[py - TEP:py + h + TEP, px - TEP:px + w + TEP]
        A[s], E_[s], O[s] = q(a), q(e), q(o * 255)
        r = [(px + .5) / W, (py + .5) / H, (px + w - .5) / W, (py + h - .5) / H]
        if k[0] == "w":
            r = [(px + 3) / W, (py + 3) / H, (px + w - 3) / W, (py + h - 3) / H]
        hasil["cetak" if k[0] == "c" else "warna"][k[1]] = [round(v, 7) for v in r]
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(A).save(OUT + "/cetak_a.png")
    Image.fromarray(E_).save(OUT + "/cetak_e.png")
    Image.fromarray(np.dstack([O] * 3)).resize((W // 2, H // 2), Image.BOX).save(OUT + "/cetak_o.png")
    json.dump(hasil, open(OUT + "/atlas.json", "w", encoding="utf8"), ensure_ascii=False, indent=0)
    # pola layar konsol: grafik, batang, dan baris data tanpa huruf (tetap wajar bila tercermin)
    N = 512
    im = Image.new("L", (N * 2, N * 2), 70); d = ImageDraw.Draw(im)
    r2 = np.random.default_rng(3)
    for j in range(4):
        for i in range(4):
            x, y, u = i * N / 2 + 14, j * N / 2 + 14, N / 2 - 28
            d.rectangle((x, y, x + u, y + u), fill=44, outline=120, width=3)
            t = (i * 3 + j * 5) % 4
            if t == 0:
                q = [(x + 10 + n * (u - 20) / 40, y + u * (.5 + .3 * math.sin(n * .55 + i) * math.exp(-((n - 20) / 16) ** 2) + r2.normal(0, .025))) for n in range(41)]
                d.line(q, fill=250, width=5)
            elif t == 1:
                for n in range(8):
                    d.rectangle((x + 14 + n * (u - 24) / 8, y + u - 12 - r2.random() * (u - 40), x + 14 + n * (u - 24) / 8 + u * .07, y + u - 12), fill=210)
            elif t == 2:
                for n in range(8):
                    z = y + 18 + n * (u - 30) / 8
                    d.rectangle((x + 14, z, x + 14 + (.25 + r2.random() * .3) * u, z + 9), fill=225)
                    d.rectangle((x + u * .70, z, x + u * (.78 + r2.random() * .14), z + 9), fill=170)
            else:
                for q in (.42, .28, .14):
                    d.ellipse((x + u * (.5 - q), y + u * (.5 - q), x + u * (.5 + q), y + u * (.5 + q)), outline=170, width=4)
                d.line((x + u * .5, y + u * .5, x + u * .82, y + u * .24), fill=250, width=6)
                d.ellipse((x + u * .3, y + u * .6, x + u * .36, y + u * .66), fill=250)
    im.resize((N, N), Image.LANCZOS).save(OUT + "/layar_pola.png")
