import numpy as np, math
W,H,D=48,40,44
def load(n): return np.fromfile(n,dtype=np.uint8).reshape(H,D,W)  # [y][z][x]
a=load('fill_02_column.bin'); b=load('fill_03_blob.bin')
ch=np.argwhere(a!=b); print('changed',len(ch), 'ids', np.unique(b[a!=b],return_counts=True))
c=np.array([24,18,22.]); r=np.array([9,6,7.])
for off in (0.0,0.5):
    inc=[];exc=[]
    for y in range(H):
        for z in range(D):
            for x in range(W):
                d=math.sqrt(((x+off-c[0])/r[0])**2+((y+off-c[1])/r[1])**2+((z+off-c[2])/r[2])**2)
                (inc if b[y,z,x]!=a[y,z,x] or (b[y,z,x] in (5,6,7) and d<1.6) else exc).append(d)
    inc=np.array(inc); exc=np.array(exc)
    print(f'off={off}: included d range {inc.min():.3f}..{inc.max():.3f}; excluded min d {exc.min():.3f}; excluded with d<1: {(exc<1).sum()}')
