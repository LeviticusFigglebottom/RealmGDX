import re,glob,os
G='/home/user/w/hub/docs/cloud/gate/'
R={}
for f in (sorted(glob.glob(G+'REQ_1231_*.md'))+sorted(glob.glob(G+'REQ_01*.md'))):
    t=open(f).read(); b=os.path.basename(f)[4:-3]
    br=re.search(r'^- branch: *(\S+)',t,re.M); c=re.search(r'^- commit: *(\S+)',t,re.M); s=re.search(r'^- suites:(.*)',t,re.M)
    R[b]=(br and br[1],c and c[1][:8],set(re.findall(r'test_\w+',s[1])) if s else set())
for b,(br,c,s) in R.items():
    res=glob.glob(G+'RES_'+b+'*')
    named=set(re.findall(r'test_\w+',' '.join(open(x).read() for x in res)))
    left=s-named
    if not left: continue
    later={}
    for b2,(br2,c2,s2) in R.items():
        if (b2[0]=='0',b2)>(b[0]=='0',b) and br2==br and c2!=c:
            for x in left&s2: later[x]=b2
    free=left-set(later)
    if len(b)>0: print(b,c,(br or '')[7:],'| superseded',len(later),sorted(set(later.values()))[-1:] ,'| free',len(free),' '.join(sorted(free))[:420])
