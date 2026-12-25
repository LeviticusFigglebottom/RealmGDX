# Result 1225_190832_perf-bodies_gt9 (complete, by GT9)
- branch: claude/prod-perf-bodies @ 97e3b906; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

**Taken by GT9, 19:15 UTC: test_every_script_loads, test_sellsword_muster_journey, test_service_rules, test_stand_tick.** What is not named here is free.
test_stand_tick with --planted too.

**test_sellsword_muster_journey: the MUSTER rows are the known red** (exit 7 on 9ea60e94 and 3f3eb7d2 without this change: no war comes in that world within 240 days, so no host and no banner). Only a count other than seven would be this branch's; see the table.

test_stand_tick --planted is red in ST2 (twice) and ST3: that is the planted fault being caught, as it should; the plain run is in the table.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 97e3b906 | pass | 116 | 3.1 | 0 |
| test_sellsword_muster_journey | 97e3b906 | **FAIL** rc=7 | 935 | 4.9 | 1 |
| test_service_rules | 97e3b906 | pass | 42 | 3.1 | 0 |
| test_stand_tick | 97e3b906 | pass | 42 | 3.2 | 0 |
| test_stand_tick -- --planted | 97e3b906 | **FAIL** rc=3 | 40 | 3.2 | 0 |

**test_sellsword_muster_journey** @ 97e3b906 (rc=7, 935 s)
```
  [FAIL] MUSTER :: while the realm's host is out a banner stands on the muster field off the town — host {  }, field (51.75483, 1.0, -67.75484)
  [FAIL] MUSTER :: while the realm's host is out a banner stands on the muster field off the town — host {  }, field (51.75483, 1.0, -67.75484)
  [FAIL] MUSTER :: the interact key at the banner opens the muster field's card — prompt ''
  [FAIL] MUSTER :: the interact key at the banner opens the muster field's card — prompt ''
  [FAIL] MUSTER :: the card offers to march with the levy — {  }
  [FAIL] MUSTER :: the card offers to march with the levy — {  }
  [FAIL] MUSTER :: marching: the slot marches with the host and 4 levy stand dressed in a line behind the banner — line 0, marching {  }
  [FAIL] MUSTER :: marching: the slot marches with the host and 4 levy stand dressed in a line behind the banner — line 0, marching {  }
  [FAIL] MUSTER :: the caption strip says the levy gathers
  [FAIL] MUSTER :: the caption strip says the levy gathers
SCRIPT ERROR: Invalid access to property or key 'choice_selected' on a base object of type 'Nil'.
  [FAIL] MUSTER :: a quick save and load keep the march (saved with the band) and the levy's line — saved 0, marching {  }
  [FAIL] MUSTER :: a quick save and load keep the march (saved with the band) and the levy's line — saved 0, marching {  }
  [FAIL] MUSTER :: when the host meets the enemy the battle opens (dev entry, 720 hours) and the levy's line is taken down
  [FAIL] MUSTER :: when the host meets the enemy the battle opens (dev entry, 720 hours) and the levy's line is taken down
SUMMARY 29/36
```

**test_stand_tick -- --planted** @ 97e3b906 (rc=3, 40 s)
```
FAIL ST2 behind his back at 30 m: posed 0 times in ten seconds, 10.0000 s of his time lost
FAIL ST2 a mile off: posed 0 times in ten seconds, 10.0000 s of his time lost
FAIL ST3 turned to: posed in that frame, 0.0691 rad from the one posed all along
STAND TICK: FAIL (3)
```
