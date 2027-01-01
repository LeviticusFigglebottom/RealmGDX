import glob,json
d='/home/user/w/res/0101_084528_dungeons-mound2_gt3/'
S=[]
for f in sorted(glob.glob(d+'*.json')):
    r=json.load(open(f))
    if r['verdict']=='PASS': continue
    L=[x.strip() for x in open(f[:-5]+'.log',errors='replace').read().split('\n')]
    l=[x for x in L if ('FAIL' in x and '0 FAIL' not in x) or 'SCRIPT ERROR' in x]
    S.append(f"**{r['name']}: red (exit {r['rc']}).** Every failing line, whole:\n```\n"+'\n'.join(l)+'\n```\n')
open(d+'NOTE.md','w').write("**GT3 has the whole of this list, on 7b42c92862, one suite at a time. FINAL: every suite has run.** What has ended stands in the table.\n\n**test_site_ways_out:** after the SCRIPT ERROR at test_site_ways_out.gd:92 (a Nil where a Dictionary is wanted) nothing more came for four minutes; GT3 stopped it, its exit code is GT3's. WY1 and WY2 stood by then.\n\n"+'\n'.join(S))
