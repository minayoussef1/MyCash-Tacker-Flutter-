from PIL import Image
for k in ('b', 'a'):
    im = Image.open('/downloads/sheet_%s.png' % k).convert('RGB')
    px = im.load()
    print('===', k, im.size)
    for x in (0, 4, 8, 16, 28, 196):
        prev = None
        runs = []
        for y in range(600, 852):
            v = px[x, y]
            if v != prev:
                runs.append((y, v))
                prev = v
        print(' x=%d' % x, runs[:8])
