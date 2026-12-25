import numpy as np, math, itertools
W,H,D=48,40,44
M=0xffffffff
def h3(x,y,z):
    x=np.asarray(x,dtype=np.int64); y=np.asarray(y,dtype=np.int64); z=np.asarray(z,dtype=np.int64)
    h=(x*374761393 + y*668265263 + z*2147483647)&M; h=((h^(h>>13))*1274126177)&M; h=(h^(h>>16))&M
    return h.astype(np.float32)/np.float32(4294967296.0)
def load(n): return np.fromfile(n,dtype=np.uint8).reshape(H,D,W)
a=load('fill_02_column.bin'); b=load('fill_03_blob.bin')
Y,Z,X=np.meshgrid(np.arange(H),np.arange(D),np.arange(W),indexing='ij')
inc=(b!=a)
c=(24,18,22.); r=(9,6,7.); s=11; R=0.3
box=(np.abs(X-c[0])<=r[0]*1.6)&(np.abs(Y-c[1])<=r[1]*1.6)&(np.abs(Z-c[2])<=r[2]*1.6)
cands={'h(x,y,z)':h3(X,Y,Z),'h(x+s,y,z)':h3(X+s,Y,Z),'h(x,y+s,z)':h3(X,Y+s,Z),'h(x,y,z+s)':h3(X,Y,Z+s),'h(x,y,z)s*7919':h3(X,Y+s*7919,Z),'h(x+s*7919..)':h3(X+s*7919,Y,Z),'h(x,y,z+s*7919)':h3(X,Y,Z+s*7919),'h(x,s,z)':h3(X,np.full_like(Y,s),Z)}
for off in (0.0,0.5):
    d=np.sqrt(((X+off-c[0])/r[0])**2+((Y+off-c[1])/r[1])**2+((Z+off-c[2])/r[2])**2)
    for name,n in cands.items():
        best=(10**9,None)
        for k in np.linspace(-0.6,0.6,61):
            for cc in np.linspace(-0.3,0.3,61):
                pred=d < 1.0 + k*(n-0.5) + cc
                err=int(((pred!=inc)&box).sum())
                if err<best[0]: best=(err,(round(k,3),round(cc,3)))
        print(f'off={off} {name:18} best_err={best[0]:5} params(k,c)={best[1]}')
