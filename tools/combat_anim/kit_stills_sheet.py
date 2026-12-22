# Lays out kit_stills.gd's pictures: one row per kit, one column per moment.
#   python kit_stills_sheet.py <dir> <out.jpg> <tp|qv|fp> <moment,moment,...> <kit,kit,...> [cell width]
# tp is cut round the hero and the foe; fp is the whole view.
import sys, os
from PIL import Image, ImageDraw
d, out, view, moments, kits = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4].split(','), sys.argv[5].split(',')
cw = int(sys.argv[6]) if len(sys.argv) > 6 else 480
crop = {'tp': (600, 440, 1200, 1060), 'qv': (0, 0, 900, 1080), 'fp': (0, 0, 1920, 1080)}[view]
ch = cw * (crop[3] - crop[1]) // (crop[2] - crop[0])
files = os.listdir(d)
sheet = Image.new('RGB', (cw * len(moments), ch * len(kits)), (30, 30, 30))
dr = ImageDraw.Draw(sheet)
for r, k in enumerate(kits):
    for c, m in enumerate(moments):
        f = [x for x in files if x == '%s_%s_%s.jpg' % (k, view, m)]
        if not f and '*' in m:                       # l*_2hit: the kit's first light blow at contact
            a, b = m.split('*')
            f = sorted(x for x in files if x.startswith('%s_%s_%s' % (k, view, a)) and x.endswith(b + '.jpg'))
        if not f:
            continue
        im = Image.open(os.path.join(d, f[0])).crop(crop).resize((cw, ch), Image.LANCZOS)
        sheet.paste(im, (c * cw, r * ch))
        dr.text((c * cw + 4, r * ch + 3), f[0][:-4], fill=(255, 255, 0))
sheet.save(out, quality=90)
print(out, sheet.size)
