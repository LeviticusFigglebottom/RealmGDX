# Result 0101_085753_creatures-p4_gt5 (FINAL, 09:25 UTC, by GT5; 4 of 4)
- taken by GT5, 2027-01-01 09:03 UTC
- branch: claude/prod-creatures-crag-p4 @ c852483c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_foe_hurts | PASS | 259 | 4.6 | 0 | 0 |
| test_every_script_loads | PASS | 214 | 3.5 | 0 | 0 |
| test_actor_fade_and_stick | PASS | 59 | 3.5 | 0 | 0 |
| test_foe_climbs | **red** (exit 1) | 384 | 4.6 | 0 | 0 |

Nothing to come here.

### test_foe_climbs: failing lines
```
  [FAIL] FU4 the wolves bite on open ground (11) and up on the block (0)
SUMMARY: 10/11 PASS, 1 FAIL
```

## Notes
- red the same on two other runners
- test_foe_climbs, 10 of 11: **FU4, the wolves do not bite him up on the block (0; on open ground 11). It came with c9caa755** ("who hunts a man that moves no longer walks at the place he stood a moment ago"): green on 08bfe3f5 (11 and 4 bites) and on its parent 288eb6aa (GT6), red with the same numbers on c9caa755 (GT7), 66e29581 (GT10) and here. So no chance. All rows of the men (FU1 to FU3, FU5 to FU9) are green; only the pack does not get up. test_every_foe_hurts, test_every_script_loads and test_actor_fade_and_stick are green; test_foe_climbs_camp was stopped once for memory and runs again.
- superseded by f19b3166 (0101_092025)
