# Result 0101_013204_t-player-nights-p4_gt6 (part, 2 to come, by GT6)
- branch: claude/cloud-t-as-player-p4 @ eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_n_evening_e2e, test_sit_in_inns, test_n_tavern_e2e, test_n_family_e2e, 02:05 UTC. **What is not named here is free.**

test_n_evening_e2e, test_n_family_e2e: superseded by 0101_022200_t-player2-nights-p4, where GT6 has them.

test_sit_in_inns, test_n_tavern_e2e: on T's newer eb1142ca.

test_sit_in_inns: green on eb1142ca.

**test_n_tavern_e2e: 9 of 13 on eb1142ca, the same four red with REALM_TEST_AS_BEFORE=1: not the hall.** The second evening's song ("mock") is not sung, so the crowd, the guard and the remembered songs are red with it; the table is also still shut five nights later. A copy that prints why, and the suite on fab4e31a (base), run now.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sit_in_inns | eb1142ca | pass | 325 | 5.5 | 0 |
| test_n_tavern_e2e [--fixed-fps 60] | eb1142ca | **FAIL** rc=4 | 157 | 5.1 | 0 |
| test_n_tavern_e2e (as_before) [--fixed-fps 60] | eb1142ca | **FAIL** rc=4 | 161 | 4.9 | 0 |

**test_n_tavern_e2e [--fixed-fps 60]** @ eb1142ca (rc=4, 157 s)
```
  [FAIL] TV05 :: the crowd hears which it is -- ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."]
  [FAIL] TV05 :: the guard minds the mockery and likes the praise; the folk laugh -- { "praise": { "sung": true, "guard": 30, "folk": 20, "ng": 1, "nf": 4, "heard": true }, "mock": { "sung": false, "guard": 0, "folk": 0, "ng": 1, "nf": 7, "heard": true } }
  [FAIL] TV04 :: F5 and F9: the shut table and the songs are remembered -- 36200 ["praise"]
  [FAIL] TV04 :: some days later the table is open to him again
```

**test_n_tavern_e2e (as_before) [--fixed-fps 60]** @ eb1142ca (rc=4, 161 s)
```
  [FAIL] TV05 :: the crowd hears which it is -- ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."]
  [FAIL] TV05 :: the guard minds the mockery and likes the praise; the folk laugh -- { "praise": { "sung": true, "guard": 30, "folk": 20, "ng": 1, "nf": 4, "heard": true }, "mock": { "sung": false, "guard": 0, "folk": 0, "ng": 1, "nf": 7, "heard": true } }
  [FAIL] TV04 :: F5 and F9: the shut table and the songs are remembered -- 36200 ["praise"]
  [FAIL] TV04 :: some days later the table is open to him again
```
