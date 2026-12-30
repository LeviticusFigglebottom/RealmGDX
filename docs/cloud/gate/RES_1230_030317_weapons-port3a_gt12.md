# Result 1230_030317_weapons-port3a_gt12 (complete, by GT12, 04:48 UTC)
- branch: claude/prod-weapons-port-1229 @ 9bdfbfcab7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **13 pass, 9 not, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 5

**The game compiles again.** test_every_script_loads names one file only, a film tool: `tools/visual_audit/place_film.gd`, whose `_set(foe, me)` has the name of an engine method with another signature. Another name for that function should make the suite green. Not repeated: a parse error does not change by running it again.

**Red twice, the second time alone, with the same numbers:** test_net_flask NF12, test_place_fight PF12 and PF13, test_big_foe_camera BC1 (nine foes; the hidden and outside counts are below), test_combat_brains BRAIN-08 (the skirmisher keeps 2.6 m where 3 to 4 is asked). So these are not load. Only test_combat_brains was there at the branch point with cloud-z-r29 (4ea5a3793e) and runs on it (row .on_base_4ea5a379); test_net_flask, test_place_fight and test_big_foe_camera came with the port and have no base.

test_combat_brains is **green on the branch point 4ea5a3793e**: BRAIN-08 comes from this branch.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_big_foe_camera.again | 9bdfbfca | **FAIL** rc=53 | 56 | 3.3 | 0 | 0 |
| test_big_foe_camera | 9bdfbfca | **FAIL** rc=53 | 58 | 3.3 | 0 | 2 |
| test_brace | 9bdfbfca | pass | 52 | 3.1 | 0 | 1 |
| test_caption_places | 9bdfbfca | pass | 42 | 3.3 | 0 | 2 |
| test_combat_brains.again | 9bdfbfca | **FAIL** rc=1 | 52 | 3.2 | 0 | 0 |
| test_combat_brains | 9bdfbfca | **FAIL** rc=1 | 54 | 3.2 | 0 | 2 |
| test_combat_brains.on_base_4ea5a379 | 4ea5a379 | pass | 52 | 3.1 | 0 | 0 |
| test_combat_impact_feel | 9bdfbfca | pass | 40 | 3.3 | 0 | 1 |
| test_combat_live_rules | 9bdfbfca | pass | 145 | 4.3 | 0 | 2 |
| test_combat_profiles | 9bdfbfca | pass | 40 | 3.2 | 0 | 1 |
| test_combat_rules | 9bdfbfca | pass | 40 | 3.2 | 0 | 2 |
| test_every_script_loads | 9bdfbfca | **FAIL** rc=1 | 121 | 3.2 | 1 | 0 |
| test_foe_temper | 9bdfbfca | pass | 125 | 3.2 | 0 | 2 |
| test_foe_throws | 9bdfbfca | pass | 157 | 4.4 | 0 | 2 |
| test_net_flask.again | 9bdfbfca | **FAIL** rc=1 | 144 | 4.8 | 0 | 0 |
| test_net_flask | 9bdfbfca | **FAIL** rc=1 | 207 | 4.8 | 0 | 2 |
| test_place_fight.again | 9bdfbfca | **FAIL** rc=1 | 116 | 4.4 | 0 | 0 |
| test_place_fight | 9bdfbfca | **FAIL** rc=1 | 171 | 4.5 | 0 | 2 |
| test_quarter | 9bdfbfca | pass | 42 | 3.2 | 0 | 2 |
| test_throwing | 9bdfbfca | pass | 159 | 4.4 | 0 | 2 |
| test_thrown_each | 9bdfbfca | pass | 155 | 4.3 | 0 | 2 |
| test_view_defence | 9bdfbfca | pass | 72 | 3.3 | 0 | 2 |

**test_big_foe_camera.again** @ 9bdfbfca (rc=53, 56 s)
```
  [FAIL] BC1 :: barrow_wight x1.35 (barrow_king), 2.55 m, open: hidden 1 (a moment 2), outside 0 of 216 locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side 1 hidden at 1.7 m; looks up rear2 weapon_l 0.8 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: kurgan_guardian x1.00 (barrow_king), 2.34 m, open: hidden 12 (a moment 17), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; free rear weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: bandit x1.35 (sapper_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: deserters x1.35 (sapper_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: raiders x1.35 (sapper_captain), 2.34 m, open: hidden 4 (a moment 5), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; looks up rear weapon_l 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: grave_robbers x1.35 (bandit_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: revenant_soldier x1.35 (sapper_captain), 2.31 m, open: hidden 3 (a moment 4), outside 0 of 216 locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; locked rear2 weapon_l 0.8 side -1 hidden at 0.8 m; locked rear2 weapon_l 1.0 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: hill_troll x1.35 (pillar_troll), 3.23 m, open: hidden 0 (a moment 0), outside 1 of 216 free rear weapon_r 0.6 side 0 outside at 0.8 m; 
  [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 2 (a moment 6), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: wreckers x1.35 (smuggler_queen), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: pirates x1.35 (smuggler_queen), 2.32 m, open: hidden 4 (a moment 5), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; looks up rear weapon_l 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: cave_troll x1.35 (pillar_troll), 2.58 m, open: hidden 0 (a moment 0), outside 2 of 216 free rear weapon_r 0.6 side 1 outside at 0.8 m; free rear weapon_r 0.8 side 1 outside at 0.8 m; 
  [FAIL] BC1 :: rat_king x1.35 (rat_king), 0.58 m, open: hidden 12 (a moment 12), outside 0 of 108 free rear head 0.6 side -1 hidden at 0.8 m; free rear head 0.8 side -1 hidden at 0.8 m; free rear head 1.0 side -1 hidden at 0.8 m; free rear head 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: dire_boar x1.35 (den_mother), 2.32 m, open: hidden 12 (a moment 12), outside 0 of 108 free rear head 0.6 side 0 hidden at 0.8 m; free rear head 0.8 side 0 hidden at 0.8 m; free rear head 1.0 side 0 hidden at 0.8 m; free rear2 head 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: werewolf x1.00 (den_mother), 2.24 m, open: hidden 10 (a moment 10), outside 0 of 216 free rear2 weapon_r 0.6 side 1 hidden at 0.8 m; free rear2 weapon_r 0.8 side 1 hidden at 0.8 m; free rear2 weapon_r 1.0 side 1 hidden at 0.8 m; looks up rear2 head 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: werewolf x1.35 (den_mother), 3.02 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_r 0.6 side 1 hidden at 0.8 m; looks up rear2 weapon_r 0.6 side 1 hidden at 0.8 m; locked rear2 weapon_r 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: siren x1.35 (naga_oracle), 2.15 m, open: hidden 1 (a moment 1), outside 0 of 108 looks up rear2 head 0.6 side 1 hidden at 1.7 m; looks up rear2 head 0.8 side 1 hidden at 1.7 m; looks up rear2 head 1.0 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: nixie x1.35 (flood_spirit), 2.20 m, open: hidden 1 (a moment 1), outside 0 of 216 looks up rear2 head 0.6 side 1 hidden at 1.7 m; looks up rear2 head 0.8 side 1 hidden at 1.7 m; looks up rear2 head 1.0 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: kelpie x1.35 (flood_spirit), 3.25 m, open: hidden 0 (a moment 0), outside 3 of 108 free rear2 head 0.6 side 0 outside at 0.8 m; free rear2 head 0.8 side 0 outside at 0.8 m; free rear2 head 1.0 side 0 outside at 0.8 m; 
  [FAIL] BC1 :: crystal_golem x1.00 (obsidian_warden), 2.57 m, open: hidden 1 (a moment 3), outside 0 of 216 looks up rear2 weapon_l 0.6 side 1 hidden at 1.7 m; looks up rear2 weapon_l 0.8 side 1 hidden at 1.7 m; looks up rear2 weapon_l 1.0 side 1 hidden at 1.7 m; 
```

**test_big_foe_camera** @ 9bdfbfca (rc=53, 58 s)
```
  [FAIL] BC1 :: barrow_wight x1.35 (barrow_king), 2.55 m, open: hidden 1 (a moment 2), outside 0 of 216 locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side 1 hidden at 1.7 m; looks up rear2 weapon_l 0.8 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: kurgan_guardian x1.00 (barrow_king), 2.34 m, open: hidden 12 (a moment 17), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; free rear weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: bandit x1.35 (sapper_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: deserters x1.35 (sapper_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: raiders x1.35 (sapper_captain), 2.34 m, open: hidden 4 (a moment 5), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; looks up rear weapon_l 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: grave_robbers x1.35 (bandit_captain), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: revenant_soldier x1.35 (sapper_captain), 2.31 m, open: hidden 3 (a moment 4), outside 0 of 216 locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; locked rear2 weapon_l 0.8 side -1 hidden at 0.8 m; locked rear2 weapon_l 1.0 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: hill_troll x1.35 (pillar_troll), 3.23 m, open: hidden 0 (a moment 0), outside 1 of 216 free rear weapon_r 0.6 side 0 outside at 0.8 m; 
  [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 2 (a moment 6), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: wreckers x1.35 (smuggler_queen), 2.32 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_l 1.0 side 1 hidden at 0.8 m; looks up rear2 weapon_l 1.0 side 1 hidden at 0.8 m; locked rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: pirates x1.35 (smuggler_queen), 2.32 m, open: hidden 4 (a moment 5), outside 0 of 216 free rear weapon_l 0.6 side 1 hidden at 0.8 m; free rear weapon_l 0.8 side 1 hidden at 0.8 m; looks up rear weapon_l 0.6 side 1 hidden at 0.8 m; looks up rear weapon_l 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: cave_troll x1.35 (pillar_troll), 2.58 m, open: hidden 0 (a moment 0), outside 2 of 216 free rear weapon_r 0.6 side 1 outside at 0.8 m; free rear weapon_r 0.8 side 1 outside at 0.8 m; 
  [FAIL] BC1 :: rat_king x1.35 (rat_king), 0.58 m, open: hidden 12 (a moment 12), outside 0 of 108 free rear head 0.6 side -1 hidden at 0.8 m; free rear head 0.8 side -1 hidden at 0.8 m; free rear head 1.0 side -1 hidden at 0.8 m; free rear head 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: dire_boar x1.35 (den_mother), 2.32 m, open: hidden 12 (a moment 12), outside 0 of 108 free rear head 0.6 side 0 hidden at 0.8 m; free rear head 0.8 side 0 hidden at 0.8 m; free rear head 1.0 side 0 hidden at 0.8 m; free rear2 head 0.6 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: werewolf x1.00 (den_mother), 2.24 m, open: hidden 10 (a moment 10), outside 0 of 216 free rear2 weapon_r 0.6 side 1 hidden at 0.8 m; free rear2 weapon_r 0.8 side 1 hidden at 0.8 m; free rear2 weapon_r 1.0 side 1 hidden at 0.8 m; looks up rear2 head 0.8 side 1 hidden at 0.8 m; 
  [FAIL] BC1 :: werewolf x1.35 (den_mother), 3.02 m, open: hidden 2 (a moment 5), outside 0 of 216 free rear2 weapon_r 0.6 side 1 hidden at 0.8 m; looks up rear2 weapon_r 0.6 side 1 hidden at 0.8 m; locked rear2 weapon_r 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: siren x1.35 (naga_oracle), 2.15 m, open: hidden 1 (a moment 1), outside 0 of 108 looks up rear2 head 0.6 side 1 hidden at 1.7 m; looks up rear2 head 0.8 side 1 hidden at 1.7 m; looks up rear2 head 1.0 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: nixie x1.35 (flood_spirit), 2.20 m, open: hidden 1 (a moment 1), outside 0 of 216 looks up rear2 head 0.6 side 1 hidden at 1.7 m; looks up rear2 head 0.8 side 1 hidden at 1.7 m; looks up rear2 head 1.0 side 1 hidden at 1.7 m; 
  [FAIL] BC1 :: kelpie x1.35 (flood_spirit), 3.25 m, open: hidden 0 (a moment 0), outside 3 of 108 free rear2 head 0.6 side 0 outside at 0.8 m; free rear2 head 0.8 side 0 outside at 0.8 m; free rear2 head 1.0 side 0 outside at 0.8 m; 
  [FAIL] BC1 :: crystal_golem x1.00 (obsidian_warden), 2.57 m, open: hidden 1 (a moment 3), outside 0 of 216 looks up rear2 weapon_l 0.6 side 1 hidden at 1.7 m; looks up rear2 weapon_l 0.8 side 1 hidden at 1.7 m; looks up rear2 weapon_l 1.0 side 1 hidden at 1.7 m; 
```

**test_combat_brains.again** @ 9bdfbfca (rc=1, 52 s)
```
  [FAIL] [BRAIN-08] The three bandits fight differently: the skirmisher strafes at 3 to 4 m between pairs, the cleaver stays in the player's face, the marksman keeps his distance -- skirmisher_mean=2.6 m strafed=24 m cleaver_mean=2.2 m marksman_at=19.0 m
```

**test_combat_brains** @ 9bdfbfca (rc=1, 54 s)
```
  [FAIL] [BRAIN-08] The three bandits fight differently: the skirmisher strafes at 3 to 4 m between pairs, the cleaver stays in the player's face, the marksman keeps his distance -- skirmisher_mean=2.6 m strafed=24 m cleaver_mean=2.2 m marksman_at=19.0 m
```

**test_every_script_loads** @ 9bdfbfca (rc=1, 121 s)
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool".
FAIL ES0 3685 scripts load  [res://tools/visual_audit/place_film.gd]
```

**test_net_flask.again** @ 9bdfbfca (rc=1, 144 s)
```
CHECK FAIL NF12 and it is hot there 0
TEST net_flask FAIL (71 checks, 1 failed)
```

**test_net_flask** @ 9bdfbfca (rc=1, 207 s)
```
CHECK FAIL NF12 and it is hot there 0
TEST net_flask FAIL (71 checks, 1 failed)
```

**test_place_fight.again** @ 9bdfbfca (rc=1, 116 s)
```
CHECK FAIL PF12 he does not walk off it [(-47.23384, 11.25, 135.2521), (-51.05878, 5.737162, 133.4563)]
CHECK FAIL PF12 he sees the hero before the drop, and that is told 
CHECK FAIL PF12 his boot is meant to put him over 
CHECK FAIL PF13 driven over, he is hurt by the height [5.50359487533569, 0.0, {  }]
TEST place_fight FAIL (63 checks, 4 failed)
```

**test_place_fight** @ 9bdfbfca (rc=1, 171 s)
```
CHECK FAIL PF12 he does not walk off it [(-47.23384, 11.25, 135.2521), (-51.05878, 5.737162, 133.4563)]
CHECK FAIL PF12 he sees the hero before the drop, and that is told 
CHECK FAIL PF12 his boot is meant to put him over 
CHECK FAIL PF13 driven over, he is hurt by the height [5.50359487533569, 0.0, {  }]
TEST place_fight FAIL (63 checks, 4 failed)
```
