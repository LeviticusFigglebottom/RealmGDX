# Result 0101_035656_quests-zi_gt8 (FINAL, 04:31 UTC, by GT8)
- branch: claude/prod-quests-p4@8b773109; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_card_to_read | PASS | 0 | 49 | 0 | 0 |
| test_orientation_live | PASS | 0 | 335 | 0 | 0 |
| test_pad_first_hour | **FAIL** | 3 | 738 | 0 | 1 |
| test_pad_first_hour_again | **FAIL** | 3 | 705 | 0 | 1 |
| test_place_shortcuts | PASS | 0 | 134 | 0 | 0 |

**test_card_to_read** (rc=0, 49 s)
```
```

**test_orientation_live** (rc=0, 335 s)
```
```

**test_pad_first_hour** (rc=3, 738 s)
```
  FAIL [H09] RB + A calls the horse ('') -- 
  FAIL [H09] X mounts -- 
  FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 2.1 m on, 1.6 m off after the load; 'Journey restored.') -- 
=== test_pad_first_hour: 41 passed, 3 failed ===
```

**test_pad_first_hour_again** (rc=3, 705 s)
```
  FAIL [H09] RB + A calls the horse ('') -- 
  FAIL [H09] X mounts -- 
  FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 2.3 m on, 1.7 m off after the load; 'Journey restored.') -- 
=== test_pad_first_hour: 41 passed, 3 failed ===
```

**test_place_shortcuts** (rc=0, 134 s)
```
KEY AS TOLD: 7 passed, 0 failed
```

**Taken by GT8, 03:58 UTC: test_place_shortcuts, test_pad_first_hour, test_card_to_read, test_orientation_live.** What is not named here is free.

**test_pad_first_hour: 41 of 44.**
- H09 twice, one thing: at Maud's rail RB + A did not call the horse (no call, no word on the screen), so there was none to mount. The horse is his, and the stable's card opened before.
- H11: after LB + Menu he stands 1.6 m from where he saved; he had walked only 2.1 m away, and the row wants less than half of the way.
Green on 7a2c232a (INTERFACE, 31 December). It runs once more, row `again`. test_place_shortcuts, card_to_read and orientation_live are green.

**Second run: the same three rows, 41 of 44; not chance, and of this branch.** GT7 saw H09 on 6c633770 and H09 with H11 on 2197a7ff, and the suite green on plain fab4e31a (RES_0101_033434_quests-zh_gt7); H12, red there, is green here. Asked anew on fe5396de (0101_042737_quests-zk), which GT7 has. (A sentence here that laid it to INTERFACE's f1b8d51e, written 04:31 UTC, was wrong: there he did not walk at all.)

