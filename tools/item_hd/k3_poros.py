"""Menulis k3_poros.json: letak poros tiap bagian k3 pada badannya, titik pasang benda lain, dan letak benda terpasang.
Semua dalam ruang Godot benda induk (meter; putaran derajat urutan YXZ, sama dengan rotation_degrees dan ItemModel.pasang).
pakai: blender -b --factory-startup -P k3_poros.py"""
import bpy, sys, os, json, math
from mathutils import Matrix, Vector
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import alat, k3_alat, k3_a, k3_b, k3_c, k3_d
from k3_tangan_pose import POSE


def rakitan():
    """benda terpasang: (induk, benda) -> matriks"""
    F, P = Matrix.Rotation(math.pi, 4, "Y"), k3_alat.POROS
    R = lambda s, a: Matrix.Rotation(math.radians(a), 4, s)
    T = lambda *v: Matrix.Translation(Vector(v))
    out = {}
    out["k3_p9", "k3_magasin"] = R("X", k3_a.MIRING) @ T(0, -0.016, -0.001) @ (F @ T(0, 0.0114, 0) @ R("Z", 90)).inverted()
    out["k3_sg4", "k3_popor"] = T(0, 0.061, 0.0495) @ (F @ T(-0.127, 0.019, -0.0435) @ R("Y", 90) @ R("Z", -90)).inverted()
    for s in ("k3_segel_aman", "k3_segel_ratih", "k3_segel_teknik"):
        out["k3_segel_soket", s] = T(*P["k3_segel_soket"]["@" + s[3:]][0]) @ R("X", -90)
    tegak = Matrix(((0, 0, -1, 0), (1, 0, 0, 0), (0, -1, 0, 0), (0, 0, 0, 1)))
    out["k3_sekering_soket", "k3_sekering"] = T(*P["k3_sekering_soket"]["@sekering"][0]) @ tegak @ T(0, -0.0255, 0)
    return out


def letak(M):
    p, e = M.to_translation(), M.to_3x3().to_euler("ZXY")
    return {"pos": [round(v, 4) + 0.0 for v in p], "rot": [round(math.degrees(v), 2) + 0.0 for v in e]}


def isi_poros():
    col = bpy.data.collections.new("p")
    for n in sorted(alat.ITEM):
        if n.startswith("k3_") and n != "k3_karang":
            alat.bangun(n, col, True)
            for o in list(col.objects):
                bpy.data.objects.remove(o)


if __name__ == "__main__":
    isi_poros()
    d = {}
    for n, p in sorted(k3_alat.POROS.items()):
        b = {k: v for k, v in p.items() if k[0] != "@"}
        t = {k[1:]: v for k, v in p.items() if k[0] == "@"}
        if b or t:
            d[n] = {"poros": b, **({"titik": t} if t else {})}
    for (a, b), M in rakitan().items():
        d[a].setdefault("terpasang", {})[b] = letak(M)
    for n, p in POSE.items():
        d.setdefault(n, {})["tangan"] = [{"bagian": x, "benda": y, "pos": list(z)} for x, y, z in p["tangan"]]
        d[n]["kamera"] = {k: {"pos": list(p[k][0]), "rot": list(p[k][1])} for k in ("siap", "bidik") if k in p}
    json.dump(d, open(os.path.join(HERE, "k3_poros.json"), "w"), indent=1)
    print("POROS", len(d))
