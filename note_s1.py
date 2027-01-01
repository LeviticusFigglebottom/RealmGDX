import glob,os,re,json
d='/home/user/w/res/0101_125822_worldgen-s1-p4_gt3/'
L=open(d+'zz_census_steppe_riders.log',errors='replace').read().split('\n'); B=[]; cur=None
for l in L:
    if l.startswith('SCRIPT ERROR'):
        if len(B)==5: break
        cur=[l]; B.append(cur)
    elif cur is not None and l.startswith(' '): cur.append(l)
    else: cur=None
z=open(d+'zz_duties.log',errors='replace').read().split('\n') if os.path.exists(d+'zz_duties.log') else []
k=[l for l in z if l.lstrip().startswith('LACK')]; e=[l for l in z if 'SCRIPT ERROR' in l]
done=os.path.exists(d+'zz_duties.json')
t='**1. zz_census people:steppe_riders:1, the first five SCRIPT ERRORs whole, on 81a4b0b48b:**\n```\n'+'\n'.join('\n'.join(b) for b in B)+'\n```\n\n**2. zz_duties, every line that begins with LACK'+('' if done else ' (it runs)')+':**\n```\n'+('\n'.join(k) or '(none)' )+'\n```\n'
if e: t+=f'zz_duties threw {len(e)} SCRIPT ERROR lines, the first: {e[0]}\n'
open(d+'NOTE.md','w').write(t); print(len(B),len(k),done,len(t))
