"""Kerangka item interaksi: tiap item punya beberapa bagian (tuas, daun, kait) yang dipisah agar bisa digerakkan di Godot.
Dua tingkat dari satu kode: TINGGI (bevel, teks, baut kecil) dipanggang ke RINGAN (mesh yang dipakai game)."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "perabot_hd")]
import hp
from mathutils import Matrix, Vector

ITEM = {}      # nama -> (fungsi, batas segitiga, ukuran tekstur, wilayah)
ULUR = {}      # nama -> jarak sangkar panggang (bila bukan 6 mm)
BOBOT = {}     # nama -> arah muka penting (ruang Blender): pulau UV lain diperkecil supaya tulisan tajam
RENGGANG = {}  # nama -> (batas sebidang, jarak geser) untuk benda kecil
JARAK = 6.0    # bagian dijauhkan saat dipanggang supaya sinar tidak menembus bagian lain


def item(batas, tekstur, wilayah):
    def f(fn):
        ITEM[fn.__name__] = (fn, batas, tekstur, wilayah)
        return fn
    return f


class ItemModul(hp.Modul):
    def __init__(self, nama, col, ringan=False, jarak=JARAK):
        super().__init__(nama, col)
        self.ringan, self.jarak = ringan, jarak
        self._halus = 0
        self.bagian_ = "utuh"
        self.daftar = ["utuh"]

    def bagian(self, nama):
        """bagian terpisah; titik asalnya = poros bagian itu"""
        s = self

        class _B:
            def __enter__(self):
                self.lama = s.bagian_
                s.bagian_ = nama
                if nama not in s.daftar:
                    s.daftar.append(nama)
                s.stack.append(Matrix.Translation(Vector((s.jarak * s.daftar.index(nama), 0, 0))))

            def __exit__(self, *a):
                s.stack.pop()
                s.bagian_ = self.lama
        return _B()

    def halus(self):
        """hanya ada pada versi tinggi (masuk ke tekstur)"""
        s = self

        class _H:
            def __enter__(self):
                s._halus += 1

            def __exit__(self, *a):
                s._halus -= 1
        return _H()

    def _lewati(self):
        return self.ringan and self._halus > 0

    def _mesh(self, spec, bm, *a, **k):
        if self._lewati():
            bm.free()
            return None
        return super()._mesh(spec, bm, *a, **k)

    def _obj(self, spec, me, xf, *a, **k):
        if self._lewati():
            return None
        ob = super()._obj(spec, me, xf, *a, **k)
        ob["bagian"] = self.bagian_
        return ob

    def teks(self, *a, **k):
        with self.halus():
            return super().teks(*a, **k)

    def sekrup(self, *a, **k):
        with self.halus():
            return super().sekrup(*a, **k)

    def baut(self, spec, pos, r=0.014, sumbu="z", ring=True):
        if r < 0.011:
            with self.halus():
                return super().baut(spec, pos, r, sumbu, ring)
        return super().baut(spec, pos, r, sumbu, ring)

    # ---- pola yang sering dipakai
    def las(self, a, b, r=0.004):
        """manik las sepanjang garis"""
        a, b = Vector(a), Vector(b)
        n = max(3, int((b - a).length / (r * 1.6)))
        with self.halus():
            for i in range(n + 1):
                self.bola("baja:tua", a + (b - a) * (i / n), r, r, r, 10, 6)

    def pelat_label(self, isi, pos, w, h, tinggi, latar="cat:hitam", tinta="tinta:putih", rot=(0, 0, 0)):
        with self.grup(pos, rot):
            with self.halus():
                self.kotak(latar, (0, 0, 0.0008), (w, h, 0.0016), 0.0004)
                for s in (-1, 1):
                    self.sekrup((s * (w / 2 - 0.006), 0, 0.0018), 0.003)
            self.teks(tinta, isi, (0, 0, 0.0018), tinggi)

    def garis_bahaya(self, pos, w, h, n=8, rot=(0, 0, 0)):
        """pita miring kuning-hitam (dipanggang); dipotong tepat pada w x h"""
        with self.grup(pos, rot), self.halus():
            self.kotak("cat:kuning", (0, 0, 0.0006), (w, h, 0.0012), 0)
            st = w / n
            for i in range(-1, n + 1):
                x = -w / 2 + st * i
                pts = [(x, -h / 2), (x + st * 0.5, -h / 2), (x + st * 0.5 + h, h / 2), (x + h, h / 2)]
                q = _potong_x(pts, -w / 2, w / 2)
                if len(q) >= 3:
                    self.prisma("cat:hitam", q, 0.0006, "z", (0, 0, 0.0014), 0)

    def lampu(self, spec, pos, r=0.014, sumbu="z", kerah="baja:krom"):
        """lampu tanda berkerah; lensa memakai bahan menyala Godot"""
        d = Vector({"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[sumbu])
        p = Vector(pos)
        self.silinder(kerah, p + d * 0.003, r * 1.35, 0.006, sumbu, 0.001, 24)
        self.silinder(spec, p + d * 0.0085, r, 0.007, sumbu, 0.002, 16)


def _potong_x(pts, a, b):
    for batas, sg in ((a, 1), (b, -1)):
        hasil = []
        for i in range(len(pts)):
            p, q = pts[i - 1], pts[i]
            dp, dq = (p[0] - batas) * sg, (q[0] - batas) * sg
            if (dp >= 0) != (dq >= 0):
                t = dp / (dp - dq)
                hasil.append((batas, p[1] + (q[1] - p[1]) * t))
            if dq >= 0:
                hasil.append(q)
        pts = hasil
        if len(pts) < 3:
            return []
    return pts


def bangun(nama, col, ringan, jarak=JARAK):
    hp.LOD = ringan
    m = ItemModul(nama, col, ringan, jarak)
    ITEM[nama][0](m)
    return m
