#!/usr/bin/env python3
# rep.py <logprefix> <req> <branch@commit> [--table]: writes a RES section from done/ and logs/
import sys,os,re,subprocess,time,glob
pre,req,br=sys.argv[1:4]
B='/home/user/gt8/'; G='/home/user/w/hub/docs/cloud/gate/'
names=lambda d:[f for f in os.listdir(B+d) if (f.split('_',1)[1] if d=='jobs' else f).startswith(pre+'.')]
done=sorted(names('done')); togo=len(names('jobs'))+len(names('running'))
st='final' if not togo else f'part, {togo} to come'
o=[f'# Result {req} ({st}, {time.strftime("%H:%M",time.gmtime())} UTC, by GT8)',
f'- branch: {br}; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly','',
'| part | rc | s | SCRIPT ERROR | leak lines |','|---|---|---|---|---|']
det=[];rows=[]
for n in done:
  d=dict(x.split('=') for x in open(B+'done/'+n).read().split())
  s=n[len(pre)+1:]; o.append(f"| {s} | {d['rc']} | {d['secs']} | {d['se']} | {d['leak']} |")
  L=open(B+'logs/'+n+'.log',errors='replace').read().splitlines()
  rows+=[l for l in L if l.startswith(('BOT_ROW','PLAY_ROW','CONTENT','LOOP','DIGEST'))]
  pat=r'^\s*\[FAIL|FAIL\b|^SUMMARY|SCRIPT ERROR|BOT_SUMMARY|BOT_FAULT|PLAY_FAIL|passed|NO_SUCH|WEAPON FIT'
  k=[l[:1500] for l in L if re.search(pat,l) and not l.startswith(('BOT_ROW','PLAY_ROW','CONTENT','LOOP','DIGEST'))]
  idle=sum(l.startswith('PLAY_IDLE') for l in L)
  if any('PLAY_ROW' in l or 'PLAY_IDLE' in l for l in L): k.append(f'PLAY_IDLE lines: {idle}')
  if d['rc']!='0' and len(k)<3: k+=['(tail)']+[l[:300] for l in L[-8:]]
  if n[:3] in ('e9.','m7.') and 'moments_' in n: k=[l[:4000] for l in L if 'FAIL' in l or 'SCRIPT ERROR' in l or l.startswith('SUMMARY') or any(m in l for m in ('MO2 ','MO8 ','MO30'))]
  if n[:2] in ('c4','c5','c6') and 'dungeon_plan' in n: k=[l[:4000] for l in L if 'FAIL' in l or '[G:' in l or l.startswith('SUMMARY')]
  if 'byhand' in n or 'h5.closed' in n or 'site_closed' in n: k=[f"PASS lines: {sum('[PASS]' in l for l in L)}"]+[l[:4000] for l in L if ('closed' in n or '[PASS]' not in l) and l.strip()]
  if 'ladders' in n or 'ladder_in_play' in n or 'growth_by' in n or 'puzzles_by_hand' in n or 'n1.moments' in n: k=[l[:3000] for l in L]
  nr=sum(l.startswith(('BOT_ROW','PLAY_ROW','CONTENT','LOOP','DIGEST')) for l in L)
  if nr:k.append(f'{nr} rows')
  det+=['',f'**{s}** (rc={d["rc"]}, {d["secs"]} s)','```']+k[:400]+['```']
if rows:
  open(G+f'RES_{req}_rows.md','w').write('\n'.join(rows)+'\n')
  o.append(''); o.append(f'All {len(rows)} rows whole: `RES_{req}_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).')
open(B+f'sec_{req}.md','w').write('\n'.join(o+det)+'\n'); print('\n'.join(o+det))
