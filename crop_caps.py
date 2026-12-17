from PIL import Image
im = Image.open('/downloads/mock_contrast.png')
im.crop((0, 640, 1278, 770)).save('/tmp/mc_cap1.png')
im.crop((0, 1500, 1278, 1650)).save('/tmp/mc_cap2.png')
print(im.size)
