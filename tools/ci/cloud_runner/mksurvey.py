import json
d=json.load(open('desc.json'));q='0101_111221_interface-survey-p4_gt7'
d[q]={"what":"claude/prod-interface-p4 a00c5f874. **Taken by GT7, 11:20 UTC: all six worlds.** I may write only RES pages and my STATUS on the hub, so the six survey_W.json will lie on the branch claude/cloud-gt7-survey, in docs/cloud/gate/.","base":""}
json.dump(d,open('desc.json','w'),indent=1)
for i,w in enumerate("old_empire shattered_provinces free_cities frontier_colonies daggerfall_classic dark_age".split()):
    o='/home/user/gt7/survey/'+w
    j=dict(req=q,tree='svy',suite='menu_pictures:survey '+w,prio='000',base=None,guard=600,args=[],kind='sh',id=f'0101_111221_survey_{w}',
     script=f'mkdir -p {o}; REALM_REGION=1 $GODOT --headless --path game --script res://scenes/menu/tools/menu_pictures.gd -- world={w} survey=1 out={o} --saves-root={o}/sv_{w} --prefs-dir={o}/pf_{w}; test -s {o}/survey_{w}.json')
    json.dump(j,open(f'jobs/000_{i:03d}_{j["id"]}.json','w'))
