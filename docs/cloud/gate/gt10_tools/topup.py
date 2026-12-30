#!/usr/bin/env python3
"""takes up to N rows of the full batch that nobody has named, from the end of the list"""
import re,subprocess,os,sys
n=int(sys.argv[1]) if len(sys.argv)>1 else 12; Q='1229_222413_lead-core_gt10'
o=subprocess.run(['python3','open_core.py'],capture_output=True,text=True).stdout
mine=open('jobs.jsonl').read()
r=[(int(a),s) for a,s in re.findall(r'(\d+):(test_\w+)\[\]',o) if '|%s|'%s not in mine]
r=sorted(r,reverse=True)[:n]
if not r: print('PART: nothing unnamed is left'); sys.exit(0)
subprocess.run(['python3','add.py',Q,'claude/cloud-z-r29','6cde800646697476d78f816db49064e1c4cd1d95','5',*[s for _,s in r]],env=dict(os.environ,CHAIN='again 86ae59887d17f9c17901e4ab49d78837c8509591'),capture_output=True)
f='notes/'+Q+'.md'; s=open(f).read(); import time
s=re.sub(r'Rows 724 to 754[^\n]*still free\.','',s)
s=s.replace('\n\n**Reds','\n\n**Also taken by GT10, %s UTC (nobody had named them):** %s.\n\n**Reds'%(time.strftime('%H:%M',time.gmtime()),', '.join('%d %s'%x for x in r)),1); open(f,'w').write(s)
subprocess.run(['python3','runner.py',Q],capture_output=True); print('entered',r)
