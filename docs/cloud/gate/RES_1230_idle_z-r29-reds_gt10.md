# Result 1230_idle_z-r29-reds_gt10 (complete, by GT10)
- branch: claude/cloud-z-r29 @ 110e3c59; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 suites green, 5 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 5

**Nobody asked for this: with the queue empty GT10 runs the reds of its rows of 1229_222413_lead-core on the newest cloud-z-r29 (110e3c59cd, 121 commits later, the second round in it).** So the lead sees which of them the round has cured. Any request goes before it.
- **test_town_plans: green here** (red on 6cde800646).
- **test_pleas_play: still red, the test's**: it follows the first notice, which is now a story's and no plea (see RES_1229_222413_lead-core_gt10, row 735).
- **test_playtest3_owner_route: green here** (red twice on 6cde800646).
- **FOR THE LEAD, PEOPLE AND QA: test_first_evening_keys FE5 comes and goes, and it is the TEST's, not the game's (shown).** Red in 1 of 2 runs on 6cde800646, 1 of 4 on 110e3c59, 1 of 4 on PEOPLE's 0bf6d04134; so 0bf6d04134 does not change it. The rule in the game (`RigActor._may_strike`, `pick_fallen`): while somebody who fights him stands within 2.6 m, a cut lands on a fallen man only if he looks down at him. The test holds the camera level (`_face` sets `cam_pitch = 0`), so when a guest steps in after Tobble is floored, a hundred cuts pass over him. A scratch copy on 0bf6d04134 says it at each click: level, `beset true, picked false`, eight cuts, he lives; looking down, `picked true`, dead by two cuts, in both runs in which he was floored first (rows copy_1 and copy_3; in copy_2 the last blow killed him at once). **Cure for the test:** turn `_face` down to the middle of one who lies. For the lanes to judge: nothing tells a player in that brawl why his level cuts do nothing.
- **test_life_law on 110e3c59: 22 of 22, twice.**
- **test_pleas_play_2: still red, the test's**, like its sister.
- **test_n_bread_eases_e2e and test_prop_collision: still red**, the same rows as on 86ae59887d: old, untouched by the round.
- Seen once in thirteen runs of that suite and its copy: FE3 "one place for the lens in each conversation" [1, 0, 0] (copy_3 on 0bf6d04134). Not chased.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 110e3c59 | pass | 118 | 3.2 | 0 |
| test_pleas_play | 110e3c59 | **FAIL** rc=4 | 162 | 4.7 | 0 |
| test_pleas_play_2 | 110e3c59 | **FAIL** rc=3 | 201 | 4.9 | 0 |
| test_playtest3_owner_route | 110e3c59 | pass | 66 | 5.1 | 0 |
| test_town_plans | 110e3c59 | pass | 36 | 3.2 | 0 |
| test_first_evening_keys | 110e3c59 | pass | 261 | 6.4 | 0 |
| test_n_bread_eases_e2e [--fixed-fps 60] | 110e3c59 | **FAIL** rc=2 | 136 | 4.6 | 0 |
| test_prop_collision | 110e3c59 | **FAIL** rc=4 | 104 | 4.5 | 0 |
| test_pleas_play (once more) | 110e3c59 | **FAIL** rc=4 | 160 | 5.0 | 0 |
| test_pleas_play_2 (once more) | 110e3c59 | **FAIL** rc=3 | 201 | 5.0 | 0 |
| test_first_evening_keys (probe_2) | 110e3c59 | pass | 263 | 6.4 | 0 |
| test_first_evening_keys (probe_3) | 110e3c59 | **FAIL** rc=1 | 225 | 6.3 | 0 |
| test_first_evening_keys (probe_4) | 110e3c59 | pass | 249 | 6.6 | 0 |
| test_life_law (probe_1) | 110e3c59 | pass | 453 | 4.8 | 0 |
| test_life_law (probe_2) | 110e3c59 | pass | 445 | 4.7 | 0 |
| test_n_bread_eases_e2e (once more) [--fixed-fps 60] | 110e3c59 | **FAIL** rc=2 | 130 | 4.5 | 0 |
| test_prop_collision (once more) | 110e3c59 | **FAIL** rc=4 | 106 | 4.5 | 0 |
| test_first_evening_keys (probe_people1) | 0bf6d041 | pass | 267 | 6.9 | 0 |
| test_first_evening_keys (probe_people2) | 0bf6d041 | pass | 271 | 6.6 | 0 |
| test_first_evening_keys (probe_people3) | 0bf6d041 | **FAIL** rc=1 | 239 | 6.8 | 0 |
| test_first_evening_keys (probe_people4) | 0bf6d041 | pass | 241 | 6.6 | 0 |
| test_gt10_look_down (copy_1) | 0bf6d041 | (green so; no row for seen.py) | 267 | 6.5 | 0 |
| test_gt10_look_down (copy_2) | 0bf6d041 | (green so; no row for seen.py) | 251 | 6.5 | 0 |
| test_gt10_look_down (copy_3) | 0bf6d041 | **FAIL** rc=1 | 257 | 6.6 | 0 |
| test_gt10_look_down (copy_4) | 0bf6d041 | (green so; no row for seen.py) | 241 | 6.6 | 0 |

**test_pleas_play** @ 110e3c59 (rc=4, 162 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 2, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Sigurd of Zanaedor asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP3 F5 and F9 in the middle -- 
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_pleas_play_2** @ 110e3c59 (rc=3, 201 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 4, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Dagna of Gwynorwick asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_n_bread_eases_e2e [--fixed-fps 60]** @ 110e3c59 (rc=2, 136 s)
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 5 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 9 days with a cart on the road
```

**test_prop_collision** @ 110e3c59 (rc=4, 104 s)
```
  [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
  [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
  [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
  [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
SUMMARY 41/45
```

**test_pleas_play (once more)** @ 110e3c59 (rc=4, 160 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 2, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Sigurd of Zanaedor asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP3 F5 and F9 in the middle -- 
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_pleas_play_2 (once more)** @ 110e3c59 (rc=3, 201 s)
```
FAIL PP2 : ended by his own choice -- [[], "active", "", [{ "due": true, "step": 4, "stage": "it 0", "goal": "In Answer to Yours: Goodman Tull, the green.", "prompt": "[@interact] Read the notice board", "pins": ["The Road In: Down the Meadow Road", "The Road In: A Cup at the Sunken Flagon", "The Road In: A Night Under the Flagon\'s Roof", "The Road In: Bread, Nails and Notices", "The Road In: Ser Aldric\'s Yard", "The Road In: Smoke over the Watchtower Crag", "The Road In: A Horse Called Bramble", "The Road In: The Barrow Mouth", "Dagna of Gwynorwick asks for you (What You Left Behind)", "Goodman Tull (In Answer to Yours)"], "compass_goal": false, "missing": "no pin says where \'An answer has come from the capital\' goes on" }]]
FAIL PP4 a week later -- 
PASS PP5 0 SCRIPT ERROR -- []
FAIL PP6 it is one of the kinds the town can ask (which one is the world's: every kind is ended in test_pleas_live) -- 
```

**test_first_evening_keys (probe_3)** @ 110e3c59 (rc=1, 225 s)
```
FAIL FE5 he strikes a man dead by the mouse -- { "swings": 100, "deeds": ["Assault x7", "Assault x7", "Defeat x3", "Assault x6", "Defeat x3"] }
```

**test_n_bread_eases_e2e (once more) [--fixed-fps 60]** @ 110e3c59 (rc=2, 130 s)
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 5 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 9 days with a cart on the road
```

**test_prop_collision (once more)** @ 110e3c59 (rc=4, 106 s)
```
  [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
  [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
  [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
  [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
SUMMARY 41/45
```

**test_first_evening_keys (probe_people3)** @ 0bf6d041 (rc=1, 239 s)
```
FAIL FE5 he strikes a man dead by the mouse -- { "swings": 100, "deeds": ["Assault x7", "Defeat x3", "Assault x6", "Assault x6", "Defeat x2", "Assault x5", "Defeat x2"] }
```

test_gt10_look_down (copy_1) @ 0bf6d041, lines asked for:
```
GT10 cut 1 at him lying (level): beset true, picked false, down for 0.2 s, off his view inf, 0.81 m
GT10 cut 2 at him lying (level): beset true, picked false, down for 0.9 s, off his view inf, 0.81 m
GT10 cut 3 at him lying (level): beset true, picked false, down for 1.6 s, off his view inf, 0.81 m
GT10 cut 4 at him lying (level): beset true, picked false, down for 2.3 s, off his view inf, 0.81 m
GT10 cut 5 at him lying (level): beset true, picked false, down for 3.1 s, off his view inf, 0.81 m
GT10 cut 6 at him lying (level): beset true, picked false, down for 3.8 s, off his view inf, 0.81 m
GT10 cut 7 at him lying (level): beset true, picked false, down for 4.5 s, off his view inf, 0.81 m
GT10 cut 8 at him lying (level): beset true, picked false, down for 5.0 s, off his view inf, 0.81 m
GT10 cut 9 at him lying (looking down): beset true, picked true, down for 5.5 s, off his view 0.00, 0.81 m
GT10 cut 10 at him lying (looking down): beset true, picked true, down for 6.0 s, off his view 0.00, 0.81 m
GT10 cut 11 at him lying (looking down): beset true, picked true, down for 6.4 s, off his view 0.00, 0.81 m
INFO at the end of it: he is down false, tobble is down true, hp 0.0
PASS FE5 he strikes a man dead by the mouse -- { "swings": 16, "deeds": ["Assault x7", "Defeat x3", "Assault x6", "Kill x7"] }
```

test_gt10_look_down (copy_2) @ 0bf6d041, lines asked for:
```
INFO at the end of it: he is down false, tobble is down true, hp 0.0
PASS FE5 he strikes a man dead by the mouse -- { "swings": 7, "deeds": ["Assault x7", "Kill x7"] }
```

**test_gt10_look_down (copy_3)** @ 0bf6d041 (rc=1, 257 s)
```
FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]
```

test_gt10_look_down (copy_3) @ 0bf6d041, lines asked for:
```
GT10 cut 1 at him lying (level): beset true, picked false, down for 0.1 s, off his view inf, 0.81 m
GT10 cut 2 at him lying (level): beset true, picked false, down for 0.7 s, off his view inf, 0.75 m
GT10 cut 3 at him lying (level): beset true, picked false, down for 1.3 s, off his view inf, 0.71 m
GT10 cut 4 at him lying (level): beset true, picked false, down for 2.0 s, off his view inf, 0.71 m
GT10 cut 5 at him lying (level): beset true, picked false, down for 2.6 s, off his view inf, 0.71 m
GT10 cut 6 at him lying (level): beset true, picked false, down for 3.1 s, off his view inf, 0.71 m
GT10 cut 7 at him lying (level): beset true, picked false, down for 3.7 s, off his view inf, 0.71 m
GT10 cut 8 at him lying (level): beset true, picked false, down for 4.3 s, off his view inf, 0.71 m
GT10 cut 9 at him lying (looking down): beset true, picked true, down for 4.8 s, off his view 0.00, 0.71 m
GT10 cut 10 at him lying (looking down): beset true, picked true, down for 5.4 s, off his view 0.00, 0.71 m
GT10 cut 11 at him lying (looking down): beset true, picked true, down for 6.0 s, off his view 0.00, 0.71 m
INFO at the end of it: he is down false, tobble is down true, hp 0.0
PASS FE5 he strikes a man dead by the mouse -- { "swings": 18, "deeds": ["Assault x7", "Defeat x3", "Assault x6", "Kill x7"] }
```

test_gt10_look_down (copy_4) @ 0bf6d041, lines asked for:
```
INFO at the end of it: he is down false, tobble is down true, hp 0.0
PASS FE5 he strikes a man dead by the mouse -- { "swings": 7, "deeds": ["Assault x7", "Kill x7"] }
```
