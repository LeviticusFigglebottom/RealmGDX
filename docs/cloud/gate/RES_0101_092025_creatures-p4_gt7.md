# RES 0101_092025_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:34 UTC. claude/prod-creatures-crag-p4 f19b3166b. **Taken by GT7, 09:26 UTC: test_foe_climbs_camp, test_actor_fade_and_stick, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**test_foe_climbs_camp FC9 and FC10:** of 17 bites inside the camp 522 steps stand with the hind end in the wall (none through one), and two stood in one another for 30 steps. The other two suites are green.

## Red
- `test_foe_climbs_camp` rc 1, 227 s, 0 SCRIPT ERROR, peak 4974 MB, 1 beside at start
    - [FAIL] FC9 the pack inside: 17 bites, 522 steps with a hind end in the wall, 0 through one
    - [FAIL] FC10 two in one another: 30 steps
    - SUMMARY: 9/11 PASS, 2 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_actor_fade_and_stick | f19b3166b | pass | 36 | 3.6 | 0 |
| test_every_script_loads | f19b3166b | pass | 108 | 3.6 | 0 |
