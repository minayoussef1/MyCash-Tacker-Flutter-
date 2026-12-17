# -*- coding: utf-8 -*-
"""Does the page behind the sheet move during the entry?
Tracks the centre of the light grey button on the page (0xFFE0E0E5) per frame."""
import os
import numpy as np
from PIL import Image

FR = '/downloads/anim'


def centre(k, i):
    a = np.asarray(Image.open(os.path.join(FR, '%s_%03d.png' % (k, i))).convert('RGB'),
                   dtype=np.int16)
    # the button is the only large flat light-grey block in the upper half
    m = (np.abs(a[:, :, 0] - 224) < 6) & (np.abs(a[:, :, 1] - 224) < 6) & \
        (np.abs(a[:, :, 2] - 229) < 6)
    m[500:, :] = False
    ys, xs = np.nonzero(m)
    if len(xs) < 500:
        return None
    return (xs.mean(), ys.mean(), len(xs), xs.min(), xs.max(), ys.min(), ys.max())


for k in ('b', 'a', 'c'):
    print('===', k)
    for i in (0, 3, 6, 9, 12, 15, 18, 21, 24, 27, 30):
        r = centre(k, i)
        if r is None:
            print('%3d  (button hidden)' % i)
        else:
            print('%3d  cx=%.1f cy=%.1f  w=%d h=%d' % (i, r[0], r[1], r[4] - r[3] + 1, r[6] - r[5] + 1))
