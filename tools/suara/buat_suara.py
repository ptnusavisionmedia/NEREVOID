"""Bangun seluruh pustaka suara NEREVOID dari nol (sintesis sendiri, tanpa rekaman, tanpa lisensi pihak lain).
pakai: python tools/suara/buat_suara.py [pola ...]      contoh: python tools/suara/buat_suara.py langkah_* tembak_p9
Hasil tetap sama tiap kali: benih acak = crc32(nama berkas). Butuh numpy dan ffmpeg (libvorbis)."""
import sys, os
sys.dont_write_bytecode = True
for _v in ("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS", "MKL_NUM_THREADS"): os.environ[_v] = "1"
import fnmatch, subprocess, time
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import *
import resep_benda, resep_makhluk, resep_latar
DAFTAR = resep_benda.DAFTAR

KELUAR = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "nadir", "suara"))
# kelas: (kenyaringan jendela pendek dB, puncak dB, mutu vorbis)
KELAS = {
    "senjata": (-10, -2, 5), "senjata_berat": (-8.5, -2, 5), "senjata_senyap": (-14, -2.2, 5), "tabrak": (-15, -2.2, 4), "luka": (-13, -2.2, 4), "ayun": (-20, -3, 4),
    "tangan": (-21, -3, 4), "tangan_keras": (-18, -2.5, 4), "langkah": (-20, -2.5, 4), "napas": (-22, -3, 4), "jantung": (-18, -2.5, 3), "jantung1": (-16, -2.5, 3),
    "barang": (-17, -2.5, 5), "konfirmasi": (-16, -2.5, 5), "dunia": (-16, -2.5, 4), "dunia_berat": (-13, -2.2, 4), "percik": (-16, -2.2, 4), "ketukan": (-14, -2.2, 5),
    "mesin": (-18, -2.5, 4), "alarm": (-15, -2.5, 4), "makhluk": (-14.5, -2.2, 4), "mk_besar": (-13, -2, 4), "mk_diam": (-20, -3, 4), "mk_kaki": (-20, -2.5, 4), "mk_kaki_berat": (-15.5, -2.2, 4),
    "benda": (-16, -2.5, 4), "latar": (-21, -2.5, 2), "musik": (-17, -2.2, 3),
}


def tulis(jalur, x, mutu):
    kan = 1 if x.ndim == 1 else 2
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(kan), "-i", "-", "-map_metadata", "-1",
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(mutu), jalur],
                       input=x.astype("<f4").tobytes(), capture_output=True)
    if p.returncode: raise RuntimeError(p.stderr.decode())


def baca(jalur):
    k = int(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels", "-of", "csv=p=0", jalur], capture_output=True).stdout.decode().strip().strip(","))
    a = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", jalur, "-f", "f32le", "-"], capture_output=True).stdout, "<f4").astype(float)
    return a if k == 1 else a.reshape(-1, 2)


def tugas(a):
    nama, i = a
    d = DAFTAR[nama]
    berkas = nama if d["varian"] == 1 else "%s_%d" % (nama, i + 1)
    t = time.time()
    try:
        x = d["fn"](acak(berkas), i)
        sasar, puncak_, mutu = KELAS[d["kelas"]]
        x = rampung(x, sasar, puncak_, d["loop"])
        assert np.all(np.isfinite(x)), "tidak hingga"
        jalur = os.path.join(KELUAR, berkas + ".ogg")
        for _ in range(4):                        # vorbis dapat melewati puncak; turunkan sampai aman
            tulis(jalur, x, mutu)
            p = np.max(np.abs(baca(jalur)))
            if p <= db(-1.1): break
            x = pembatas(x, np.max(np.abs(x)) * db(-1.2) / p)
        return berkas, len(x) / SR, os.path.getsize(jalur), time.time() - t, ""
    except Exception as e:
        import traceback
        return berkas, 0, 0, time.time() - t, traceback.format_exc()


if __name__ == "__main__":
    pola = sys.argv[1:] or ["*"]
    kerja = [(n, i) for n, d in DAFTAR.items() if any(fnmatch.fnmatch(n, p) for p in pola) for i in range(d["varian"])]
    kerja.sort(key=lambda a: not DAFTAR[a[0]]["loop"])
    os.makedirs(KELUAR, exist_ok=True)
    t0 = time.time(); gagal = 0; besar = 0; lama = []
    with Pool(4) as p:
        for b, d, s, w, e in p.imap_unordered(tugas, kerja):
            besar += s; lama.append((w, b))
            if e: gagal += 1; print("GAGAL", b, e)
    print("%d berkas, %.2f MB, %.0f dtk, gagal %d; terlama %s" % (len(kerja), besar / 1e6, time.time() - t0, gagal, sorted(lama)[-3:]))
    if pola == ["*"]:
        sah = {n + ".ogg" if d["varian"] == 1 else "%s_%d.ogg" % (n, i + 1) for n, d in DAFTAR.items() for i in range(d["varian"])}
        lebih = [f for f in os.listdir(KELUAR) if f.endswith(".ogg") and f not in sah]
        if lebih: print("berkas tak dikenal resep (tidak dihapus):", lebih)
    # rekaman CC0 menimpa hasil sintesis bila sumbernya ada di ASSET/SUARA/unduhan
    if os.path.isdir(os.path.join(os.path.dirname(KELUAR), "..", "..", "..", "ASSET", "SUARA", "unduhan")):
        gagal += subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "rekaman.py")] + pola).returncode
    sys.exit(1 if gagal else 0)
