import re,glob,os
G='/home/user/w/hub/docs/cloud/gate/'
left=set(open('/home/user/gt8/sweep.txt').read().split())
last={}; secs={}
def stamp(b):
    m=re.match(r'RES_(\d{4})_(\d{6})',b); return m.group(1)+m.group(2) if m else None
key=lambda s:('1' if s[:2] in('01',) else '0')+s
for f in glob.glob(G+'RES_*'):
    b=os.path.basename(f); s=stamp(b)
    if not s: continue
    for l in open(f,errors='replace'):
        m=re.match(r'\| (test_\w+)\b.*\|',l)
        if m:
            n=m.group(1)
            if n in left and (n not in last or key(s)>key(last[n])): last[n]=s
            k=re.findall(r'\| (\d{2,4}) \|',l)
            if k and n in left: secs[n]=int(k[0])
pick=[n for n in left if re.search(r'(live|journey|e2e|walk|play|keys|day|evening)',n)]
pick.sort(key=lambda n:key(last.get(n,'0000000000')) if n in last else '0')
print(len(pick)); print(sum(1 for n in pick if n not in last),'without a timed row')
for n in pick[:70]: print(last.get(n,'-'),secs.get(n,'?'),n)
