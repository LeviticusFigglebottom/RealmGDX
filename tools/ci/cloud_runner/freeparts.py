#!/usr/bin/env python3
# requests from the last 6 hours, at least 15 minutes old, with suites nobody names (what I have already looked at stands in free_seen)
import glob,re,time,os,calendar
G='/home/user/hub/docs/cloud/gate/'; now=time.time(); seen=open('/home/user/gt7/free_seen').read().split() if os.path.exists('/home/user/gt7/free_seen') else []
for f in sorted(glob.glob(G+'REQ_122[5-9]_*')+glob.glob(G+'REQ_123*')):
    n=os.path.basename(f)[4:-3]; m=re.match(r'(\d\d)(\d\d)_(\d\d)(\d\d)(\d\d)',n)
    if not m or n in seen: continue
    age=now-calendar.timegm((2026,int(m[1]),int(m[2]),int(m[3]),int(m[4]),int(m[5])))
    if not 900<age<21600: continue
    line=re.search(r'suites:(.*?)(\n- (?!\*)|\Z)',open(f).read(),re.S); s=set(re.findall(r'\btest_\w+|data_tools',line[1] if line else ''))
    t=' '.join(open(r).read() for r in glob.glob(f'{G}RES_{n}*.md'))
    if re.search(r'\b(whole|all of it|all (two|three|four|five|six|seven|eight|both)|both suites)\b',t) or 'ompleted' in t: continue
    u=[x for x in sorted(s) if not re.search(r'\b'+x+r'\b',t)]
    if u: print(n,' '.join(u))
