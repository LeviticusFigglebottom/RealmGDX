exec(open('../../analysis/noise_fit.py').read().split("\ndef VNx")[0].replace("best=None","best=None\nlayouts={'x,seed,z':layouts['x,seed,z']}\ncurves={'smooth':curves['smooth']}"), globals())
def VNx(x,z,s): return vn(x,z,s,layouts['x,seed,z'],curves['smooth'],False)
for i in [0,6,12,18]:
    x,z,s,o=pts[i]; print(i,'oct',o,'fbm',FB[i],'vn(x,z,s)',VNx(x,z,s),'vn(x,z,s+1)',VNx(x,z,s+1))
    # search: which (scale, seed shift) reproduces fbm for 1 octave
    for sc in (1.0,0.5,2.0,0.25,0.1,0.05,1/16,1/32,1/64,1/8):
        for ds in range(-2,40):
            if abs(VNx(f(x*sc),f(z*sc),s+ds)-FB[i])<2e-6: print('   1-oct match: scale',sc,'seed+',ds)
print('---multi')
seeds={'s':lambda s,o:s,'s+o':lambda s,o:s+o,'s+o*31':lambda s,o:s+o*31,'s*31+o':lambda s,o:s*31+o,'s+o*1013':lambda s,o:s+o*1013,'s+o*7':lambda s,o:s+o*7,'s+o*17':lambda s,o:s+o*17,'s+o*101':lambda s,o:s+o*101,'s+o*13':lambda s,o:s+o*13,'s+o*57':lambda s,o:s+o*57}
for sn,sf in seeds.items():
  for lac in (2.0,1.9,2.1,2.03,1.97,2.13,1.87,2.17):
    for gain in (0.5,):
      for order in ('fr_after','amp_mul_first'):
        got=[]
        for x,z,s,o in pts[:120]:
          amp=f(0.5); fr=f(1); tot=f(0)
          for k in range(o):
            tot=f(tot+f(amp*VNx(f(x*fr),f(z*fr),sf(s,k)))); amp=f(amp*f(gain)); fr=f(fr*f(lac))
          got.append(tot)
        got=np.array(got,dtype=np.float32); close=int((np.abs(got-FB[:120])<3e-6).sum())
        if close>25: print(f'seed={sn:8} lac={lac} close={close}/120 exact={int((got.view(np.uint32)==FB[:120].view(np.uint32)).sum())}')
