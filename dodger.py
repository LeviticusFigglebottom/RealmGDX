import re,glob,collections
W='/home/user/w/res/1230_195101_dungeons-bk5n_gt3/'
seen={}
for f in sorted(glob.glob(W+'SCRATCH_dodger_*.told*.log')):
    sha=re.search(r'dodger_(\w+)\.',f)[1]; first='told0' in f; lost=collections.Counter(); hits=collections.Counter(); n=collections.Counter(); pend=False
    L=open(f).read().split('\n'); prevt=1e9
    for l in L:
        m=re.match(r'     blow t=([\d.]+) hp \S+ (\S+) (\w+) lost (\d+) of',l); o=re.match(r'     other t=([\d.]+) hp \S+ lost ([\d.]+)',l)
        if m or o:
            t=float((m or o)[1])
            if t<prevt-1: lost.clear(); hits.clear(); n.clear()     # a new fight
            prevt=t
            if m:
                who='king' if 'king' in m[2] or 'draugr' in m[2] else ('rowers' if 'skeleton' in m[2] else m[2]); n[who]+=1; lost[who]+=float(m[4]); hits[who]+=float(m[4])>0
            else: lost['the ground']+=float(o[2])
        d=re.match(r'DODGER seed (\d+) \| (\w+) \| ([\d.]+) s \| king ([\d.]+)% .*phase (\d) \| kit (\d+) \| blows (.*)',l)
        if d and not (first and int(d[1])!=7):
            seen[(sha,int(d[1]))]=(d[2],d[3],d[4],int(d[5])+1,d[7].strip(),dict(lost),dict(n),dict(hits)); lost.clear(); hits.clear(); n.clear(); prevt=1e9
print("| sha | seed | won or dead | seconds | king's health left | phase | the king's blows | life lost to the king | to his rowers (their blows that hurt / all) | to the ground |\n|---|---|---|---|---|---|---|---|---|---|")
for (sha,s),(r,t,k,ph,b,lo,n,h) in seen.items():
    print(f"| {sha[:10]} | {s}{' (own)' if s==7 else ''} | {r} | {t} | {k}% | {ph} | {b.strip('{} ').replace(chr(34),'')} | {lo.get('king',0):.0f} | {lo.get('rowers',0):.0f} ({h.get('rowers',0)} / {n.get('rowers',0)}) | {lo.get('the ground',0):.0f} |")
