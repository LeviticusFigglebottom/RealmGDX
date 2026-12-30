#!/usr/bin/env python3
"""puts runner/handoff_text.md (its first line is the heading) at the head of STATUS_GT3.md, in place of its last state"""
import subprocess,os
W='/home/user/w'; sec=open(W+'/runner/handoff_text.md').read().rstrip()+'\n\n'; h=sec.split(' (')[0]
subprocess.run(['git','-C',W+'/hub','fetch','-q','origin','claude/cloud-hub'])
t=subprocess.run(['git','-C',W+'/hub','show','origin/claude/cloud-hub:docs/cloud/STATUS_GT3.md'],capture_output=True,text=True).stdout
assert t.startswith('# STATUS GT3')
if '\n'+h in t: i=t.index('\n'+h)+1; j=t.index('\n## ',i+5)+1; t=t[:i]+sec+t[j:]
else: j=t.index('\n## ')+1; t=t[:j]+sec+t[j:]
p=W+'/stage/docs/cloud/STATUS_GT3.md'; os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(t)
print(subprocess.run([W+'/say.sh','GT3: handoff of 30 December','','docs/cloud/STATUS_GT3.md'],capture_output=True,text=True).stdout)
