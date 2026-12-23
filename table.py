#!/usr/bin/env python3
"""table.py req : markdown rows + failing lines"""
import sys,json,glob,re
def nse(d):
    try: return len(re.findall(r'^SCRIPT ERROR:',open(f"/home/user/w/res/{sys.argv[1]}/{d['name']}.log",errors='replace').read(),re.M))
    except OSError: return 0
rs=sorted((json.load(open(f)) for f in glob.glob(f'/home/user/w/res/{sys.argv[1]}/*.json')),key=lambda d:d['name'])
print(f"{sum(d['verdict']=='PASS' for d in rs)} pass, {sum(d['verdict']!='PASS' for d in rs)} not; SCRIPT ERROR lines {sum(nse(d) for d in rs)}; leaks at exit: {', '.join(d['name'] for d in rs if d['leak']) or 'none'}\n\n| suite | verdict | seconds | peak GB | jobs beside at start |\n|---|---|---|---|---|")
for d in rs: print(f"| {d['name']} | {d['verdict'] if d['verdict']=='PASS' else '**'+d['verdict']+'**'} | {d['sec']} | {d['peak']} | {d['beside']} |")
for d in rs:
    if d['verdict']=='PASS' and not nse(d): continue
    L=open(f"/home/user/w/res/{sys.argv[1]}/{d['name']}.log",errors='replace').read().splitlines()
    k=[l for l in L if re.search(r'FAIL|SCRIPT ERROR|not ok|BAD',l)][:25] or L[-12:]
    print(f"\n{d['name']}:\n```\n"+'\n'.join(x[:400] for x in k)+"\n```")

for d in rs:
    if d['name'].startswith('test_region_lands_'):
        L=open(f"/home/user/w/res/{sys.argv[1]}/{d['name']}.log",errors='replace').read().splitlines()
        print(f"\n{d['name']}, all L, T, W, Q and S lines:\n```\n"+'\n'.join(l for l in L if re.match(r'[LTQSW] ',l))+"\n```")

for d in rs:
    if d['name'].startswith(('test_ways_ridden_alone','test_home_land_climate','test_ways_ridden_set_0','test_site_ladders')):
        print(f"\n{d['name']}, whole output:\n```\n"+open(f"/home/user/w/res/{sys.argv[1]}/{d['name']}.log",errors='replace').read().rstrip()+"\n```")

for d in rs:
    if re.match(r'mem_r\d_held\d',d['name']):
        L=open(f"/home/user/w/res/{sys.argv[1]}/{d['name']}.log",errors='replace').read().splitlines()
        print(f"\n{d['name']}:\n```\n"+'\n'.join(l[:400] for l in L if re.match(r'G round|G    (let|whole|static)|PEAK_RSS',l))+"\n```")

if 'dungeons' in sys.argv[1]:
    for f in sorted(glob.glob(f'/home/user/w/res/{sys.argv[1]}/bots*.log')):
        L=[l[:1500] for l in open(f,errors='replace').read().splitlines() if re.match(r'BOT_(SUMMARY|FAULT)|SCRIPT ERROR',l)]
        if L: print(f"\n{f.split('/')[-1]}:\n```\n"+'\n'.join(L)+"\n```")
