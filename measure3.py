# -*- coding: utf-8 -*-
"""Find the sheet's top edge per frame as the strongest luminance step in the
lower part of the screen (works while the glass surface is still translucent)."""
import os
import numpy as np
from PIL import Image

FR = '/downloads/anim'
N = 36


def edge(k, i):
    a = np.asarray(Image.open(os.path.join(FR, '%s_%03d.png' % (k, i))).convert('L'),
                   dtype=np.float32)
    col = a[:, 40:353].mean(axis=1)          # average across the sheet width
    step = col[4:] - col[:-4]                # rising edge -> positive
    lo, hi = 500, 848
    seg = step[lo:hi]
    j = int(np.argmax(seg))
    return lo + j + 2, float(seg[j])


for k in ('b', 'a'):
    print('===', k)
    vals = []
    for i in range(N):
        y, s = edge(k, i)
        vals.append((i, i * 10, y, s))
    for i, t, y, s in vals:
        print('%3d t=%3dms edge=%3d step=%5.1f' % (i, t, y, s))
