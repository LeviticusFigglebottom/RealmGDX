#!/usr/bin/env python3
"""sweepdrop.py: takes out of GT3's sweep what another runner's sweep page names."""
import subprocess,re,glob,os
g=lambda *a:subprocess.run(['git','-C','/home/user/w/hub',*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','claude/cloud-hub'); t=set()
for l in g('ls-tree','-r','--name-only','origin/claude/cloud-hub','docs/cloud/gate').split():
    if 'sk-after-sweep' in l and not l.endswith('_gt3.md'): t|=set(re.findall(r'test_[a-z0-9_]+',g('show','origin/claude/cloud-hub:'+l)))
n=0
for f in glob.glob('/home/user/w/q/0500_*'):
    if re.sub(r'.*__\d+_','',f)[:-5] in t: os.remove(f); n+=1
print('dropped',n,'left',len(glob.glob('/home/user/w/q/0500_*')))
