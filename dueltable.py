#!/usr/bin/env python3
"""dueltable.py <req_gt3>: runs of duel2 named <Tree><number>_<what>: one table, trees side by side"""
import glob,re,sys,collections
R=collections.OrderedDict(); T=set()
for f in glob.glob(f'/home/user/w/res/{sys.argv[1]}/[A-Z][0-9]_*.log'):
    b=f.split('/')[-1][:-4]; L=[re.sub(r'^DUEL .*?seed \d+: ','',l) for l in open(f) if l.startswith('DUEL')]
    c=collections.Counter(); n=0
    for l in L:
        m=re.match(r"(WON|dead) (\d+) s king (\d+)% hero (\d+)%.*? king's \{(.*?)\} hurt by \{(.*?)\}",l)
        if not m: continue
        n+=1; c['won']+=m[1]=='WON'; c['s']+=int(m[2]); c['king']+=int(m[3]); c['hero']+=int(m[4])
        for k,v in re.findall(r'"([^"]+)": ([\d.]+)',m[5]): c['h:'+k]+=int(v)
        for k,v in re.findall(r'"([^"]+)": ([\d.]+)',m[6]): c['l:'+(k if k.startswith('king') else 'people')]+=float(v)
    if n: R[b[1:],b[0]]=(c,n,len(set(L))); T.add(b[0])
print('| run | tree | won | different | s | hero left | king left | dodged | hit | guard broken | parried | blocked | lost to plain | heavy | sweep | his people |\n|'+'---|'*16)
for k in sorted(R):
    c,n,d=R[k]; a=lambda x:f'{c[x]/n:.0f}'
    other=sum(v for x,v in c.items() if x.startswith('l:king') and x not in('l:king:','l:king:plain','l:king:heavy','l:king:sweep'))
    print(f"| {k[0]} | {k[1]} | {c['won']} of {n} | {d} | {a('s')} | {a('hero')} % | {a('king')} % | {c['h:dodged']} | {c['h:hit']} | {c['h:guard_break']} | {c['h:parried']} | {c['h:blocked']} | {(c['l:king:']+c['l:king:plain'])/n:.0f} | {a('l:king:heavy')} | {a('l:king:sweep')} | {a('l:people')} |"+(f' (other from him {other/n:.0f})' if other>0 else ''))
