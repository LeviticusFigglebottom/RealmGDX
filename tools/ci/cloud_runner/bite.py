#!/usr/bin/env python3
"""bite.py N : the next N unanswered suites of GT6's core half go on 23883a83, named in the gate's RES file"""
import json,sys,subprocess,glob,re,os
P='/home/user/gt6/';R='1225_182733_z-b10-gate_gt6';N='23883a83436d4a41ab923700b946c5e0e55679a9'
want='test_region_defeat_wake test_fix_defeat test_siege_near test_war_brought test_life_births_deaths test_envoys test_toll_takers_strike test_small_crown test_siege_town test_siege_host test_country_war test_war_march test_enlist_field test_defeat_frame test_war_stay test_war_lose test_war_recall test_three_crowns test_enlist_frontier test_enlist_walk test_war_preset_old test_war_preset_dark test_war_preset_wide test_war_preset_bound test_war_preset_frontier test_town_home_journey test_town_council_hall test_town_trade_rooms test_road_life_journey test_wild_encounters_journey'.split()
L=[json.loads(l) for l in open(P+'jobs.jsonl')]; mine={j['suite'] for j in L if N[:8] in j['id']}
txt='\n'.join(open(f,errors='replace').read() for f in glob.glob('/home/user/hub/docs/cloud/gate/RES_1225_182733*')+glob.glob('/home/user/hub/docs/cloud/gate/RES_*b10*') if not f.endswith('gate_gt6.md'))
free=[s for s in want if s not in mine and not re.search(s+r'\b',txt)][:int(sys.argv[1])]
t=[j for j in L if j['req']==R and j['suite']=='test_laws_journey'][0]
m=json.load(open(P+'state/mem.json'))
with open(P+'jobs.jsonl','a') as f:
    for i,s in enumerate(free):
        m[s]=max(m.get(s,0),5.0); b=dict(t,suite=s,prio=-10+i/100,env={},tag='',mem=5.0,timeout=2400); b['id']='|'.join([R,N[:8],s,'','']); f.write(json.dumps(b)+'\n')
json.dump(m,open(P+'state/mem.json','w'))
u=subprocess.run(['date','-u','+%H:%M'],capture_output=True,text=True).stdout.strip()
open(P+f'notes/{R}.md','a').write(f'\n**Core list on 23883a83, taken by GT6 {u} UTC:** {", ".join(free)}.\n'); print(free, len([s for s in want if s not in mine and not re.search(s+r"\b",txt)])-len(free),'more')
subprocess.run(['timeout','50','python3',P+'runner.py',R])
