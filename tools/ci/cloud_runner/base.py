# base.py REQ BASETREE suite...: queue the base run of a red by hand
import sys,json,glob,os
R='/home/user/gt7'; q,b,*ss=sys.argv[1:]
for s in ss:
    for f in glob.glob(R+'/jobs/*.done')+glob.glob(R+'/jobs/*.run'):
        j=json.load(open(f))
        if j['req']==q and j['suite']==s and not j.get('isbase'):
            k=dict(j,id=j['id']+'_base',tree=b,base=None,isbase=1); json.dump(k,open(f'{R}/jobs/{j["prio"]}_000b_{k["id"]}.json','w')); print('queued',s); break
d=json.load(open(R+'/desc.json')); d[q]['base']='base '+json.load(open(R+'/shas.json'))[b]; json.dump(d,open(R+'/desc.json','w'),indent=1)
