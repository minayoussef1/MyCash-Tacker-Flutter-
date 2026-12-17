# -*- coding: utf-8 -*-
"""Brightness-invariant check: does the page behind the sheet shift during the
entry? Template-matches the page button's edge pattern from frame 0 in every
frame and reports the best (dx, dy)."""
import os
import numpy as np
from PIL import Image


def edges(path):
    a = np.asarray(Image.open(path).convert('L'), dtype=np.float32)
    gx = np.abs(np.diff(a, axis=1))[:-1, :]
    gy = np.abs(np.diff(a, axis=0))[:, :-1]
    return gx + gy


FR = '/downloads/anim'
TPL = (96, 296, 403, 447)   # x0,x1,y0,y1 of the page button in frame 0

for k in ('b', 'a', 'c'):
    e0 = edges(os.path.join(FR, '%s_000.png' % k))
    tpl = e0[TPL[2]:TPL[3], TPL[0]:TPL[1]]
    print('===', k)
    for i in (0, 5, 10, 15, 20, 25, 30):
        e = edges(os.path.join(FR, '%s_%03d.png' % (k, i)))
        best, bs = None, None
        for dy in range(-12, 13, 2):
            for dx in range(-12, 13, 2):
                y0, x0 = TPL[2] + dy, TPL[0] + dx
                win = e[y0:y0 + tpl.shape[0], x0:x0 + tpl.shape[1]]
                if win.shape != tpl.shape:
                    continue
                s = float(np.mean(np.abs(win - tpl)))
                if bs is None or s < bs:
                    bs, best = s, (dx, dy)
        print('%3d  best shift dx=%+d dy=%+d  score=%.2f' % (i, best[0], best[1], bs))
