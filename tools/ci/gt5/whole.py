"""whole.py REQ suite : put ALL failing lines of a run into its RES (the runner keeps 40)"""
import re,sys
r,s=sys.argv[1:3]; p=f'/home/user/hub/docs/cloud/gate/RES_{r}.md'; t=open(p).read()
L=[l for l in open(f'/home/user/gt/logs/{r}__{s}.log',errors='replace') if '[FAIL]' in l]
t,n=re.subn(r'### '+re.escape(s)+r': failing lines\n```\n.*?```',lambda m:f'### {s}: all {len(L)} failing lines\n```\n'+''.join(L)+'```',t,count=1,flags=re.S); open(p,'w').write(t); print(len(L),n)
