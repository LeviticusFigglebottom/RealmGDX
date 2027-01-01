#!/usr/bin/env python3
"""share.py: identical files under game/.godot/imported of finished trees (.go) become one file (hard links). They are only read; a tree that is still to be imported is left alone."""
import os,glob,re
W='/home/user/w/';seen={};saved=0
q=open(W+'tc_queue').read().split()
for g in sorted(glob.glob(W+'*/.go')):
    t=g[len(W):].split('/')[0]
    if t in q and not os.path.exists(g): continue
    d=W+t+'/game/.godot/imported/'
    if not os.path.isdir(d): continue
    for e in os.scandir(d):
        s=e.stat()
        if s.st_size<8192: continue
        k=(e.name,s.st_size);f=seen.get(k)
        if f is None: seen[k]=(e.path,s.st_ino); continue
        if f[1]==s.st_ino: continue
        with open(f[0],'rb') as a,open(e.path,'rb') as b:
            if a.read()!=b.read(): continue
        os.link(f[0],e.path+'.lnk'); os.replace(e.path+'.lnk',e.path); saved+=s.st_size
seen={}
for g in sorted(glob.glob(W+'*/.go')):
    r=os.path.dirname(g)
    for top,ds,fs in os.walk(r):
        ds[:]=[x for x in ds if x not in('.git','.godot')]
        for n in fs:
            if not re.search(r'\.(ogg|wav|png|jpg|dll|so|glb|bin|exe|ttf|otf|zip|gz|webp)$',n): continue
            p=top+'/'+n;s=os.lstat(p)
            if s.st_size<32768 or os.path.islink(p): continue
            k=(p[len(r):],s.st_size);f=seen.get(k)
            if f is None: seen[k]=(p,s.st_ino); continue
            if f[1]==s.st_ino: continue
            with open(f[0],'rb') as a,open(p,'rb') as b:
                if a.read()!=b.read(): continue
            os.link(f[0],p+'.lnk'); os.replace(p+'.lnk',p); saved+=s.st_size
print('shared %.1f GB'%(saved/1e9))
