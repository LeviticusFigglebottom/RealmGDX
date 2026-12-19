# One row per kit, a few chosen moments from tp_film.gd's frames: the last ready from behind, the middle of the held
# heavy wind-up, the middle of the guard, the last front_ready and the last front_rest (the relaxed carry).
#   python kitsheet.py <frames root> <out.jpg> kit[,kit...] [cell=220]
import sys, os
from PIL import Image, ImageDraw
root, out, kits = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
cell = int(sys.argv[4].split('=')[1]) if len(sys.argv) > 4 else 220
crop = {'back': (660, 380, 600, 700), 'front': (660, 380, 600, 700)}
cols = [('ready', 'last'), ('lockon_ready', 'last'), ('heavy', 0.3), ('guard', 0.5), ('front_ready', 'last'), ('front_far', 'last'), ('front_rest', 'last')]
ch = cell * 700 // 600
sheet = Image.new('RGB', (cell * len(cols), ch * len(kits)))
dr = ImageDraw.Draw(sheet)
for r, k in enumerate(kits):
    d = os.path.join(root, k)
    if not os.path.isdir(d):
        continue
    fs = sorted(f for f in os.listdir(d) if f.endswith('.jpg'))
    for c, (part, at) in enumerate(cols):
        sel = [f for f in fs if f[4:-4] == part]
        if not sel and part == 'heavy':
            # The bow has no heavy blow: its held heavy is the held full draw (round thirteen: the cell was empty).
            sel = [f for f in fs if f[4:-4] == 'bowdraw']
            at = 0.8
        if not sel:
            continue
        f = sel[-1] if at == 'last' else sel[int(len(sel) * at)]
        # The held draw is filmed through the aim camera, which stands over his right shoulder: he is at the left of the frame.
        x0, y0, w, h = (240, 380, 600, 700) if 'bowdraw' in f else crop['back']
        im = Image.open(os.path.join(d, f)).crop((x0, y0, x0 + w, y0 + h)).resize((cell, ch), Image.LANCZOS)
        sheet.paste(im, (c * cell, r * ch))
        dr.text((c * cell + 3, r * ch + 2), '%s %s' % (k, f[:-4]), fill=(255, 255, 0))
sheet.save(out, quality=88)
print(out)
