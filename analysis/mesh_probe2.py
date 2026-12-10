import numpy as np, colorsys
# rebuild the harness palette & volume in numpy
pal={}
for i in range(1,32):
    h=i/32; s=0.6; v=0.4+0.5*(i%3)/2
    r,g,b=colorsys.hsv_to_rgb(h,s,v); pal[i]=np.array([r,g,b],dtype=np.float32)
def q8(x): return np.round(x*255)/255
for s in (0,1,2):
    V=np.fromfile(f'mesh_full_s{s}_a0.bin','<f4').reshape(-1,4,3); N=np.fromfile(f'mesh_full_s{s}_a1.bin','<f4').reshape(-1,4,3)[:,0]
    C=np.fromfile(f'mesh_full_s{s}_a3.bin','<f4').reshape(-1,4,4); U=np.fromfile(f'mesh_full_s{s}_a4.bin','<f4').reshape(-1,4,2)[:,0]
    U2=np.fromfile(f'mesh_full_s{s}_a5.bin','<f4').reshape(-1,4,2)[:,0]
    print('===== surface',s,'quads',len(V))
    # voxel coords from uv2 and quad centre minus normal*0.5
    cen=V.mean(1)*16 - N*0.5; vox=np.floor(cen+1e-4).astype(int)
    # brightest vertex per quad / palette colour for matched ids: try to infer id by best match of max-vertex colour
    ratios=[]; 
    for qi in range(0,len(V),max(1,len(V)//400)):
        cmax=C[qi,:,:3].max(0)
        best=min(pal, key=lambda k: np.abs(cmax/ (cmax.max()+1e-9) - pal[k]/pal[k].max()).sum())
        ratios.append((C[qi,:,0]/pal[best][0]).round(3).tolist()+[round(float(C[qi,0,3]),3), N[qi].tolist(), best])
    for r in ratios[:12]: print('  vertex/palette ratios', r[:4], 'alpha', r[4], 'normal', r[5], 'id?', r[6])
    rr=np.array([r[:4] for r in ratios]).ravel(); print('  distinct ratio values', np.unique(rr.round(2))[:20])
    # alpha by normal direction
    for n in np.unique(N.round(0),axis=0):
        m=(N.round(0)==n).all(1); print('  normal',n.tolist(),'alpha mean',round(float(C[m,0,3].mean()),3),'min',round(float(C[m,0,3].min()),3),'max',round(float(C[m,0,3].max()),3),'n',int(m.sum()))
