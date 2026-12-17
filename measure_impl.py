# -*- coding: utf-8 -*-
import os
import numpy as np
from PIL import Image

FR = '/downloads/anim'
N = 31


def edge(k, i):
    a = np.asarray(Image.open(os.path.join(FR, '%s_%03d.png' % (k, i))).convert('L'),
                   dtype=np.float32)
    col = a[:, 40:353].mean(axis=1)
    step = col[4:] - col[:-4]
    lo, hi = 600, 848
    j = int(np.argmax(step[lo:hi]))
    return lo + j + 2


for k in ('impl', 'c'):
    if not os.path.exists(os.path.join(FR, '%s_000.png' % k)):
        print(k, 'missing')
        continue
    ys = [edge(k, i) for i in range(N)]
    print(k, ys)
