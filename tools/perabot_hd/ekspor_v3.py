"""Ekspor perabot peta V3 dengan jalur yang sama dengan ekspor.py (dekimasi, UV, panggang).
pakai: blender -b --factory-startup -P ekspor_v3.py -- folder_glb folder_tekstur laporan.json [hanya=a,b]"""
import os
D = os.path.dirname(os.path.abspath(__file__))
s = open(os.path.join(D, "ekspor.py"), encoding="utf8").read()
for a, b in (('("m_a", "m_b", "m_c")', '("m_v3",)'),
             ('BESAR = ["tank_l"', 'BESAR = ["turbin", "tank_l"'),
             ('KECIL = ["bunk_stool"', 'KECIL = ["nakas", "bangku", "wastafel", "sarang_telur", "sarang_kantong", "bunk_stool"'),
             ('else 12000\n', 'else 9000\n'),
             ('("pump_main", "motor_block")', '("turbin", "sarang_pilar")')):
    assert s.count(a) == 1, a
    s = s.replace(a, b)
exec(compile(s, os.path.join(D, "ekspor.py"), "exec"))
