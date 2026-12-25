"""open.py [HHMM]: today's requests from that time on: each suite nobody has named or answered"""
import subprocess,re,sys
g=lambda *a: subprocess.run(['git','-C','/home/user/RealmGDX',*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','claude/cloud-hub'); H='origin/claude/cloud-hub'
T=g('ls-tree','--name-only',H,'docs/cloud/gate/').split(); a=(sys.argv[1] if len(sys.argv)>1 else '1900').ljust(6,'0'); lo=int(a)
for t in T:
    m=re.search(r'REQ_(1224|1225)_(\d+)_(.*)\.md',t)
    if not m or m[1]=='1224' or int(m[2])<lo: continue
    q=g('show',H+':'+t); n=f'{m[1]}_{m[2]}_{m[3]}'
    s=re.findall(r'\b(test_\w+|data_tools|caches)\b',(re.search(r'suites:(.*)',q,re.S) or ['',''])[1])
    v=' '.join(g('show',H+':'+x) for x in T if f'RES_{n}' in x)
    o=[x for x in dict.fromkeys(s) if x not in v]; whole='all of it' in v
    br=(re.search(r'branch: (\S+)',q) or ['','?'])[1]
    if o and not whole: print(f"{n} [{br}] {len(o)} of {len(dict.fromkeys(s))} open: {' '.join(o)}")
