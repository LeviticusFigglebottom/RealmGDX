# Result 1225_112000_n-evening_gt9 (complete, by GT9)
- branch: claude/cloud-n-evening @ ccb466f1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

**Taken by GT9, 11:24 UTC: test_n_evening_e2e, test_n_villages_e2e, test_n_horse_market_e2e, test_n_stalls, test_n_tavern_e2e, test_n_roles_e2e.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_evening_e2e | ccb466f1 | **FAIL** rc=1 | 369 | 5.2 | 0 |
| test_n_villages_e2e | ccb466f1 | pass | 384 | 4.8 | 0 |
| test_n_horse_market_e2e | ccb466f1 | pass | 367 | 4.6 | 0 |
| test_n_stalls | ccb466f1 | pass | 364 | 3.3 | 0 |
| test_n_tavern_e2e [--fixed-fps 60] | ccb466f1 | pass | 378 | 4.9 | 0 |
| test_n_roles_e2e [--fixed-fps 60] | ccb466f1 | pass | 510 | 5.0 | 0 |

**test_n_evening_e2e** @ ccb466f1 (rc=1, 369 s)
```
  [FAIL] EV7 :: saved and loaded, it is the same night, and the word given stands -- ["feast", "field_autumn", "price"], ["here:hamlet_1", "market:s216172782113783841:2000", "place"]
  [FAIL] EV6 :: a song, a drink for all (4) and the old story, each once --  / Wenna Hedgeside nods toward the door, and the road behind it. "Beloias. 2 years ago. Beasts out of the wild fall on Beloias. My people came from there. You can see why they came."
  [FAIL] EV8 :: he slept, Wenna Hedgeside stood by the door in the morning and showed him the way to the bats' sinkhole -- ""I'm up at first light anyway." Wenna Hedgeside spits in one hand and holds it out. "By this door, from 06:00 to 09:00. After that I've work to do.""; woke 7.0, prompt "", "Wenna Hedgeside nods toward the door, and the road behind it. "Beloias. 2 years ago. Beasts out of the wild fall on Beloias. My people came from there. You can see why they came.""
```
