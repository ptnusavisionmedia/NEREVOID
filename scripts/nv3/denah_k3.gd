class_name K3Denah
extends RefCounted
## Ukuran ruang sayap baru (NV3 01) untuk peta pemain dan pencarian ruang. Format sama dengan NV2Denah.DEKS.

const SAYAP := {
	"H": [["H01", "KORIDOR", -23.4, -20.0, 3.0, 27.4, false], ["H02", "RUANG AMAN", -19.8, 1.4, 6.0, 6.0, false],
		["H03", "KANTIN", -19.8, -9.2, 10.0, 10.0, false], ["H04", "DAPUR", -19.8, -16.8, 10.0, 7.0, false],
		["H05", "KAMAR AWAK", -33.0, -4.6, 9.0, 10.0, false], ["H06", "KLINIK", -33.0, -13.2, 9.0, 8.0, false],
		["H07", "KAMAR RATIH", -31.0, -20.0, 7.0, 6.2, false], ["LFH", "LIFT", -19.8, -21.0, 3.6, 3.6, false]],
	"R": [["R01", "KORIDOR", -23.4, -21.0, 3.0, 17.8, false], ["R02", "DEKONTAMINASI", -19.8, -9.2, 10.0, 6.0, false],
		["R03", "LAB BASAH", -19.8, -16.8, 10.0, 7.0, false], ["R04", "KOLAM BIAK", -36.0, -19.4, 12.0, 10.0, false],
		["R05", "RUANG AMAN", -32.4, -8.8, 8.4, 5.6, false], ["R06", "SENJATA", -23.4, -27.6, 7.0, 6.0, false],
		["R07", "JENAZAH", -36.0, -27.0, 12.0, 7.0, false], ["LFR", "LIFT", -19.8, -21.0, 3.6, 3.6, false]],
	"M": [["M01", "KORIDOR", -23.4, -21.0, 3.0, 22.4, false], ["M02", "TURBIN", -19.8, -16.8, 10.0, 13.8, false],
		["M03", "RUANG AMAN", -19.8, -2.4, 7.0, 3.8, false], ["M04", "KIMIA", -33.0, -6.0, 9.0, 7.4, false],
		["M05", "TEKANAN", -33.0, -14.0, 9.0, 7.4, false], ["M06", "SARANG", -43.0, -32.6, 19.0, 18.0, false],
		["LFM", "LIFT", -19.8, -21.0, 3.6, 3.6, false]],
}
const Y := {"H": 0.0, "R": -6.0, "M": -14.0}
const NAMA := {"H": "Sayap Hunian", "R": "Sayap Karantina", "M": "Dek Mesin"}
const BATAS := {"H": Rect2(-46, -23, 40, 33), "R": Rect2(-46, -30, 40, 29), "M": Rect2(-46, -34, 40, 38)}


## Kode ruang V3 pada posisi kaki, "" bila di luar sayap baru. `lebih` memperluas tiap ruang sampai tengah dinding.
static func ruang_di(p: Vector3, lebih := 0.32) -> String:
	for w: String in SAYAP:
		if absf(p.y - float(Y[w])) > 2.6:
			continue
		for r: Array in SAYAP[w]:
			if p.x >= r[2] - lebih and p.x <= r[2] + r[4] + lebih and p.z >= r[3] - lebih and p.z <= r[3] + r[5] + lebih:
				return r[0]
	return ""


## Sayap sebuah kode ruang: "H", "R", "M", atau "" untuk ruang V2.
static func sayap(kode: String) -> String:
	if kode.begins_with("LF"):
		return kode.substr(2)
	return kode[0] if kode != "" and SAYAP.has(kode[0]) else ""


static func ada(w: String, kode: String) -> bool:
	return SAYAP.has(w) and SAYAP[w].any(func(r: Array) -> bool: return r[0] == kode)


## [ruang a, ruang b, x, z, sumbu, lebar] untuk gambar bukaan pintu, dibaca dari penanda pintu di peta.
static var pintu := {"H": [], "R": [], "M": []}
