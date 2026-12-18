# Contact strips from tp_film.gd's frames, cut round the hero from above the head to below the feet, each cell
# labelled with its frame number and part.
#   python strip.py <frames dir of one kit> <out.jpg> [every=2] [parts=light1,heavy] [cols=12] [crop=x,y,w,h] [cell=200]
# The frames are 1920x1080 through the game camera 4 m behind the hero; the default crop is the 640 px square that
# holds him and his weapon's arc, feet included.
import sys, os
from PIL import Image, ImageDraw

d, out = sys.argv[1], sys.argv[2]
every, parts, cols, crop, cell = 2, None, 12, (640, 440, 640, 640), 200
for a in sys.argv[3:]:
    k, v = a.split('=', 1)
    if k == 'every': every = int(v)
    elif k == 'parts': parts = v.split(',')
    elif k == 'cols': cols = int(v)
    elif k == 'crop': crop = tuple(int(x) for x in v.split(','))
    elif k == 'cell': cell = int(v)
files = sorted(f for f in os.listdir(d) if f.endswith('.jpg') and f[:3].isdigit())
if parts:
    files = [f for f in files if any(f[4:-4].startswith(p) for p in parts)]
files = files[::every]
rows = (len(files) + cols - 1) // cols
ch = cell * crop[3] // crop[2]
sheet = Image.new('RGB', (cols * cell, rows * ch), (0, 0, 0))
dr = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    im = Image.open(os.path.join(d, f)).crop((crop[0], crop[1], crop[0] + crop[2], crop[1] + crop[3])).resize((cell, ch), Image.LANCZOS)
    x, y = (i % cols) * cell, (i // cols) * ch
    sheet.paste(im, (x, y))
    dr.text((x + 3, y + 2), f[:-4], fill=(255, 255, 0))
sheet.save(out, quality=88)
print(out, len(files), 'frames')
