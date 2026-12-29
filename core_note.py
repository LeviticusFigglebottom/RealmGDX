import json,glob,os,time
W='/home/user/w/'; R=W+'res/1229_222413_lead-core_gt3/'
def go():
    J=[json.load(open(f)) for f in sorted(glob.glob(R+'*.json'))]; base=[d for d in J if '.' not in d['name']]
    ok=[d for d in base if d['verdict']=='PASS' and d['se']==0]; bad=[d for d in base if d not in ok]
    x=open(R+'REDS.md').read() if os.path.exists(R+'REDS.md') else ''
    new=f"**Part 1 of 6: {len(base)} of 183 rows run, {len(ok)} green, {len(bad)} to look at.** 6cde80064, core profile, each row as the CI runs it (its own --fixed-fps, a SCRIPT ERROR counts as red). Not run yet: {183-len(base)}.\n\nTo look at: "+(', '.join(f"{d['name']} ({d['verdict']}{', '+str(d['se'])+' SCRIPT ERROR' if d['se'] else ''})" for d in bad) or 'none')+".\n\n"+x
    p=R+'NOTE.md'
    if not os.path.exists(p) or open(p).read()!=new: open(p,'w').write(new)
while True:
    try: go()
    except Exception as e: print(e,flush=True)
    time.sleep(100)
