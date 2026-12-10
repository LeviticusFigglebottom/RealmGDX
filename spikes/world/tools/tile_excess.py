"""Per-tile check of flagged parity views (M1_TRACK_V.md 2.2). Run inside captures/world_parity_v2:
   python -I tile_excess.py room1:o:w bar:o:w room1:f:w ...
excess = min over the 4 cross pairs minus the worse of the two floors, per 100 px tile."""
import numpy as np, sys
from PIL import Image
L=lambda p: np.asarray(Image.open(p).convert('RGB')).astype(np.int16)
d=lambda a,b: np.abs(a-b).max(axis=2)
T=100
def tiles(x): h,w=x.shape; return x[:h//T*T,:w//T*T].reshape(h//T,T,w//T,T).mean(axis=(1,3))
for v,a,b in [x.split(':') for x in sys.argv[1:]]:
    I={t:L(f'dungeon_{v}_{t}.png') for t in (a+'1',a+'2',b+'1',b+'2')}
    fa=tiles(d(I[a+'1'],I[a+'2'])); fb=tiles(d(I[b+'1'],I[b+'2']))
    cr=[tiles(d(I[x],I[y])) for x in (a+'1',a+'2') for y in (b+'1',b+'2')]
    mn=np.min(cr,axis=0); fl=np.maximum(fa,fb)
    ex=mn-fl   # excess that every cross pair shows over the worse floor
    i=np.unravel_index(np.argmax(ex),ex.shape)
    # signed luma: systematic brightening?
    la=np.mean([I[a+'1'],I[a+'2']],axis=0).mean(axis=2); lb=np.mean([I[b+'1'],I[b+'2']],axis=0).mean(axis=2)
    y0,x0=i[0]*T,i[1]*T
    print(f'{v} {a}v{b}: worst tile x{x0} y{y0} min-cross {mn[i]:.2f} floor {fl[i]:.2f} excess {ex[i]:.2f}; tiles excess>1: {(ex>1).sum()}; luma {la[y0:y0+T,x0:x0+T].mean():.1f} vs {lb[y0:y0+T,x0:x0+T].mean():.1f}')
