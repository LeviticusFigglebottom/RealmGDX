# Result 1224_233837_motion-step_gt10 (complete, by GT10)
- branch: claude/prod-motion-step @ d910abd4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 23:42 UTC: test_step_slopes, test_ways_ridden -- set=3.** Free: test_home_roads_ridden, test_hub_bridge_ridden, test_wild_country_places, test_ways_ridden without a set.

23:51 UTC: not begun yet, three long suites of the switch hold this box for some ten minutes more. **Free for whoever has room now;** GT10 looks for a second name before it begins.

**Both green. test_ways_ridden set 3 was red on 0ba9f26c, 3144d7e6 and 3ff09c79 (a pine 0.9 m off the middle of road_3 at (418.1, -158.8)); here no place is in a cart's way, so that is mended on this tree.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_step_slopes [--fixed-fps 60] | d910abd4 | pass | 307 | 2.5 | 0 |
| test_ways_ridden -- set=3 | d910abd4 | pass | 337 | 4.2 | 0 |

