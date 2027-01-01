import glob,json
d='/home/user/w/res/0101_095459_dungeons-why_gt3/'
S=[]
for f in sorted(glob.glob(d+'*.json')):
    r=json.load(open(f))
    if r['verdict']=='PASS': continue
    L=[x.strip() for x in open(f[:-5]+'.log',errors='replace').read().split('\n')]
    l=[x for x in L if ('FAIL' in x and '0 FAIL' not in x) or 'SCRIPT ERROR' in x]
    S.append(f"**{r['name']}: red (exit {r['rc']}).** Every failing line, whole:\n```\n"+'\n'.join(l)+'\n```\n')
T=''
K=[]; 
for g in ['/home/user/w/res_void/falls_part1.log']+sorted(glob.glob(d+'test_db_lord_why__falls_20_lord_*.log')):
    K+=[x for x in open(g,errors='replace').read().split('\n') if 'falls of' in x or 'no place of his own' in x or 'LW4' in x]
T='\n**The table of falls (--falls=20), whole.** The run over all lords at once grew to 9.7 GB and was stopped after nineteen; the other eleven played one by one (--lord=...), so LW4 stands for each of those alone. A single lord\'s run counts as red in the exit code by its LW1 to LW3 rows for the five named lords, which are those of the plain run above. **FINAL.**\n```\n'+'\n'.join(dict.fromkeys(K))+'\n```\n'
open(d+'NOTE.md','w').write("**GT3 has the whole of this list, on a3896c308b.** test_site_ways_out ends in its known script error (no record yet): WY1, WY2 and the plants count.\n\n"+'\n'.join(S)+T)
