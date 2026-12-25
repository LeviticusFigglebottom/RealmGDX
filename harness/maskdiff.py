"""maskdiff.py ref1 ref2 ours [out.png]: compare ours vs ref1 only where ref1 == ref2 (deterministic pixels)."""
import sys
import numpy as np
from PIL import Image
r1, r2, o = (np.asarray(Image.open(p).convert('RGB')).astype(np.int16) for p in sys.argv[1:4])
stable = np.abs(r1 - r2).max(axis=2) == 0
d = np.abs(o - r1).max(axis=2)
ds = d[stable]
print(f'stable {stable.mean()*100:.1f}% of frame | ours vs ref on stable: identical {np.mean(ds==0)*100:.3f}%  <=1 {np.mean(ds<=1)*100:.3f}%  <=4 {np.mean(ds<=4)*100:.3f}%  max {ds.max()}  mean {ds.mean():.4f}')
if len(sys.argv) > 4:
    vis = np.zeros(r1.shape, np.uint8)
    vis[..., 0] = np.where(stable, np.clip(d * 16, 0, 255), 0)
    vis[..., 2] = np.where(stable, 0, 60)
    Image.fromarray(vis).save(sys.argv[4])
