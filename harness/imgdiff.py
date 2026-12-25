"""imgdiff.py ref.png ours.png [diff_out.png]: pixel stats and an amplified diff image."""
import sys
from PIL import Image, ImageChops
a = Image.open(sys.argv[1]).convert('RGB'); b = Image.open(sys.argv[2]).convert('RGB')
if a.size != b.size:
    print('SIZE', a.size, b.size); sys.exit(1)
d = ImageChops.difference(a, b)
px = list(d.getdata()); n = len(px)
mx = [max(p) for p in px]
same = sum(1 for m in mx if m == 0)
print(f'identical {same/n*100:.2f}%  within1 {sum(1 for m in mx if m<=1)/n*100:.2f}%  within4 {sum(1 for m in mx if m<=4)/n*100:.2f}%  max {max(mx)}  mean {sum(sum(p) for p in px)/(3*n):.3f}')
if len(sys.argv) > 3:
    d.point(lambda v: min(255, v * 16)).save(sys.argv[3])
