from PIL import Image
im = Image.open('/downloads/sheet_b.png').convert('RGB')
px = im.load()
# find dark pixels below the title line inside the sheet
rows = []
for y in range(700, 780):
    xs = [x for x in range(60, 340) if sum(px[x, y]) < 500]
    if xs:
        rows.append((y, min(xs), max(xs), len(xs)))
for r in rows:
    print(r)
im.crop((140, 726, 260, 748)).resize((960, 176), Image.NEAREST).save('/tmp/dots8.png')
