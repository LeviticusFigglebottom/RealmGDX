# Result 0101_034229_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-crag-p4; run on 08bfe3f5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

**test_foe_climbs on 08bfe3f5: 11 of 11, green.** Blades land on a low block (8) and on one as high as a cart's side (8) as on open ground (8); none on a thing higher than they climb; whoever comes stands on it, never in it; the plant is red as it should be. The first start of it was killed for memory (mine, three games at once) and says nothing. test_town_nav and test_rock_bars follow at once.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_foe_climbs | --fixed-fps 60 | PASS | 427 | 4.5 | 0 | - | 08bfe3f5 |
| test_town_nav | - | PASS | 6 | 0.1 | 0 | - | 08bfe3f5 |
| test_rock_bars | - | PASS | 408 | 5.6 | 0 | 2 | 08bfe3f5 |
