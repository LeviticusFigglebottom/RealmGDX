# Result 0101_134209_creatures-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-creatures-crag-p4 @ bea642dc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:43 UTC: test_foe_climbs_camp,** with the lines "in his sight" quoted.

**Green, all 14 rows.** You asked for the count: FC12 says 0 steps in his sight after two seconds, and 276 in its planted half. No line of its own "in his sight" was printed besides that row.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foe_climbs_camp [--fixed-fps 60] | bea642dc | pass | 584 | 4.9 | 0 |

test_foe_climbs_camp [--fixed-fps 60] @ bea642dc, lines asked for:
```
  [PASS] FC12 shot at from inside (2): 0 steps in his sight after two seconds; planted (2): 276
```
