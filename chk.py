from PIL import Image
im = Image.open('/downloads/sheet_cmp4.png')
print(im.size)
w, h = im.size
# left panel corner (after) and title area
im.crop((0, 20, 900, 340)).save('/tmp/chk_left.png')
im.crop((w - 900, 20, w, 340)).save('/tmp/chk_right.png')
# title strip of both panels at 1:1
im.crop((60, 120, 900, 300)).resize((840, 180)).save('/tmp/chk_title.png')
