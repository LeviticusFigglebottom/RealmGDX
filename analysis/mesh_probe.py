import numpy as np
def arr(tag,s,a,dt,w): return np.fromfile(f'{tag}_s{s}_a{a}.bin',dtype=dt).reshape(-1,w)
for s in range(3):
    V=arr('mesh_full',s,0,'<f4',3); N=arr('mesh_full',s,1,'<f4',3); T=arr('mesh_full',s,2,'<f4',4); C=arr('mesh_full',s,3,'<f4',4)
    U=arr('mesh_full',s,4,'<f4',2); U2=arr('mesh_full',s,5,'<f4',2); I=np.fromfile(f'mesh_full_s{s}_a12.bin',dtype='<i4')
    print(f'===== surface {s}: verts {len(V)} quads {len(V)//4} idx {len(I)}')
    print(' first quad verts*16:', (V[:4]*16).round(3).tolist()); print(' idx[:6]', I[:6].tolist())
    print(' normals uniq', np.unique(N.round(3),axis=0).tolist()[:8])
    print(' tangent uniq', np.unique(T.round(3),axis=0).tolist()[:8])
    print(' color sample', C[:4].round(4).tolist(), ' alpha uniq', np.unique(C[:,3].round(3))[:12])
    print(' uv sample', U[:4].round(4).tolist(), ' uv range', U.min(0), U.max(0))
    print(' uv2 sample', U2[:4].round(4).tolist(), ' uv2 uniq x', np.unique(U2[:,0].round(3))[:10], ' y', np.unique(U2[:,1].round(3))[:10])
    # quad sizes: greedy?
    q=V.reshape(-1,4,3); ext=(q.max(1)-q.min(1))*16; print(' quad extents (voxels) uniq', np.unique(ext.round(2),axis=0)[:8].tolist(), '...count of >1:', int((ext>1.01).any(1).sum()))
