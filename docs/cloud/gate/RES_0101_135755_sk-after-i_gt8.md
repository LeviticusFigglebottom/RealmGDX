# Result 0101_135755_sk-after-i_gt8 (FINAL, 15:51 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_at_ease | **FAIL** | 1 | 227 | 0 | 0 |
| test_falls_footing | PASS | 0 | 869 | 0 | 1 |
| test_falls_rim | PASS | 0 | 198 | 0 | 0 |
| test_guild_stall_live | PASS | 0 | 213 | 0 | 0 |
| test_law_tasks | PASS | 0 | 133 | 0 | 0 |
| test_n_own_tasks | PASS | 0 | 122 | 0 | 0 |
| test_siege_asked_live | **FAIL** | 1 | 346 | 0 | 1 |
| test_siege_asked_live_probe | **FAIL** | 1 | 333 | 0 | 1 |
| test_w_stall_day_live | PASS | 0 | 263 | 0 | 1 |

**test_at_ease** (rc=1, 227 s)
```
  [FAIL] small: sit stow_hip is off the ground -- -2.1 cm
  [FAIL] tall: ride arms_hip touches him -- off him 5.8 cm (arming_sword heater_shield), into him 0.0 cm (war_hammer ; torso, -25 cm under the seat's middle)
  [FAIL] robe: run stow_hip touches him -- off him 3.2 cm (war_hammer ), into him 6.0 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sprint stow_hip touches him -- off him 3.2 cm (war_hammer ), into him 5.9 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sit stow_hip is off the ground -- -2.1 cm
```

**test_falls_footing** (rc=0, 869 s)
```
```

**test_falls_rim** (rc=0, 198 s)
```
```

**test_guild_stall_live** (rc=0, 213 s)
```
SUMMARY 9/9
```

**test_law_tasks** (rc=0, 133 s)
```
LAW_TASKS_SUMMARY: passed=10 failed=0
```

**test_n_own_tasks** (rc=0, 122 s)
```
  [PASS] OT5 :: the share of whoever was passed over -- [{ "aim": "Pay Wren 30 coppers, or leave it unpaid.", "who": "Wren", "why": "Wren had the first claim to the road you took up.", "scale": 0, "due": -1, "due_hour": -1, "due_what": "", "if_late": "", "gain": "", "loss": "While it is unpaid Wren stays cold to you.", "fresh": false, "quest_id": "own:share:heir_1_1@721", "title": "The share of Wren", "quest_kind": "own", "tracked": true }, "Wren has the share, and holds nothing against you."]
N_OWN_TASKS_SUMMARY: passed=9 failed=0
```

**test_siege_asked_live** (rc=1, 346 s)
```
  [FAIL] [LA7] told once, and the serjeant thanks him -- [], 0
  [FAIL] [LA7] and then his work there is done
SIEGE SEEN: 11/13 passed
```

**test_siege_asked_live_probe** (rc=1, 333 s)
```
  [FAIL] [LA7] told once, and the serjeant thanks him -- [], 0
  [FAIL] [LA7] and then his work there is done
SIEGE SEEN: 11/13 passed
```

**test_w_stall_day_live** (rc=0, 263 s)
```
W_STALL_DAY: 15 passed, 0 failed
```

**Taken by GT8, 14:36 UTC: test_guild_stall_live, test_w_stall_day_live, test_siege_asked_live, test_n_own_tasks, test_law_tasks, test_at_ease, test_falls_footing, test_falls_rim.** What is not named here is free.

**test_at_ease on 070e4a28: five rows red, none of them new:** robe run and sprint with the kite on the hip (6.0 and 5.9 cm into the skirt), robe and small sitting (2.1 cm into the ground), tall riding (5.8 cm off him). The same five, number for number, stand on two pages of today for WEAPONS (RES_0101_072044_weapons-scab2-p4_gt10, RES_0101_133838_weapons-round-p4_gt6). They are the gear's, not the join's.

**test_siege_asked_live on 070e4a28: 11 of 13, LA7 red in both its rows, because the siege does not end.** The test cuts every foreign host to 40 men, gives the town's realm hosts of 6000, and waits up to 160 quarter days for it to come and lift the siege of Duniafell. It never does: after 40 days the serjeant still asks for help ("over the works in 166 days"), so there is no end to be told and nobody to be thanked. LA0 to LA6 are green. On W's own 13b7ae7320 the suite was 13 of 13; this tree has W's march and PR's batch 14 in the Chronicle. A probe of where the armies stand in those 40 days follows.

**LA7's cause, by the probe: the town's own realm has no host in the field, so none can come.** In all 40 days of the wait the Chronicle lists six to eight armies, and not one belongs to Duniafell's owner; the test gives 6000 men to hosts of that owner, which is nobody. The besiegers stand at Duniafell the whole time with their 40 men, and the works go on slowly (`done_bp` 1944 to 3622 in 36 days). So the row rests on a world in which the town's ruler has called out a host; with this join's Chronicle seed 3 is not such a world any more. Two cures for the test: look for a seed whose besieged town has its own realm's army in the field, or end the siege by another staged way (peace). Whether a ruler should leave a town to 40 men for 40 days without calling anybody out is a question for W; I have not looked into that rule.

**test_at_ease once more: my "not the join's" was too quick. On the named head 66d7fd8655 the suite is green (267 s).** The five rows came with WEAPONS' gear commits that this join holds: it is green on 73c505dc, 08fcbad2 and 10182a88, and red in these five rows on 277c4c8e ("Beside a tall board the scabbard hangs closer to his leg"). That commit's parent is running here now, to say whether it is that one.

**test_at_ease, proved: its five red rows begin with 277c4c8e24 ("Beside a tall board the scabbard hangs closer to his leg, not through the board's edge").** On the commit before it, dbb3ddb5c9, the suite is green (220 s, GT8, 15:50 UTC); on 277c4c8e it is red twice (GT10, 0101_072044). The rows: a robe running and sprinting with battle axe and kite on the hip (6.0 and 5.9 cm into the skirt), robe and small man sitting (2.1 cm into the ground), a tall man riding with sword and heater (5.8 cm off him). Named head 66d7fd8655: green.

**All eight of GT8's here have run on 070e4a28: six green (guild_stall_live, w_stall_day_live, n_own_tasks, law_tasks, falls_footing, falls_rim), at_ease and siege_asked_live red as told above.**

