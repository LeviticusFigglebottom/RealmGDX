import json,glob,re,sys
o=[]
stk=[]
for f in sorted(glob.glob('/home/user/gt7/logs/1230_111443*barrow_road_seed*.log')):
    s=re.search(r'seed(\d+)',f)[1]; t=open(f,errors='replace').read(); 
    if 'SUMMARY' not in t and 'BOT_TABLE' not in t: o.append(f'\n**Seed {s}: still running or cut, no verdict.**'); 
    o.append(f'\n**Point 1, seed {s}**\n```')
    for l in t.split('\n'):
        if re.match(r'\s*\[(PASS|FAIL)|SUMMARY|BOT_TABLE|\| (kind|barrow)|\|---',l.strip()) : o.append(l.strip()[:600])
        elif 'BOT_ROW' in l and '{' in l:
            r=json.loads(l[l.index('{'):]); fl=[{'at_s':x.get('at_s'),'room':x.get('room'),'by':x.get('by'),'lord':x.get('lord'),'level':x.get('level')} for x in r.get('falls',[])]
            o.append('BOT_ROW '+json.dumps({k:r.get(k) for k in('skill','seed','ended','deaths','boss_reached','boss_slain')})); 
            if r.get('ended')=='stuck':
                k=[x for x in t[:t.index(l)].split('\n') if x.startswith('  bot') or x.startswith('   task')][-30:]; stk.append(f'\n**Seed {s}, {r["skill"]}: stuck; the last 30 bot and task lines before its row**\n```\n'+'\n'.join(x[:260] for x in k)+'\n```')
            if fl: o.append('  falls '+json.dumps(fl)[:1500])
    o.append('```')
print('\n'.join(o+stk))
