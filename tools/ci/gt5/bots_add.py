import sys,json,time,subprocess
P=['barrow,beast_nest,catacomb', 'cave,crypt,cult_shrine', 'delve_hold,dragon_roost,fey_hollow', 'flooded_depth,haunted_manor,ice_cavern', 'insect_hive,lair,lava_depth', 'mine,oubliette,ruin_hideout', 'sewer,siege_tunnel', 'smugglers_cove,spire', 'sunken_temple,vault_library,warren']
req,setting,prio=sys.argv[1:4]; c='49da8971d99158fd026406310993f551ae42e381'
for sk,sz in (('steady','hold,den,delve'),('expert','hold')):
  for i,k in enumerate(P,1):
    json.dump(dict(req=req,branch='claude/prod-bow-probe',commit=c,name=f'{sk}_{i}',post='bots',timeout=6000,mem=4,what=f'{sk} {sz}, seeds 21,22 {k}',
      cmd=f"exec $G --headless --path game --script res://world/dungeons/db/tools/run_db_bots.gd -- --mode=full --kinds={k} --sizes={sz} --skills={sk} --setting={setting} --seeds=21,22"),open(f'/home/user/gt/q/{prio}_{req[5:11]}_{"a" if sk=="steady" else "b"}{i}.json','w'))
f=f'docs/cloud/gate/RES_{req}.md'; t=time.strftime('%H:%M',time.gmtime())
open('/home/user/hub/'+f,'w').write(f"""# Result {req} (part, {t} UTC, by GT5; 0 parts ended)
- taken by GT5, {t} UTC
- branch: claude/prod-bow-probe @ 49da8971; run_db_bots, setting={setting}; Linux headless, no GPU, up to 2 other jobs beside; SCRIPT ERROR 0; BOT_ROW lines 0
- Not a pass or fail run. All BOT_ROW lines stand whole in `RES_{req}_rows.md` (GT5 may write only RES_ files, so not in gate/rows/). A part is cut at 100 minutes. The kinds go in groups of two or three instead of six: a process of six was killed for memory in 1223_051932.

| part | exit | seconds | what |
|---|---|---|---|

```
```
""")
sys.exit(subprocess.call(['/home/user/gt/push.sh','GT5: takes '+req,f]))
