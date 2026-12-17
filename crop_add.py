from PIL import Image
for tag in ('b', 'a2'):
    im = Image.open('/downloads/cm_add_%s.png' % tag).convert('RGB')
    # sample the chip next to «خيارات إضافية» (bottom rows of the add screen)
    crop = im.crop((0, 620, 393, 780)).resize((786, 320), Image.LANCZOS)
    crop.save('/tmp/add_chip_%s.png' % tag)
    print(tag, im.size)
