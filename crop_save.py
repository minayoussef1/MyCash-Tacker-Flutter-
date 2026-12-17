from PIL import Image
b = Image.open('/downloads/cm_add_b.png').crop((180, 0, 393, 60)).resize((426, 120))
a = Image.open('/downloads/cm_add_a2.png').crop((180, 0, 393, 60)).resize((426, 120))
c = Image.new('RGB', (426, 250), (255, 255, 255))
c.paste(b, (0, 0))
c.paste(a, (0, 130))
c.save('/tmp/add_save_cmp.png')
print('ok')
