# Result 0101_085753_creatures-p4_gt5 (partial, 09:23 UTC, by GT5; 4 of 5)
- taken by GT5, 2027-01-01 09:03 UTC
- branch: claude/prod-creatures-crag-p4 @ c852483c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_foe_hurts | PASS | 259 | 4.6 | 0 | 0 |
| test_every_script_loads | PASS | 214 | 3.5 | 0 | 0 |
| test_actor_fade_and_stick | PASS | 59 | 3.5 | 0 | 0 |
| test_foe_climbs | **red** (exit 1) | 384 | 4.6 | 0 | 0 |

Still to come: test_foe_climbs_camp

### test_foe_climbs: failing lines
```
  [FAIL] FU4 the wolves bite on open ground (11) and up on the block (0)
SUMMARY: 10/11 PASS, 1 FAIL
```

## Notes
- red the same on two other runners
