import subprocess,re
for f in subprocess.run(['git','ls-files','game/*.gd'],capture_output=True,text=True).stdout.split():
    seen={};cls=''
    try: L=open(f,encoding='utf8').read().split('\n')
    except Exception: continue
    for i,l in enumerate(L,1):
        m=re.match(r'class (\w+)',l)
        if m: cls=m[1]
        elif re.match(r'(static )?(func|var|const)|@',l): cls=''
        m=re.match(r'\t?(?:static )?(?:func|var|const) (\w+)',l)
        if m and (l[0]!='\t' or cls):
            k=(cls,m[1])
            if k in seen: print(f,k,seen[k],i)
            seen[k]=i
