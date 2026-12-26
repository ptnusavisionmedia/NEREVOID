"""Letak senjata dan tangan di ruang kamera pemain (Godot: X kanan, Y atas, -Z depan; derajat, urutan YXZ).
POSE[senjata] = {"tangan": [(bagian, benda, letak di ruang senjata)], "siap": (letak, putaran), "bidik": (letak, putaran)}"""
POSE = {
    "k3_p9": {"tangan": [("kanan", "k3_tangan", (0, 0, 0)), ("kiri_p9", "k3_tangan2", (0, 0, 0))],
              "siap": ((0.105, -0.150, -0.33), (1.5, 4.0, 0)), "bidik": ((0, -0.0885, -0.36), (0, 0, 0))},
    "k3_sg4": {"tangan": [("kanan", "k3_tangan", (0, 0, 0)), ("kiri", "k3_tangan", (0, 0.0475, -0.335))],
               "siap": ((0.120, -0.165, -0.27), (2.0, 5.0, 0)), "bidik": ((0, -0.1035, -0.30), (0, 0, 0))},
    "k3_ar7": {"tangan": [("kanan", "k3_tangan", (0, 0, 0)), ("kiri", "k3_tangan", (0, 0.0500, -0.315))],
               "siap": ((0.115, -0.170, -0.27), (2.0, 5.0, 0)), "bidik": ((0, -0.1330, -0.24), (0, 0, 0))},
    "k3_tb1": {"tangan": [("kanan", "k3_tangan", (0, 0, 0)), ("kiri", "k3_tangan", (0, 0.0445, -0.400))],
               "siap": ((0.120, -0.170, -0.27), (2.0, 5.0, 0)), "bidik": ((0, -0.110, -0.30), (0, 0, 0))},
    "k3_pisau": {"tangan": [("kanan_pisau", "k3_tangan2", (0, 0, 0))], "siap": ((0.13, -0.14, -0.33), (48.0, 18.0, 8.0))},
}
