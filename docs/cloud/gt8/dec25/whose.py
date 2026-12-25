#!/usr/bin/env python3
# writes the table "whose red" into the notes of every switch request (prefix s?) from done/ and logs/
import os,re
B='/home/user/gt8/'; M={l.split()[0]:l.split()[1] for l in open(B+'map') if l[:1]=='s' and 'switch' in l}
def rows(n):
    p=B+'logs/'+n+'.log'
    return {re.sub(r'\d[\d.]*','#',re.split(r' \[| -- | — ',l.strip()+' ')[0] if not l.strip().startswith('[') else re.split(r' -- | — ',l.strip()+' ')[0])[:110]:l.strip()[:230] for l in open(p,errors='replace') if re.search(r'FAIL|SCRIPT ERROR:',l) and not re.search(r'SUMMARY|^TEST ',l)} if os.path.exists(p) else {}
for p,r in M.items():
    out=[]
    for d in sorted(os.listdir(B+'done')):
        m=re.match(p+r'\.BASE_REGION_0_(.*)',d)
        if not m: continue
        s=m[1]; rc=open(B+'done/'+d).read().split()[0][3:]; a=rows(f'{p}.again_{s}') or rows(f'{p}.{s}'); b=rows(d)
        if rc in('137','143','124'): w='no verdict yet: the run with REALM_REGION=0 was cut'; k=a
        elif rc=='0': w='**the SWITCH\'S: green with REALM_REGION=0**'; k=a
        elif set(a)<=set(b): w='the tree\'s own: the same rows red with REALM_REGION=0'; k=a
        else: w='**in part the SWITCH\'S: these rows are red only with the country on**'; k={x:a[x] for x in a if x not in b}
        out.append(f"| {s} | {w} | {'<br>'.join(v.replace('|','/') for v in list(k.values())[:6])} |")
    f=B+f'notes_{r}.md'; T=open(f).read(); t=re.sub(r'\n<!-- whose -->.*?(<!-- /whose -->|\Z)','',T,flags=re.S).rstrip()
    if out: t+='\n<!-- whose -->\n\n| red suite | whose | rows |\n|---|---|---|\n'+'\n'.join(out)+'\n<!-- /whose -->'
    open(f,'w').write(t+'\n')
