# before.py REQ suite...: a red once more on the same tree with the old beginning (T's lists)
import sys,json,glob
R='/home/user/gt7/'; q,*ss=sys.argv[1:]
for s in ss:
    f=[f for f in glob.glob(R+'jobs/*.done') if json.load(open(f))['req']==q and json.load(open(f))['suite']==s][0]; j=json.load(open(f))
    j.update(id=j['id']+'_before',suite=s+':REALM_TEST_AS_BEFORE=1',kind='sh',script=f"REALM_TEST_AS_BEFORE=1 exec $GODOT --headless {' '.join(j.get('pre',[]))} --path game --script {j['script']}",base=None)
    json.dump(j,open(f"{R}jobs/000_000b_{j['id']}.json",'w')); print('queued',s)
