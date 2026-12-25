"""Perabot peta V3: sayap hunian, karantina, dek mesin, dan sarang. Depan = +Z, asal = tengah alas di lantai."""
import math
from mathutils import Vector
import hp
from m_b import meter
from m_c import flens, roda, _tangki

M = {}


def modul(f):
    M[f.__name__] = f
    return f


# ------------------------------------------------------------------ bahan tambahan
def _organik(nama, a, b, kasar=.42, bintil=22):
    n = hp.N(nama)
    urat = n.ramp(n.noise(5.5, 8, .7), .44, .58)
    w = n.campur(urat, hp.srgb(a), hp.srgb(b))
    w = n.campur(n.math("MULTIPLY", n.celah(.16), .85), w, hp.srgb(0x120808))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(17), .58, .7), .5), w, hp.srgb(0xA08A72))
    nor = n.bump(n.noise(bintil, 6, .6), .8, .02)
    nor = n.bump(n.noise(90, 3), .25, .003, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(9), .4), kasar - .2), 0.0, nor)


_mat_asli = hp.mat


def mat(spec):
    if spec not in hp._MAT:
        nm = "nv_" + spec.replace(":", "_")
        if spec == "daging":
            hp._MAT[spec] = _organik(nm, 0x4A1F1C, 0x2A1518)
        elif spec == "daging:pucat":
            hp._MAT[spec] = _organik(nm, 0x8A6A58, 0x5A3430, .34, 14)
        elif spec == "daging:urat":
            hp._MAT[spec] = _organik(nm, 0x611B1A, 0x35100F, .3, 30)
        elif spec == "sprei":
            hp._MAT[spec] = hp.m_lunak(nm, 0x9FA49C, .85, 150, .3)
        elif spec == "sprei:kusam":
            hp._MAT[spec] = hp.m_lunak(nm, 0x7B7566, .88, 150, .35)
    return _mat_asli(spec)


hp.mat = mat


def _baut4(m, x, y, z, dx, dy, r=.008, w="baja"):
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.baut(w, (x + sx * dx, y + sy * dy, z), r, "z", False)


def _kasur(m, y, z=0.0, kusut=False, L=1.9, W=.78):
    m.kerut(m.kotak("sprei:kusam", (0, y + .065, z), (L, .13, W), .035, seg=4), .008, 7, 5)
    b = m.kotak("sprei", (-L / 2 + .24, y + .165, z + .01), (.38, .11, W * .72), .05, (0, 0, 5), 5)
    m.kerut(b, .016, 9, 4)
    if kusut:
        for x, zz, sx, r in ((.32, .1, .8, 8), (.05, -.12, .46, -16), (.62, .02, .5, 22)):
            m.kerut(m.kotak("kanvas:hijau", (x, y + .155, z + zz), (sx, .07, W * .72), .033, (0, r, 3), 4), .035, 7, 5)
    else:
        m.kerut(m.kotak("kanvas:biru", (.22, y + .137, z), (1.42, .05, W + .035), .022, seg=3), .009, 6, 5)
        m.kerut(m.kotak("sprei", (-.42, y + .158, z), (.2, .035, W + .04), .015), .006, 8, 4)


# ------------------------------------------------------------------ hunian
@modul
def ranjang_susun(m):
    # ranjang pipa dua tingkat 2,05 x 0,92, punggung di -Z, tangga di ujung +X
    P = "cat:abu"
    for x in (-1.0, 1.0):
        for z in (-.42, .42):
            m.silinder(P, (x, .88, z), .024, 1.72, "y", .003)
            m.profil("karet", (x, 0, z), [(.032, 0), (.034, .02), (.027, .045)], 20)
            m.bola(P, (x, 1.745, z), .027, .018, .027, 20, 12)
        for y in (.5, 1.42, 1.66):
            m.silinder(P, (x, y, 0), .018, .84, "z", .002)
    for y in (.34, 1.24):
        for z in (-.42, .42):
            m.kotak(P, (0, y, z), (1.98, .07, .03), .005)
        for k in range(9):
            m.kotak("baja:tua", (-.88 + k * .22, y - .018, 0), (.045, .008, .82), .001)
    m.silinder(P, (-.2, 1.56, .42), .016, 1.56, "x", .002)
    m.pipa(P, [(.58, 1.56, .42), (.58, 1.4, .42), (.58, 1.27, .42)], .016)
    for z in (.2, .42):
        m.silinder(P, (1.055, .82, z), .013, 1.5, "y", .002)
    for k in range(5):
        m.silinder("baja", (1.055, .3 + k * .26, .31), .011, .22, "z", .001)
    for y in (.34, 1.24):
        m.kotak(P, (1.028, y, .31), (.05, .03, .26), .003)
    _kasur(m, .372, 0, True)
    _kasur(m, 1.272)
    m.kerut(m.kotak("kanvas:hijau", (.5, .78, .452), (.5, .82, .018), .008, (2, 0, 0)), .02, 5, 5)     # handuk di rel atas
    m.kotak("cat:gelap", (-.7, .1, .12), (.5, .2, .46), .012)                                              # peti pribadi di kolong
    m.kotak("baja", (-.7, .13, .355), (.07, .05, .014), .003)


@modul
def meja_polos(m):
    # meja kerja baja 1,5 x 0,68, bidang atas kosong untuk barang; laci di kanan
    m.kotak("baja:gelap", (0, .745, 0), (1.5, .035, .68), .01, seg=4)
    m.kotak("cat:muda", (.47, .37, -.01), (.46, .7, .58), .008)
    m.kotak("cat:gelap", (.47, .02, -.01), (.42, .04, .52), .003)
    for y in (.6, .4, .17):
        h = .17 if y > .2 else .25
        m.kotak("cat:muda", (.47, y, .29), (.42, h, .02), .006)
        m.kotak("baja", (.47, y + .03, .306), (.13, .016, .018), .005)
    for z in (-.29, .27):
        m.kotak("cat:gelap", (-.7, .365, z), (.05, .725, .05), .006)
        m.kotak("karet", (-.7, .008, z), (.06, .016, .06), .003)
    m.kotak("cat:gelap", (-.7, .2, -.01), (.04, .04, .54), .005)
    m.kotak("cat:gelap", (-.22, .52, -.29), (.95, .4, .02), .004)


@modul
def rak_dinding(m):
    # rak dinding dua papan 1,2 x 0,28 (z 0 = muka dinding, y 0 = papan bawah)
    for y in (0, .42):
        m.kotak("baja", (0, y - .012, .15), (1.2, .024, .28), .005)
        m.kotak("cat:gelap", (0, y + .006, .285), (1.2, .05, .014), .004)
        for x in (-.46, .46):
            m.prisma("cat:gelap", [(.006, y - .024), (.24, y - .024), (.24, y - .045), (.03, y - .17), (.006, y - .17)], .022, "x", (x, 0, 0), .003)
    for x in (-.46, .46):
        m.kotak("cat:gelap", (x, .13, .008), (.05, .72, .016), .003)
        for yy in (-.18, .3, .46):
            m.baut("baja", (x, yy, .016), .008, "z", False)


@modul
def nakas(m):
    m.kotak("cat:olive", (0, .3, 0), (.46, .54, .4), .008)
    m.kotak("cat:gelap", (0, .015, 0), (.42, .03, .36), .003)
    m.kotak("cat:gelap", (0, .585, 0), (.5, .03, .44), .008)
    for y in (.46, .28, .11):
        m.kotak("cat:olive", (0, y, .205), (.41, .16, .018), .006)
        m.kotak("baja", (0, y + .02, .222), (.12, .014, .018), .004)
    m.silinder("baja:gelap", (-.12, .61, -.06), .06, .018, "y", .004)                 # lampu baca padam
    m.pipa("baja:krom", [(-.12, .62, -.06), (-.12, .8, -.1), (-.06, .92, -.02)], .008, .08)
    m.profil("cat:hijau", (-.05, .86, 0), [(.075, 0), (.06, .05), (.025, .085), (.018, .1)], 32, rot=(18, 0, -12))
    m.kotak("kertas", (-.13, .606, .12), (.13, .01, .16), .002, (0, 14, 0))


@modul
def meja_makan(m):
    # meja kantin baja 1,8 x 0,8 dengan nampan dan gelas tertinggal
    m.kotak("baja", (0, .745, 0), (1.8, .032, .8), .012, seg=4)
    m.kotak("cat:gelap", (0, .705, 0), (1.62, .05, .62), .006)
    for x in (-.68, .68):
        m.kotak("cat:abu", (x, .37, 0), (.07, .66, .07), .008)
        m.kotak("cat:abu", (x, .03, 0), (.08, .045, .68), .012)
        m.kotak("cat:abu", (x, .67, 0), (.08, .04, .6), .008)
        for z in (-.28, .28):
            m.baut("baja:tua", (x, .053, z), .012, "y")
    m.silinder("cat:abu", (0, .2, 0), .022, 1.3, "x", .003)
    for x, z, r in ((-.45, .16, 6), (.38, -.18, 172)):
        with m.grup((x, .762, z), (0, r, 0)):
            m.kotak("plastik:olive", (0, .008, 0), (.42, .012, .3), .005)
            for s in (-1, 1):
                m.kotak("plastik:olive", (0, .02, s * .145), (.42, .018, .012), .004)
                m.kotak("plastik:olive", (s * .205, .02, 0), (.012, .018, .3), .004)
            m.profil("cat:putih", (-.07, .014, .01), [(.05, 0), (.085, .018), (.088, .024), (.08, .022), (.045, .006)], 36)
            m.profil("baja", (.13, .014, -.06), [(.03, 0), (.036, .008), (.036, .085), (.032, .086), (.029, .012)], 28)
            m.kotak("baja:krom", (.1, .018, .07), (.17, .004, .018), .001, (0, 12, 0))
    m.profil("baja", (.72, .762, .2), [(.04, 0), (.042, .1), (.03, .13), (.03, .15), (.022, .152)], 28)


@modul
def bangku(m):
    m.kotak("baja", (0, .44, 0), (1.8, .03, .32), .012, seg=4)
    m.kotak("cat:gelap", (0, .41, 0), (1.6, .035, .2), .005)
    for x in (-.68, .68):
        m.kotak("cat:abu", (x, .22, 0), (.06, .38, .06), .008)
        m.kotak("cat:abu", (x, .022, 0), (.07, .04, .32), .01)
        m.baut("baja:tua", (x, .042, .12), .01, "y")
        m.baut("baja:tua", (x, .042, -.12), .01, "y")


@modul
def dapur_kompor(m):
    # kompor kapal empat tungku dengan oven dan panci
    m.kotak("baja", (0, .48, 0), (1.2, .8, .72), .008)
    m.kotak("cat:gelap", (0, .04, -.02), (1.12, .08, .62), .004)
    m.kotak("baja:gelap", (0, .895, 0), (1.22, .035, .76), .008)
    m.kotak("baja", (0, 1.02, -.355), (1.2, .22, .03), .006)
    for x in (-.3, .3):
        for z in (-.17, .17):
            m.torus("baja:gelap", (x, .925, z), .1, .008, 36, 8)
            m.profil("baja:tua", (x, .912, z), [(.05, 0), (.052, .016), (.035, .022)], 28)
            for k in range(4):
                a = k * math.pi / 2 + .78
                m.kotak("baja:gelap", (x + math.cos(a) * .1, .932, z + math.sin(a) * .1), (.12, .012, .012), .003, (0, -math.degrees(a), 0))
    m.silinder("baja", (0, .935, .372), .012, 1.12, "x", .002)
    for x in (-.52, .52):
        m.kotak("baja", (x, .925, .37), (.02, .04, .03), .004)
    m.kotak("baja:gelap", (-.16, .46, .368), (.8, .52, .03), .012)
    m.kotak("kaca:kotor", (-.16, .5, .387), (.5, .24, .008), .003)
    m.silinder("baja:krom", (-.16, .67, .42), .012, .62, "x", .002)
    for x in (-.44, .12):
        m.kotak("baja:krom", (x, .67, .4), (.02, .03, .05), .004)
    for k in range(5):
        y = .74 - k * .125
        m.silinder("cat:hitam", (.42, y, .375), .03, .035, "z", .006, 28)
        m.kotak("cat:putih", (.42, y + .012, .395), (.004, .022, .004), .001)
    m.profil("baja", (-.3, .94, -.17), [(.12, 0), (.135, .012), (.135, .18), (.142, .186), (.13, .188), (.127, .02)], 48)      # panci
    for s in (-1, 1):
        m.pipa("baja:gelap", [(-.3 + s * .135, 1.08, -.2), (-.3 + s * .175, 1.085, -.2), (-.3 + s * .175, 1.085, -.14), (-.3 + s * .135, 1.08, -.14)], .007, .02)
    m.profil("baja:gelap", (.3, .94, .17), [(.09, 0), (.13, .035), (.134, .04), (.124, .037), (.085, .008)], 48)             # wajan
    m.pipa("kayu:tua", [(.41, .972, .2), (.5, .99, .24), (.57, 1.0, .27)], .013)


@modul
def dapur_bak(m):
    # meja saji dengan bak cuci ganda, keran angsa, dan rak bawah berpintu
    m.kotak("cat:muda", (0, .47, 0), (1.76, .76, .62), .006)
    m.kotak("cat:gelap", (0, .045, -.02), (1.7, .09, .54), .004)
    for x, w in ((-.77, .26), (.77, .26)):
        m.kotak("baja", (x, .895, 0), (w, .035, .7), .008)
    m.kotak("baja", (.24, .895, 0), (.05, .035, .5), .004)
    for z in (-.3, .3):
        m.kotak("baja", (.1, .895, z), (1.42, .035, .1), .006)
    for x in (-.21, .45):
        m.kotak("baja", (x, .895, 0), (.1, .034, .5), .004) if x < 0 else None
    for x0, x1 in ((-.64, -.26), (-.16, .215), (.265, .64)):
        cx, w = (x0 + x1) / 2, x1 - x0
        m.kotak("baja:tua", (cx, .7, 0), (w, .02, .5), .004)
        for s in (-1, 1):
            m.kotak("baja", (cx, .79, s * .243), (w, .19, .014), .003)
            m.kotak("baja", (cx + s * (w / 2 - .007), .79, 0), (.014, .19, .48), .003)
        m.silinder("baja:gelap", (cx, .712, 0), .035, .006, "y", .001)
    m.kotak("baja", (0, 1.05, -.335), (1.76, .28, .022), .005)
    m.silinder("baja:krom", (-.21, .93, -.27), .026, .05, "y", .005)
    m.pipa("baja:krom", [(-.21, .94, -.27), (-.21, 1.22, -.27), (-.21, 1.28, -.14), (-.21, 1.17, -.06)], .013, .08)
    for s in (-1, 1):
        m.silinder("baja:krom", (-.21 + s * .1, .94, -.27), .014, .06, "y", .003)
        m.kotak("baja:krom", (-.21 + s * .115, .975, -.255), (.07, .012, .018), .004, (0, s * -20, 0))
    for k, x in enumerate((-.66, -.22, .22, .66)):
        m.kotak("cat:muda", (x, .47, .318), (.41, .66, .02), .008)
        m.kotak("baja", (x + (.14 if k % 2 == 0 else -.14), .68, .334), (.014, .12, .016), .004)
    for k in range(4):         # piring bertumpuk
        m.profil("cat:putih", (.78, .914 + k * .012, .02), [(.06, 0), (.11, .016), (.112, .02), (.1, .018)], 36)
    m.kotak("kayu:muda", (-.77, .925, .06), (.22, .02, .34), .006, (0, 6, 0))


@modul
def kulkas(m):
    m.kotak("cat:putih", (0, 1.0, -.02), (.86, 1.9, .7), .02, seg=4)
    m.kotak("cat:gelap", (0, .04, -.02), (.78, .08, .6), .004)
    for y, h in ((1.53, .78), (.6, 1.0)):
        m.kotak("cat:putih", (0, y, .36), (.84, h, .06), .016, seg=4)
        m.kotak("karet", (0, y, .328), (.8, h - .03, .012), .002)
        m.pipa("baja:krom", [(-.33, y - .18, .388), (-.33, y - .18, .44), (-.33, y + .18, .44), (-.33, y + .18, .388)], .012, .03)
        for s in (-1, 1):
            m.kotak("baja", (.4, y + s * (h / 2 - .1), .365), (.05, .07, .07), .006)
    m.kotak("baja:gelap", (.2, 1.82, .394), (.22, .06, .008), .002)
    for k in range(6):
        m.kotak("cat:gelap", (0, .13 + k * .001, .334), (.7, .004, .01), .001)
    m.kotak("kertas", (.1, 1.5, .393), (.16, .22, .003), .001, (0, 0, 4))
    m.kotak("plastik:merah", (.1, 1.6, .397), (.03, .03, .006), .003)


# ------------------------------------------------------------------ klinik
@modul
def ranjang_klinik(m):
    P = "cat:putih"
    for z in (-.38, .38):
        m.silinder(P, (0, .5, z), .022, 1.94, "x", .003)
        for x in (-.8, .8):
            m.silinder(P, (x, .3, z), .018, .4, "y", .002)
            m.silinder("baja", (x, .1, z), .012, .06, "y", .001)
            m.silinder("karet", (x, .06, z), .06, .032, "z", .008, 32)
            m.silinder("baja", (x, .06, z), .024, .04, "z", .002, 20)
    for x in (-.8, .8):
        m.silinder(P, (x, .26, 0), .014, .74, "z", .002)
    for x, h in ((-.99, .98), (.99, .82)):
        m.pipa(P, [(x, .45, -.4), (x, h, -.4), (x, h, .4), (x, .45, .4)], .018, .09)
        m.kotak("cat:muda", (x, h - .17, 0), (.014, .24, .7), .005)
    m.kotak("baja:tua", (.33, .515, 0), (1.26, .012, .74), .003)
    m.kerut(m.kotak("sprei", (.33, .578, 0), (1.28, .11, .76), .035, seg=4), .008, 8, 5)
    with m.grup((-.31, .52, 0), (0, 0, -32)):
        m.kotak("baja:tua", (-.33, .0, 0), (.68, .012, .74), .003)
        m.kerut(m.kotak("sprei", (-.34, .062, 0), (.68, .11, .76), .035, seg=4), .008, 8, 5)
        m.kerut(m.kotak("sprei:kusam", (-.46, .15, .02), (.34, .1, .52), .046, (0, 4, 0), 5), .014, 9, 4)
    m.kerut(m.kotak("kanvas:biru", (.62, .655, .06), (.62, .05, .74), .022, (0, 6, 0), 4), .03, 7, 5)
    for x in (-.1, .3, .7):
        m.silinder("baja", (x, .64, .42), .007, .26, "y", .001)
    m.silinder("baja", (.3, .77, .42), .01, .86, "x", .002)
    m.silinder("baja", (.3, .54, .42), .008, .86, "x", .002)
    m.silinder("baja:krom", (-.93, 1.25, -.44), .009, 1.5, "y", .001)       # tiang infus
    m.pipa("baja:krom", [(-1.02, 1.95, -.44), (-1.0, 2.0, -.44), (-.86, 2.0, -.44), (-.84, 1.95, -.44)], .006, .02)
    m.kotak("cat:putih", (-.93, .52, -.42), (.05, .05, .07), .006)
    m.kotak("kaca:kotor", (-.85, 1.84, -.44), (.1, .19, .025), .01)


@modul
def lemari_obat(m):
    P = "cat:putih"
    m.kotak(P, (0, .42, 0), (1.0, .74, .42), .008)
    m.kotak("cat:gelap", (0, .025, 0), (.94, .05, .36), .004)
    for x in (-.49, .49):
        m.kotak(P, (x, 1.36, 0), (.022, 1.14, .4), .004)
    m.kotak(P, (0, 1.94, 0), (1.02, .035, .42), .006)
    m.kotak("cat:muda", (0, 1.36, -.196), (.96, 1.12, .012), .002)
    for x in (-.245, .245):
        m.kotak(P, (x, .42, .218), (.47, .66, .02), .008)
        m.kotak("baja:krom", (x + (.17 if x < 0 else -.17), .6, .234), (.016, .1, .016), .004)
        for y in (.815, 1.9):
            m.kotak(P, (x, y, .2), (.476, .05, .02), .004)
        for s in (-1, 1):
            m.kotak(P, (x + s * .218, 1.36, .2), (.04, 1.1, .02), .004)
        m.kotak("kaca", (x, 1.36, .2), (.4, 1.05, .006), 0)
    r = m.rng
    for y in (.8, 1.09, 1.38, 1.67):
        m.kotak("baja", (0, y, -.01), (.955, .01, .36), .002)
        x = -.42
        while x < .42:
            j = r.random()
            if j < .24:
                m.kotak(r.choice(("cat:putih", "kardus", "cat:merah")), (x + .02, y + .05, -.02), (.09, .09, .12), .003, (0, r.uniform(-14, 14), 0))
                x += .13
            elif j < .8:
                t, R = r.uniform(.09, .17), r.uniform(.022, .036)
                m.profil(r.choice(("plastik:oranye", "plastik:putih", "baja:tua", "plastik:hijau")), (x, y + .005, r.uniform(-.09, .06)), [(R, 0), (R, t * .72), (R * .5, t * .84), (R * .55, t)], 20)
                x += R * 2 + .025
            else:
                x += .1
    m.kotak("cat:merah", (0, 1.985, .04), (.24, .05, .02), .002)


@modul
def wastafel(m):
    # wastafel keramik di dinding (z 0 = muka dinding) dengan cermin retak
    m.kotak("cat:putih", (0, 1.02, .012), (.62, .3, .02), .004)
    m.kotak("cat:putih", (0, .84, .23), (.56, .05, .06), .02, seg=4)
    m.kotak("cat:putih", (0, .84, .42), (.56, .05, .05), .02, seg=4)
    for s in (-1, 1):
        m.kotak("cat:putih", (s * .255, .84, .23), (.05, .05, .42), .02, seg=4)
    m.kotak("cat:putih", (0, .84, .06), (.56, .05, .12), .015, seg=4)
    m.profil("cat:putih", (0, .66, .26), [(.05, 0), (.12, .02), (.2, .1), (.235, .17), (.225, .172), (.19, .11), (.1, .035)], 40, tutup=False)
    m.silinder("baja:krom", (0, .668, .26), .05, .012, "y", .002)
    m.pipa("baja:krom", [(0, .67, .26), (0, .52, .26), (0, .47, .2), (0, .52, .13), (0, .52, .0)], .018, .05)
    m.pipa("baja:krom", [(0, .86, .07), (0, .98, .07), (0, .98, .2), (0, .94, .21)], .013, .05)
    for s in (-1, 1):
        m.silinder("baja:krom", (s * .12, .89, .07), .014, .06, "y", .003)
        m.silinder("baja:krom", (s * .12, .925, .07), .026, .016, "y", .004, 6)
    m.kotak("baja", (0, 1.5, .012), (.5, .6, .022), .005)
    m.kotak("baja:krom", (0, 1.5, .026), (.46, .56, .006), .001)
    m.kotak("baja", (0, 1.18, .07), (.5, .012, .12), .003)
    m.profil("cat:toska", (.16, 1.187, .07), [(.028, 0), (.034, .01), (.034, .08), (.029, .081), (.027, .01)], 24)


# ------------------------------------------------------------------ karantina
@modul
def meja_lab(m):
    # meja laboratorium 2,0 x 0,75 dengan bak, mikroskop, dan tabung
    m.kotak("cat:muda", (0, .46, -.02), (1.94, .76, .62), .006)
    m.kotak("cat:gelap", (0, .045, -.04), (1.86, .09, .54), .004)
    m.kotak("baja:gelap", (0, .885, 0), (2.0, .05, .76), .01, seg=4)
    for k in range(4):
        x = -.72 + k * .48
        if k in (1, 2):
            m.kotak("cat:putih", (x, .46, .298), (.45, .68, .018), .006)
            m.kotak("baja", (x + (.16 if k == 1 else -.16), .68, .314), (.014, .1, .016), .004)
        else:
            for y in (.69, .46, .23):
                m.kotak("cat:putih", (x, y, .298), (.45, .21, .018), .006)
                m.kotak("baja", (x, y + .03, .314), (.13, .014, .016), .004)
    for x in (-.95, .95):
        m.silinder("baja", (x, 1.2, -.33), .013, .6, "y", .002)
    m.kotak("baja", (0, 1.42, -.26), (1.94, .02, .2), .004)
    r = m.rng
    for k in range(9):
        x = -.85 + k * .21 + r.uniform(-.03, .03)
        t = r.uniform(.12, .22)
        R = r.uniform(.03, .045)
        m.profil(r.choice(("plastik:oranye", "kaca:kotor", "plastik:hijau", "cat:putih")), (x, 1.43, -.26), [(R, 0), (R, t * .65), (R * .4, t * .82), (R * .45, t)], 22)
    with m.grup((-.5, .91, .02), (0, 18, 0)):              # mikroskop
        m.kotak("cat:gelap", (0, .02, 0), (.15, .04, .2), .012)
        m.pipa("cat:putih", [(0, .03, -.07), (0, .2, -.09), (0, .3, -.03)], .02, .08)
        m.kotak("baja:gelap", (0, .12, .02), (.12, .014, .12), .003)
        m.silinder("baja:krom", (0, .2, .02), .018, .08, "y", .003)
        m.silinder("cat:putih", (0, .3, .015), .026, .13, "y", .005, rot=(28, 0, 0))
        m.silinder("cat:hitam", (0, .385, .06), .019, .05, "y", .003, rot=(28, 0, 0))
        for s in (-1, 1):
            m.silinder("cat:hitam", (s * .035, .13, -.08), .018, .02, "x", .003)
    with m.grup((.32, .91, .1)):                              # rak tabung reaksi
        for y in (.02, .1):
            m.kotak("kayu:muda", (0, y, 0), (.3, .012, .07), .002)
        for s in (-1, 1):
            m.kotak("kayu:muda", (s * .144, .055, 0), (.012, .11, .07), .002)
        for k in range(6):
            m.silinder("kaca:kotor", (-.11 + k * .044, .1, 0), .012, .15, "y", .003, 16)
    m.kotak("kertas", (.02, .918, .17), (.21, .012, .29), .002, (0, -12, 0))
    m.profil("baja", (.75, .91, -.02), [(.07, 0), (.074, .01), (.074, .09), (.07, .09), (.068, .012)], 32)


@modul
def lemari_asam(m):
    # lemari uap: badan tinggi, kaca geser, cerobong
    P = "cat:putih"
    m.kotak(P, (0, .44, -.02), (1.5, .8, .74), .008)
    m.kotak("cat:gelap", (0, .025, -.04), (1.42, .05, .66), .004)
    m.kotak("baja:gelap", (0, .865, 0), (1.52, .05, .8), .008)
    for s in (-1, 1):
        m.kotak(P, (s * .72, 1.5, 0), (.07, 1.22, .76), .008)
    m.kotak(P, (0, 1.5, -.36), (1.4, 1.22, .04), .004)
    m.kotak(P, (0, 2.2, 0), (1.52, .2, .8), .01)
    m.kotak("kaca:kotor", (0, 1.72, .35), (1.36, .62, .01), 0)
    m.kotak("baja", (0, 1.41, .36), (1.36, .03, .035), .006)
    m.silinder("baja", (0, 2.42, -.1), .15, .26, "y", .004)
    flens(m, (0, 2.32, -.1), .2, .03, "y", "baja", 8)
    for k in (-1, 1):
        m.kotak(P, (k * .36, .44, .358), (.68, .7, .02), .008)
        m.kotak("baja", (-k * .06 + k * .1, .64, .376), (.016, .12, .016), .004)
    for k in range(4):
        m.silinder(("plastik:kuning", "plastik:biru", "plastik:merah", "plastik:hijau")[k], (-.5 + k * .13, 2.2, .405), .022, .03, "z", .005, 24)
    m.kotak("cat:hitam", (.45, 2.2, .403), (.26, .1, .01), .003)
    m.profil("kaca:kotor", (-.3, .89, -.05), [(.09, 0), (.1, .02), (.03, .16), (.03, .22), (.036, .225)], 32)
    m.profil("plastik:oranye", (.25, .89, -.12), [(.07, 0), (.075, .02), (.075, .2), (.03, .25), (.032, .29)], 32)
    m.kotak("baja:tua", (-.02, .9, .08), (.3, .02, .22), .004)


@modul
def tabung_sampel(m):
    # tangki sampel ramping untuk ruang berplafon 3,4 m (pipa atas menembus plafon)
    _tangki(m, .5, 2.2)


def _laci(m, buka):
    P = "baja"
    m.kotak("cat:gelap", (0, 1.05, -.03), (2.4, 2.1, .86), .006)
    for x in (-1.185, -.4, .4, 1.185):
        m.kotak(P, (x, 1.06, .41), (.05 if abs(x) > 1 else .06, 2.06, .06), .006)
    for y in (.06, .72, 1.38, 2.06):
        m.kotak(P, (0, y, .411), (2.38, .08, .058), .006)
    for i, x in enumerate((-.79, 0, .79)):
        for j, y in enumerate((.39, 1.05, 1.72)):
            terbuka = buka and (i, j) == (1, 1)
            z = 1.42 if terbuka else .43
            m.kotak(P, (x, y, z), (.7, .57, .06), .014, seg=4)
            m.kotak("karet", (x, y, z - .035), (.66, .53, .014), .002)
            m.kotak("baja:krom", (x + .22, y, z + .06), (.05, .2, .02), .008)
            for s in (-1, 1):
                m.kotak("baja:krom", (x + .22, y + s * .08, z + .04), (.035, .03, .03), .005)
                m.kotak("baja:gelap", (x - .33, y + s * .18, z + .034), (.05, .07, .02), .005)
            m.kotak("kertas", (x - .08, y + .14, z + .033), (.17, .09, .004), .001)
            if terbuka:
                m.kotak("cat:hitam", (x, y, .39), (.68, .55, .04), 0)
                m.kotak(P, (x, y - .2, .92), (.6, .025, 1.0), .006)
                for s in (-1, 1):
                    m.kotak(P, (x + s * .3, y - .17, .92), (.022, .08, 1.0), .004)
                m.kerut(m.kotak("sprei", (x, y - .09, .93), (.48, .2, .92), .09, seg=5), .03, 5, 6)


@modul
def laci_jenazah(m):
    _laci(m, False)


@modul
def laci_jenazah_buka(m):
    _laci(m, True)


@modul
def meja_otopsi(m):
    P = "baja"
    m.kotak(P, (0, .87, 0), (2.06, .02, .74), .004)
    for z in (-.38, .38):
        m.kotak(P, (0, .895, z), (2.1, .06, .03), .01)
    for x in (-1.04, 1.04):
        m.kotak(P, (x, .895, 0), (.03, .06, .76), .01)
    for k in range(7):
        m.kotak("baja:tua", (-.75 + k * .25, .886, 0), (.014, .012, .66), .003)
    m.kotak(P, (-.55, .44, 0), (.4, .84, .42), .015)
    m.kotak(P, (.6, .44, 0), (.3, .84, .36), .015)
    m.kotak("cat:gelap", (0, .03, 0), (1.7, .06, .5), .008)
    m.pipa("baja:krom", [(.94, .9, -.3), (.94, 1.25, -.3), (.8, 1.3, -.22), (.72, 1.2, -.16)], .014, .08)
    m.silinder("baja:gelap", (.9, .883, 0), .045, .012, "y", .002)
    m.pipa(P, [(.9, .87, 0), (.9, .3, 0), (.72, .16, 0)], .03, .08)
    m.kerut(m.kotak("sprei:kusam", (-.35, .935, .04), (1.0, .07, .62), .03, (0, 4, 0), 4), .035, 6, 5)
    m.kotak(P, (.55, .905, .18), (.34, .015, .22), .004)
    for k in range(4):
        m.kotak("baja:krom", (.45 + k * .06, .917, .18), (.012, .006, .16), .001, (0, 6 - k * 5, 0))


@modul
def rak_senjata(m):
    # rak dinding gudang senjata: bilah penahan kosong, dua tombak tersisa, laci amunisi
    m.kotak("cat:olive", (0, 1.0, -.17), (1.6, 2.0, .05), .008)
    for s in (-1, 1):
        m.kotak("cat:olive", (s * .785, 1.0, .0), (.04, 2.0, .38), .008)
    m.kotak("cat:olive", (0, 1.98, 0), (1.6, .04, .4), .008)
    m.kotak("cat:olive", (0, .24, .0), (1.54, .42, .36), .006)
    m.kotak("cat:gelap", (0, .02, 0), (1.5, .04, .3), .003)
    for x in (-.51, 0, .51):
        m.kotak("cat:olive", (x, .25, .19), (.48, .34, .02), .008)
        m.kotak("baja", (x, .33, .207), (.14, .018, .02), .005)
        m.kotak("kertas", (x, .24, .202), (.14, .05, .003), .001)
    m.kotak("karet", (0, .465, .02), (1.5, .03, .3), .006)
    for y, d in ((1.5, .1), (1.02, .12)):
        m.kotak("kayu:tua", (0, y, -.1), (1.5, .08, d), .008)
        for k in range(8):
            m.kotak("karet", (-.63 + k * .18, y, -.035), (.05, .07, .05), .01)
    for x, w in ((-.54, 0), (.36, 1)):
        m.silinder("baja:gelap", (x, 1.1, .02), .013, 1.24, "y", .002)
        m.profil("baja:krom", (x, 1.7, .02), [(.013, 0), (.03, .03), (.004, .16)], 16)
        m.kotak("karet", (x, .85, .02), (.036, .16, .036), .008)
    m.rantai("baja", (-.72, 1.25, .06), (.1, 1.18, .08), .03, .005)
    m.kotak("baja:kuningan", (.12, 1.14, .08), (.05, .06, .025), .006)
    m.kotak("cat:olive", (.45, .51, .02), (.3, .06, .2), .006, (0, 12, 0))


# ------------------------------------------------------------------ dek mesin
@modul
def turbin(m):
    # turbin uap mendatar: rumah turbin berflensa di kiri, kopling berpelindung, generator bersirip di kanan (4,6 x 2,0)
    m.kotak("beton", (0, .14, 0), (4.6, .28, 1.9), .03)
    for z in (-.66, .66):
        m.kotak("cat:gelap", (0, .36, z), (4.3, .18, .16), .012)
        for k in range(9):
            m.baut("baja:tua", (-2.0 + k * .5, .29, z * 1.18), .026, "y")
    Y0 = 1.12
    m.profil("cat:toska", (-1.05, Y0, 0), [(.42, -.98), (.6, -.94), (.78, -.7), (.8, -.2), (.7, .1), (.6, .45), (.5, .62), (.3, .66)][::1], 56, "x")
    for x, R in ((-1.74, .86), (-1.0, .84), (-.48, .7)):
        m.silinder("cat:toska", (x, Y0, 0), R, .09, "x", .01, 56)
        for k in range(16):
            a = k * math.tau / 16
            m.baut("baja:tua", (x + .045, Y0 + math.sin(a) * (R - .05), math.cos(a) * (R - .05)), .022, "x", False)
    m.kotak("cat:toska", (-1.1, Y0, .0), (1.7, .07, 1.72), .01)           # flensa belah mendatar
    for k in range(8):
        for z in (-.8, .8):
            m.baut("baja:tua", (-1.85 + k * .21, Y0 + .035, z), .024, "y")
    m.kotak("cat:gelap", (-1.1, .52, 0), (1.3, .3, 1.0), .02)
    m.profil("baja:tua", (-1.25, Y0 + .6, 0), [(.27, 0), (.27, .5)], 40)
    flens(m, (-1.25, Y0 + 1.06, 0), .38, .06, "y", "cat:toska", 10)
    m.pipa("baja:tua", [(-1.72, Y0 + .2, .7), (-1.72, Y0 + .2, .98), (-1.72, .5, .98), (-1.72, .28, .98)], .09, .16)
    roda(m, (-1.72, Y0 + .24, 1.16), .17, "z", "cat:merah", 5)
    m.silinder("baja", (-1.72, Y0 + .24, 1.04), .02, .22, "z", .003)
    m.silinder("baja", (-.12, Y0, 0), .11, .8, "x", .006)
    m.prisma("cat:kuning", [(-.34, .5), (-.34, 1.3), (-.2, 1.46), (.2, 1.46), (.34, 1.3), (.34, .5)], .5, "x", (-.1, 0, 0), .02)
    for k in range(4):
        m.kotak("cat:hitam", (-.1, .72 + k * .13, .345), (.36, .03, .01), .004)
    m.silinder("cat:abu", (1.18, Y0, 0), .74, 1.75, "x", .03, 56)
    for k in range(13):
        m.silinder("cat:abu", (.46 + k * .12, Y0, 0), .8, .022, "x", .004, 56)
    for x in (.28, 2.08):
        m.silinder("cat:gelap", (x, Y0, 0), .7, .12, "x", .03, 56)
    for k in range(5):
        m.silinder("cat:hitam", (2.145, Y0, 0), .56 - k * .11, .012, "x", .002, 48)
        m.silinder("cat:gelap", (2.15, Y0, 0), .51 - k * .11, .014, "x", .002, 48)
    m.kotak("cat:gelap", (1.18, .5, 0), (1.5, .3, 1.1), .02)
    m.kotak("cat:abu", (1.2, Y0 + .86, .1), (.7, .28, .5), .02)
    m.kotak("cat:kuning", (1.2, Y0 + .88, .355), (.3, .15, .008), .002)
    for k in range(3):
        m.pipa("karet", [(1.0 + k * .2, Y0 + .92, -.1), (1.0 + k * .2, Y0 + .92, -.7), (1.0 + k * .2, .5, -.92), (1.0 + k * .2, .28, -.92)], .035, .18)
    for x, s in ((-1.45, -40), (-.85, 25)):
        meter(m, x, Y0 + .34, .79, .1, s, "BAR")
    m.kotak("cat:hitam", (-1.15, Y0 + .34, .74), (.9, .28, .08), .01)


@modul
def papan_ukur(m):
    # papan ukur tekanan 2,4 x 2,1: deret jarum, katup kecil, dan pipa tembaga
    m.kotak("cat:gelap", (0, 1.15, -.12), (2.4, 1.9, .1), .012)
    m.kotak("cat:abu", (0, 1.3, -.05), (2.3, 1.3, .05), .008)
    for s in (-1, 1):
        m.kotak("cat:gelap", (s * 1.1, .12, -.05), (.12, .24, .24), .01)
    ang = (-70, 15, 40, -20, 62, -95, 30, 8)
    for k in range(4):
        x = -.84 + k * .56
        meter(m, x, 1.68, -.022, .19, ang[k], "BAR")
        meter(m, x, 1.24, -.022, .13, ang[k + 4], "BAR")
        m.pipa("baja:tembaga", [(x, 1.11, -.02), (x, .8, -.02), (x, .8, -.02), (x, .36, -.02)], .014)
        m.silinder("baja:kuningan", (x, .84, -.02), .03, .07, "y", .006, 6)
        roda(m, (x, .84, .07), .075, "z", ("cat:merah", "cat:biru", "cat:kuning", "cat:merah")[k], 4)
        m.silinder("baja", (x, .84, .03), .01, .09, "z", .001)
        m.kotak("baja:kuningan", (x, 1.44, -.02), (.2, .045, .006), .002)
    m.silinder("baja:tembaga", (0, .36, -.02), .03, 2.1, "x", .004)
    for s in (-1, 1):
        flens(m, (s * 1.05, .36, -.02), .055, .025, "x", "baja:kuningan", 6)
        _baut4(m, s * 1.09, 1.3, -.024, .03, .58, .012)
    m.kotak("cat:abu", (0, .62, .02), (.5, .05, .1), .008)


# ------------------------------------------------------------------ sarang
def _gumpal(m, pos, r, spec="daging", kuat=.12, skala=3.0):
    return m.kerut(m.kerut(m.bola(spec, pos, *r, 48, 32), kuat, skala, 2), kuat * .22, skala * 5, 2)


def _sulur(m, pts, r, spec="daging:urat"):
    m.pipa(spec, pts, r, r * 5)


@modul
def sarang_gumpal(m):
    r = m.rng
    _gumpal(m, (0, .1, 0), (.72, .5, .6))
    _gumpal(m, (.45, .05, .25), (.4, .28, .36), "daging:urat")
    _gumpal(m, (-.42, .06, -.22), (.42, .32, .36), "daging:urat")
    for k in range(9):
        a = k * math.tau / 9 + r.uniform(-.2, .2)
        R = r.uniform(.8, 1.12)
        c, s = math.cos(a), math.sin(a)
        _sulur(m, [(c * .35, .42, s * .3), (c * .62, .26, s * .55), (c * R * .85, .05, s * R * .85), (c * R, -.01, s * R)], r.uniform(.022, .05))
    for k in range(7):
        a = r.uniform(0, math.tau)
        d = r.uniform(.1, .5)
        _gumpal(m, (math.cos(a) * d, .52 - d * .35, math.sin(a) * d), (.09, .1, .09), "daging:pucat", .02, 9)


@modul
def sarang_telur(m):
    r = m.rng
    _gumpal(m, (0, 0, 0), (.62, .16, .52), "daging", .06, 4)
    titik = [(0, 0, .15), (.27, .12, .12), (-.27, .08, .13), (.1, .3, .11), (-.14, -.28, .13), (.3, -.22, .1), (-.38, -.16, .09)]
    for x, z, R in titik:
        m.kerut(m.profil("daging:pucat", (x, .06, z), [(R * .55, 0), (R, R * .8), (R * .94, R * 1.6), (R * .6, R * 2.3), (R * .22, R * 2.62), (.004, R * 2.66)], 32, sudut=80), .012, 9, 2)
        for k in range(4):
            a = k * math.tau / 4 + r.uniform(0, 1)
            _sulur(m, [(x + math.cos(a) * R * 1.05, .04, z + math.sin(a) * R * 1.05), (x + math.cos(a) * R * 1.03, .06 + R, z + math.sin(a) * R * 1.03), (x + math.cos(a) * R * .72, .06 + R * 2.1, z + math.sin(a) * R * .72)], .011)
    for k in range(7):
        a = k * math.tau / 7 + .3
        _sulur(m, [(math.cos(a) * .4, .1, math.sin(a) * .36), (math.cos(a) * .7, .04, math.sin(a) * .62), (math.cos(a) * .86, -.01, math.sin(a) * .8)], .024)


@modul
def sarang_dinding(m):
    # lapisan jaringan 2,8 x 2,8 yang merambat di dinding (z 0 = muka dinding)
    r = m.rng
    for x, y, a, b in ((-.5, .55, .8, .7), (.55, .45, .75, .6), (0, 1.25, .8, .75), (-.7, 1.75, .5, .6), (.65, 1.9, .55, .65), (0, 2.35, .6, .42)):
        _gumpal(m, (x, y, .0), (a, b, r.uniform(.13, .2)), r.choice(("daging", "daging", "daging:urat")), .09, 3.4)
    for k in range(16):
        x = r.uniform(-1.05, 1.05)
        y = r.uniform(.2, 1.0)
        z = r.uniform(.1, .2)
        _sulur(m, [(x, y, z), (x + r.uniform(-.3, .3), y + .6, z + .05), (x + r.uniform(-.5, .5), y + 1.2, z), (x + r.uniform(-.6, .6), y + 1.75, .03)], r.uniform(.018, .042))
    for k in range(9):
        x, y = r.uniform(-.7, .7), r.uniform(.5, 2.1)
        _gumpal(m, (x, y, .17), (r.uniform(.07, .13), r.uniform(.07, .14), .08), "daging:pucat", .02, 9)


@modul
def sarang_pilar(m):
    # jaringan yang membungkus pilar 1,0 x 1,0, tinggi 3,4; rongga tengah tidak dibuat
    r = m.rng
    for k in range(4):
        a = k * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        _gumpal(m, (c * .42, .3, s * .42), (.42, .55, .42), "daging", .1, 3.2)
        _gumpal(m, (c * .5, 1.35 + (k % 2) * .5, s * .5), (.24 + .2 * abs(s), .7, .24 + .2 * abs(c)), "daging:urat", .07, 3.6)
        _gumpal(m, (c * .44, 2.75, s * .44), (.3 + .2 * abs(s), .6, .3 + .2 * abs(c)), "daging", .08, 3.4)
    for k in range(14):
        a = r.uniform(0, math.tau)
        R = .72
        p = [(math.cos(a + q * .3) * (R + r.uniform(-.03, .05)), .02 + q * .85, math.sin(a + q * .3) * (R + r.uniform(-.03, .05))) for q in range(5)]
        _sulur(m, p, r.uniform(.02, .045))
    for k in range(8):
        a = r.uniform(0, math.tau)
        _gumpal(m, (math.cos(a) * .66, r.uniform(.6, 2.6), math.sin(a) * .66), (.11, .13, .11), "daging:pucat", .02, 9)


@modul
def sarang_kantong(m):
    # kantong menggantung dari plafon (asal di titik gantung, ke bawah)
    _gumpal(m, (0, -.02, 0), (.36, .1, .34), "daging", .05, 5)
    m.kerut(m.profil("daging:pucat", (0, 0, 0), [(.004, -1.32), (.12, -1.28), (.24, -1.05), (.25, -.82), (.17, -.55), (.08, -.32), (.07, -.12), (.14, 0)], 40, sudut=80), .03, 5, 2)
    for k in range(6):
        a = k * math.tau / 6
        _sulur(m, [(math.cos(a) * .2, 0, math.sin(a) * .2), (math.cos(a) * .1, -.3, math.sin(a) * .1), (math.cos(a + .3) * .22, -.72, math.sin(a + .3) * .22), (math.cos(a + .5) * .22, -1.08, math.sin(a + .5) * .22), (math.cos(a + .6) * .05, -1.4, math.sin(a + .6) * .05)], .016)
