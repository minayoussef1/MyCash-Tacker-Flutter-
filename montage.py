from PIL import Image
ims = [Image.open('/tmp/animframes/f_%03d.png' % i) for i in (0, 10, 18, 22, 30)]
w, h = ims[0].size
sheet = Image.new('RGB', (w, h * len(ims)), (255, 255, 255))
for n, im in enumerate(ims):
    sheet.paste(im, (0, h * n))
sheet = sheet.resize((int(w * 0.62), int(h * len(ims) * 0.62)))
sheet.save('/tmp/anim_montage.png')
print(sheet.size)
