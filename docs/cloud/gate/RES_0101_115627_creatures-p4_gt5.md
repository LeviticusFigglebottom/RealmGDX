# Result 0101_115627_creatures-p4_gt5 (FINAL, 12:54 UTC, by GT5; 3 of 3)
- taken by GT5, 2027-01-01 12:38 UTC
- branch: claude/prod-creatures-doors-p4 @ d15eea2f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 202 | 3.5 | 0 | 0 |
| test_foe_doors | PASS | 404 | 4.7 | 0 | 0 |
| test_foe_climbs_camp | **red** (exit 1) | 631 | 4.7 | 0 | 1 |

### test_foe_climbs_camp: failing lines
```
  [FAIL] FC9 the pack inside: 9 bites, 474 steps with a hind end in the wall, 0 through one
  [FAIL] FC12 shot at from inside (2): 8 steps in his sight after two seconds; planted (2): 311
SUMMARY: 11/13 PASS, 2 FAIL
```
