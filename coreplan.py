import re,glob,json,os,subprocess,sys
W='/home/user/w/'; part=int(sys.argv[1]); prio=sys.argv[2]
pk={}; sec={}
for f in glob.glob(W+'hub/docs/cloud/gate/RES_122[3-9]*.md'):
    for l in open(f,errors='replace'):
        m=re.match(r'^\| (test_\w+)[^|]*\|(.*)\|\s*$',l)
        if not m: continue
        c=[x.strip() for x in m[2].split('|')]
        d=[float(x) for x in c if re.fullmatch(r'\d{1,2}\.\d',x)]
        i=[int(x) for x in c if re.fullmatch(r'\d{1,4}',x)]
        if d: pk[m[1]]=max(pk.get(m[1],0),max(d))
        if i: sec[m[1]]=max(sec.get(m[1],0),max(i) if max(i)<3000 else 0)
rows=[l.rstrip('\n') for l in open(W+'core.list')][:1093]
mine=[(k+1,rows[k]) for k in range(part-1,len(rows),6)]
n='1229_222413_lead-core_gt3'; un=0; big=0; tot=0; cp={}
for k,l in mine:
    kind,name,rest=re.match(r'(\S+)\s+(.+?)\s{2,}((?:res://|-).*)$',l).groups()
    lab=re.sub(r'\W+','_',name).strip('_')
    if kind=='PY': cmd='python3 '+rest; mem=.5
    else:
        p=W+'core/game/'+rest.replace('res://',''); fps=''
        if not os.path.exists(p): print('NO FILE',name,rest); continue
        for h in open(p,errors='replace').read().split('\n')[:80]:
            m=re.search(r'--fixed-fps +(\d+)',h)
            if h.startswith('##') and os.path.basename(p) in h and m: fps=f'--fixed-fps {m[1]} '; break
        cmd=f'exec $G --headless {fps}--path game --script {rest}'
        mem=round(pk[name]+.4,1) if name in pk else 3.7; un+=name not in pk; mem=max(mem,.8); cp[os.path.basename(rest)[:-3]]=max(mem-.3,.6)
    tot+=sec.get(name,60); json.dump(dict(req=n,name=lab,wt=W+'core',cmd=cmd,guard=2700,mem=mem),open(f'{W}q/{prio}_{n}__{k:04d}_{lab}.json','w'))
try: old=json.load(open(W+'core_peaks.json'))
except Exception: old={}
old.update(cp); json.dump(old,open(W+'core_peaks.json','w')); print(len(mine),'rows;',un,'without a known peak; about',round(tot/60),'minutes of runs')
