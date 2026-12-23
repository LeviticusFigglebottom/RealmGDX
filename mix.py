"""order prio 03/04: two rows of the playtest's core list for each row of the other prio-03 requests (which go round-robin)"""
import glob,os,re,itertools
W='/home/user/w/q/'; a=[];b={}
for f in sorted(glob.glob(W+'0[34]_*')):
    n=os.path.basename(f); m=re.match(r'0[34]_(?:\d{3}_)?(1223_\d{6}_[\w-]+?__.*)$',n)
    if not m: print('left',n); continue
    r=m[1].split('__')[0]
    if 'playtest3_b' in r: a.append((f,m[1]))
    elif n.startswith('03'): b.setdefault(r,[]).append((f,m[1]))
a.sort(key=lambda x:x[1]); o=[x for t in itertools.zip_longest(*b.values()) for x in t if x]; seq=[]
while a or o:
    seq+=a[:2]; a=a[2:]
    if o: seq.append(o.pop(0))
for i,(f,n) in enumerate(seq): 
    t=f'{W}03_{i:03d}_{n}'
    if os.path.exists(f): os.rename(f,t+'.x')
for f in glob.glob(W+'*.x'): os.rename(f,f[:-2])
print(len(seq),'ordered')
