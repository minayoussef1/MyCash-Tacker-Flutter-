from PIL import Image
for k in ('b', 'a'):
    im = Image.open('/downloads/sheet_%s.png' % k)
    im.crop((100, 688, 293, 762)).resize((772, 296), Image.NEAREST).save('/tmp/dots_%s.png' % k)
    print(k, 'saved')
