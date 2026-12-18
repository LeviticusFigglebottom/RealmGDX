# Close crops of chosen moments from tp_film.gd's frames, one column per kit, one row per part (the last frame of each).
#   python closeup.py <frames root> <out.jpg> kit[,kit...] [parts=front_ready,front_far] [cell=450]
# Round thirteen: the front close-up the lead asks for first (front_ready and front_far), made the same way every round.
import sys, os
from PIL import Image, ImageDraw
root, out, kits = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
parts = ['front_ready', 'front_far']
cell = 450
for a in sys.argv[4:]:
    if a.startswith('parts='):
        parts = a[6:].split(',')
    elif a.startswith('cell='):
        cell = int(a[5:])
box = (680, 380, 560, 680)          # x, y, w, h of 1920x1080: the hero at the front shots
ch = cell * box[3] // box[2]
sheet = Image.new('RGB', (cell * len(kits), ch * len(parts)))
dr = ImageDraw.Draw(sheet)
for c, k in enumerate(kits):
    d = os.path.join(root, k)
    if not os.path.isdir(d):
        continue
    fs = sorted(f for f in os.listdir(d) if f.endswith('.jpg'))
    for r, part in enumerate(parts):
        sel = [f for f in fs if f[4:-4] == part]
        if not sel:
            continue
        im = Image.open(os.path.join(d, sel[-1]))
        x0, y0, w, h = box
        im = im.crop((x0, y0, x0 + w, y0 + h)).resize((cell, ch), Image.LANCZOS)
        sheet.paste(im, (c * cell, r * ch))
        dr.text((c * cell + 4, r * ch + 3), '%s %s' % (k, part), fill=(255, 255, 0))
sheet.save(out, quality=90)
print(out)
