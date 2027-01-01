#!/usr/bin/env python3
"""borrow.py FROM TO: give tree TO the import of FROM. Only when no asset, no native source differs; new and removed class_names are put into the class list."""
import re,subprocess,sys,shutil,glob,os
os.chdir('/home/user/w');A,B=sys.argv[1:3];g=lambda t,*a:subprocess.run(['git','-C',t,*a],capture_output=True,text=True).stdout
d=[x for x in g(B,'diff','--name-only',A,B,'--','game','gdx','gdx_figure','chronicle').split('\n') if x and not re.search(r'\.(gd|md|json|py|tres|tscn|res|gdshader|gdshaderinc|gd\.uid)$|shipped_cache/.*\.bin$',x)]
if not os.path.exists(B+'/.git'): sys.exit('no checkout: '+B)
if os.environ.get('SCENEONLY'): d=[x for x in d if x!='game/project.godot']      # SCENEONLY=1: looked at, project.godot changes no import setting
own=os.environ.get('OWNLIB')      # OWNLIB=1: B has its own libraries built (toolchain --no-import); baked .res, dlls and project.godot are not import's
if own: d=[x for x in d if not re.search(r'\.(res|dll|godot)$|^(gdx|gdx_figure|chronicle)/',x)]
also=os.environ.get('ALSO')     # ALSO=TREE: pictures that differ are taken, imported, from TREE, when source and .import there are the same as in B
blob=lambda t,x:g(t,'rev-parse','HEAD:'+x).strip(); pics=[x for x in d if also and re.search(r'\.png(\.import)?$',x) and blob(also,x)==blob(B,x)]
pics=[x for x in pics if x.endswith('.png') and blob(also,x+'.import')==blob(B,x+'.import')]; d=[x for x in d if re.sub(r'\.import$','',x) not in pics]
if d: sys.exit('differs in more than scripts: '+' '.join(d[:5]))
def cl(t):
    o={}
    for l in g(t,'grep','-E','^class_name [A-Za-z0-9_]+','--','game/*.gd').splitlines():
        f,x=l.split(':',1); o[x.split()[1].rstrip(':')]=f
    return o
a,b=cl(A),cl(B)
if not os.path.isdir(B+'/game/.godot'): shutil.copytree(A+'/game/.godot',B+'/game/.godot',copy_function=lambda a,b:os.link(a,b) if '/imported/' in a else shutil.copy2(a,b))
for f in [] if own else glob.glob(A+'/game/bin/*.so'): shutil.copy2(f,B+'/game/bin/')
p=B+'/game/.godot/global_script_class_cache.cfg';s=open(p).read()
for c in [c for c in a if b.get(c)!=a[c]]:
    s,k=re.subn(r'\{[^{}]*"class": &"%s"[^{}]*\}(, )?'%c,'',s);print('-',c,k)
s=re.sub(r', *\]',']',s)
for c in [c for c in b if a.get(c)!=b[c]]:
    t=open(f'{B}/{b[c]}').read();e=re.search(r'^(?:class_name \w+ )?extends\s+(\S+)',t,re.M);x=e[1] if e else 'RefCounted'
    if x.startswith(('"',"'")): sys.exit('class '+c+' extends a path: import it')
    s=s[:s.rindex('}')+1]+', {\n"base": &"%s",\n"class": &"%s",\n"icon": "",\n"is_abstract": false,\n"is_tool": %s,\n"language": &"GDScript",\n"path": "res://%s"\n}'%(x,c,'true' if re.search(r'^@tool',t,re.M) else 'false',b[c][5:])+s[s.rindex('}')+1:];print('+',c)
open(p,'w').write(s)
if not glob.glob(B+'/game/bin/*.linux.*.so'): sys.exit('no Linux libraries in '+B+': not ready')
for y in g(A,'ls-files','-o','--exclude-standard','--','game/*.import').split():      # the .import of a picture that came without one
    if os.path.exists(B+'/'+y[:-7]) and not os.path.exists(B+'/'+y): shutil.copy2(A+'/'+y,B+'/'+y)
for x in pics:
    if not os.path.exists(B+'/'+x+'.import'): shutil.copy2(also+'/'+x+'.import',B+'/'+x+'.import')
    for f in re.findall(r'res://(\.godot/imported/[^"]+)',open(B+'/'+x+'.import').read()):
        for y in {f,re.sub(r'\.[a-z0-9]+$','.md5',f)}:
            if os.path.exists(also+'/game/'+y): os.path.exists(B+'/game/'+y) and os.remove(B+'/game/'+y); shutil.copy2(also+'/game/'+y,B+'/game/'+y); print('picture',y)
open(B+'/.go','w').close();print('ready',B)
