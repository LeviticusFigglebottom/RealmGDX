# Result 0101_092025_creatures-p4_gt5 (FINAL, 09:45 UTC, by GT5; 3 of 3)
- taken by GT5, 2027-01-01 09:26 UTC
- branch: claude/prod-creatures-crag-p4 @ f19b3166; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_actor_fade_and_stick | PASS | 65 | 3.5 | 0 | 0 |
| test_every_script_loads | PASS | 193 | 3.5 | 0 | 0 |
| test_foe_climbs_camp | **red** (exit 1) | 427 | 4.9 | 0 | 1 |

### test_foe_climbs_camp: failing lines
```
  [FAIL] FC9 the pack inside: 17 bites, 522 steps with a hind end in the wall, 0 through one
  [FAIL] FC10 two in one another: 30 steps
SUMMARY: 9/11 PASS, 2 FAIL
```

## Notes
- test_foe_climbs_camp, 9 of 11, **the same numbers as GT7's run, so no chance:** FC9 522 steps with a hind end in the wall (60 allowed; 1645 on 66e29581, GT10; 17 bites, none through a wall), FC10 two in one another for 30 steps (must be under 30, so red by one step). The suite was green on c9caa755 (GT7). test_actor_fade_and_stick and test_every_script_loads are green.
