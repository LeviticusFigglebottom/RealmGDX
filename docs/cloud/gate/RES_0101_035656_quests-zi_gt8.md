# Result 0101_035656_quests-zi_gt8 (FINAL, 04:17 UTC, by GT8)
- branch: claude/prod-quests-p4@8b773109; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_card_to_read | PASS | 0 | 49 | 0 | 0 |
| test_orientation_live | PASS | 0 | 335 | 0 | 0 |
| test_pad_first_hour | **FAIL** | 3 | 738 | 0 | 1 |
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

**test_place_shortcuts** (rc=0, 134 s)
```
KEY AS TOLD: 7 passed, 0 failed
```

**Taken by GT8, 03:58 UTC: test_place_shortcuts, test_pad_first_hour, test_card_to_read, test_orientation_live.** What is not named here is free.

