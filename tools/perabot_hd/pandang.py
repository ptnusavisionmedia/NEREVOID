import json, sys
d = json.load(open(sys.argv[1], encoding='utf-8'))
v = []
for i, r in d['rooms'].items():
    cx, cz, y = (r['x0'] + r['x1']) / 2, (r['z0'] + r['z1']) / 2, r['y']
    wx, wz = r['x1'] - r['x0'], r['z1'] - r['z0']
    for n, s in (('1', 1), ('2', -1)):
        pos = [cx - s * max(0, wx / 2 - 0.45), y + min(r['h'] - 0.25, 2.3), cz - s * max(0, wz / 2 - 0.45)]
        v.append({"name": "%s_%s" % (i, n), "pos": pos, "look": [cx + s * wx * 0.15, y + 0.7, cz + s * wz * 0.15], "fov": 85, "amb": 1.6, "nofog": True})
json.dump(v, open(sys.argv[2], 'w'))
print(len(v))
