import subprocess,sys,re
r=sys.argv[1]
def t(*a): return subprocess.run(['git','-C',r,*a],capture_output=True).stdout.decode('utf8','replace')
def funcs(src):
    out={};cur='<top>'
    for l in src.split('\n'):
        m=re.match(r'(static )?func (\w+)|^class (\w+)|^\tfunc (\w+)|^\tstatic func (\w+)',l)
        if m: cur=next(g for g in m.groups()[1:] if g)
        out.setdefault(cur,[]).append(l)
    return {k:'\n'.join(v) for k,v in out.items()}
seen=set()
for m in t('log','--first-parent','--merges','--reverse','--format=%H',sys.argv[2]).split():
    A,B=t('rev-list','--parents','-n1',m).split()[1:3]; base=t('merge-base',A,B).strip()
    fa=set(t('diff','--name-only',base,A,'--','game').split()); fb=set(t('diff','--name-only',base,B,'--','game').split())
    for f in sorted(fa&fb):
        if not f.endswith('.gd') or '/tests/' in f: continue
        o,a,b=(funcs(t('show',f'{c}:{f}')) for c in (base,A,B))
        both=[k for k in a if k!='<top>' and k in b and a[k]!=o.get(k) and b[k]!=o.get(k) and a[k]!=b[k]]
        if both: print(t('log','-1','--format=%h %s',m).strip()[:60],'|',f,'|',' '.join(both))
