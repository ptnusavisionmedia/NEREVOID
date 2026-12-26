"""Derau petak-ulang untuk urat tanda serangan bos: python buat_urat.py <keluaran.png>"""
import sys
import numpy as np
import cv2

S = 256
rg = np.random.default_rng(5)
fy, fx = np.meshgrid(np.fft.fftfreq(S) * S, np.fft.fftfreq(S) * S, indexing="ij")
f = np.sqrt(fx * fx + fy * fy)
amp = np.where(f > 0, f ** -1.9, 0) * np.exp(-(f / 48.0) ** 2)
a = np.fft.ifft2(amp * np.exp(2j * np.pi * rg.random((S, S)))).real
a = np.clip(0.5 + a / a.std() * 0.17, 0, 1)
cv2.imwrite(sys.argv[1], (a * 255 + 0.5).astype(np.uint8))
