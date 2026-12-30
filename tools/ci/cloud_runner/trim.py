#!/usr/bin/env python3
# leaves out rows of my part that another runner names in his RES file of the core request
import glob,json,os,re
t=''.join(open(f).read() for f in glob.glob('/home/user/hub/docs/cloud/gate/RES_1229_222413_lead-core*') if 'gt7' not in f)
for f in sorted(glob.glob('/home/user/gt7/jobs/02_*.json')):
    j=json.load(open(f))
    if j.get('core') and re.search(r'\b'+re.escape(j['suite'])+r'\b',t):
        os.rename(f,'/home/user/gt7/superseded/'+os.path.basename(f)); print('LEFT TO ANOTHER',j['suite'])
# the owner's build first; the lone repeat after it, and only if that one is not red in the same way (dropped by hand)

