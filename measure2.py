# -*- coding: utf-8 -*-
"""Measure the sheet's vertical offset per frame by matching each frame against
the settled frame (robust to the glass surface being translucent while it rises)."""
import os
import numpy as np
from PIL import Image

FR = '/downloads/anim'
N = 36


def strip(img):
    a = np.asarray(img.convert('L'), dtype=np.float32)
    return a[:, 20:373]  # skip the outer 20px so the corner arc does not dominate


def offsets(k):
    final = strip(Image.open(os.path.join(FR, '%s_%03d.png' % (k, N - 1))))
    out = []
    for i in range(N):
        f = strip(Image.open(os.path.join(FR, '%s_%03d.png' % (k, i))))
        best, bestd = None, None
        for dy in range(0, 200):
            # frame content shifted up by dy should match final content
            a = f[0:852 - dy, :]
            b = final[dy:852, :]
            d = float(np.mean(np.abs(a - b)))
            if bestd is None or d < bestd:
                bestd, best = d, dy
        out.append(best)
    return out


for k in ('b', 'a'):
    o = offsets(k)
    print('===', k)
    for i, v in enumerate(o):
        print('%3d  t=%3dms  offset=%3dpt' % (i, i * 10, v))
    print('max offset %d at frame %d' % (max(o), o.index(max(o))))
