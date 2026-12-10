import numpy as np, itertools, math
M=0xffffffff
def h1(x,y,z):
    h=(x*374761393 + y*668265263 + z*2147483647)&M; h=((h^(h>>13))*1274126177)&M; return np.float32((h^(h>>16))&M)/np.float32(4294967296.0)
VN=np.frombuffer(open('noise_value.f32','rb').read(),dtype='<f4')
FB=np.frombuffer(open('noise_fbm.f32','rb').read(),dtype='<f4')
pts=[(-37.3+i*0.731, 11.9-i*0.377, i%5, 1+i%6) for i in range(600)]
f=np.float32
curves={'smooth':lambda t:t*t*(f(3)-f(2)*t),'quintic':lambda t:t*t*t*(t*(t*f(6)-f(15))+f(10)),'linear':lambda t:t,'cos':lambda t:f((1-math.cos(float(t)*math.pi))*0.5)}
layouts={'x,seed,z':lambda x,z,s:h1(x,s,z),'x,z,seed':lambda x,z,s:h1(x,z,s),'seed,x,z':lambda x,z,s:h1(s,x,z),'x,0,z+s*K':lambda x,z,s:h1(x+s*1013,0,z),'x,s*7919,z':lambda x,z,s:h1(x,s*7919,z),'x,z,s*7919':lambda x,z,s:h1(x,z,s*7919)}
def vn(x,z,s,lay,cur,xf=True):
    X=f(x); Z=f(z); ix=int(math.floor(X)); iz=int(math.floor(Z)); tx=X-f(ix); tz=Z-f(iz)
    u=cur(tx); v=cur(tz)
    a=lay(ix,iz,s); b=lay(ix+1,iz,s); c=lay(ix,iz+1,s); d=lay(ix+1,iz+1,s)
    return f(a+(b-a)*u + (c-a)*v + (a-b-c+d)*u*v) if not xf else f((a+(b-a)*u)+((c+(d-c)*u)-(a+(b-a)*u))*v)
best=None
for ln,lay in layouts.items():
    for cn,cur in curves.items():
        for xf in (True,False):
            got=np.array([vn(x,z,s,lay,cur,xf) for x,z,s,_ in pts[:200]],dtype=np.float32)
            close=int((np.abs(got-VN[:200])<2e-6).sum()); exact=int((got.view(np.uint32)==VN[:200].view(np.uint32)).sum())
            if close>20: print(f'{ln:12} {cn:8} lerpform={xf} close={close}/200 exact={exact}/200')

def VNx(x,z,s): return vn(x,z,s,layouts['x,seed,z'],curves['smooth'],False)
allv=np.array([VNx(x,z,s) for x,z,s,_ in pts],dtype=np.float32); print('value_noise all 600 exact:',int((allv.view(np.uint32)==VN.view(np.uint32)).sum()))
seeds={'s':lambda s,o:s,'s+o':lambda s,o:s+o,'s+o*31':lambda s,o:s+o*31,'s*31+o':lambda s,o:s*31+o,'s+o*1013':lambda s,o:s+o*1013,'s^o':lambda s,o:s^o,'s+o*7':lambda s,o:s+o*7,'s+o*17':lambda s,o:s+o*17,'s+o*101':lambda s,o:s+o*101}
for sn,sf in seeds.items():
  for lac in (2.0,2.03,1.97,2.1,1.9):
    for gain in (0.5,0.45,0.55):
      for norm in ('sum','none'):
        for off in (0.0,17.31,100.0):
          got=[]
          for x,z,s,o in pts[:120]:
            amp=f(1); fr=f(1); tot=f(0); ns=f(0)
            for k in range(o):
                tot=f(tot+f(amp*VNx(f(x*fr)+f(off*k),f(z*fr)+f(off*k),sf(s,k)))); ns=f(ns+amp); amp=f(amp*f(gain)); fr=f(fr*f(lac))
            got.append(f(tot/ns) if norm=='sum' else tot)
          got=np.array(got,dtype=np.float32); close=int((np.abs(got-FB[:120])<3e-6).sum())
          if close>15: print(f'fbm seed={sn:8} lac={lac} gain={gain} norm={norm} off={off} close={close}/120 exact={int((got.view(np.uint32)==FB[:120].view(np.uint32)).sum())}')
