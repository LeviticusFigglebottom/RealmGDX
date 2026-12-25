# Result 1225_104847_creatures-hill_gt3 (final, 11:32 UTC, by GT3)
- branch: claude/prod-creatures-hill @ 5d354ecde; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_place_bodies_stand was not begun here before 947e173b2 came; it runs there (1225_112500_creatures-hill_gt3).** Red: PB13 for lane=cr only (3 of 190 pairs are one plan, most alike 0.90); from=901 is green, 84 of 84, BP12 of test_beast_places is green again, 85 of 85.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | PASS | 63 | 2.7 | 2 |
| test_place_bodies_lane_cr | **red** | 111 | 3.0 | 2 |
| test_place_bodies_lane_cr_from_901 | PASS | 109 | 2.9 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 53 | 2.7 | 2 |

test_place_bodies_lane_cr:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.90, on average 0.58; house alike 0.50, yard alike 0.41, 5 heights]
```
