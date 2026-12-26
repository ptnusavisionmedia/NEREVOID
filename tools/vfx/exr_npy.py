"""OpenCV tanpa pembaca EXR: ubah tiap .exr di folder render menjadi .npy (RGBA linear, baris atas dulu).
  blender -b --factory-startup --python tools/vfx/exr_npy.py -- <folder render>"""
import bpy, os, sys
import numpy as np

d = sys.argv[sys.argv.index("--") + 1]
for f in sorted(os.listdir(d)):
    if not f.endswith(".exr"):
        continue
    g = bpy.data.images.load(os.path.join(d, f))
    w, h = g.size
    a = np.empty(w * h * g.channels, np.float32)
    g.pixels.foreach_get(a)
    a = np.flipud(a.reshape(h, w, g.channels))
    np.save(os.path.join(d, f[:-4] + ".npy"), a.copy())
    bpy.data.images.remove(g)
    print(f, w, h, round(float(a[..., :3].max()), 3), round(float(a[..., -1].max()), 3))
