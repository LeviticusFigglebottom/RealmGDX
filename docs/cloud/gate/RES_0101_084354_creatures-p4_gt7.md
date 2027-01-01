# RES 0101_084354_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:38 UTC. claude/prod-creatures-crag-p4 c9caa755f. **Taken by GT7, 09:05 UTC: test_foe_climbs, test_foe_climbs_camp, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_foe_climbs FU4:** on open ground the wolves bite (11), up on the block not once (0). Every other row green, the camp suite too.

## Red
- `test_foe_climbs` rc 1, 185 s, 0 SCRIPT ERROR, peak 4791 MB, 1 beside at start
    - [FAIL] FU4 the wolves bite on open ground (11) and up on the block (0)
    - SUMMARY: 10/11 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_foe_climbs_camp | c9caa755f | pass | 207 | 5.1 | 0 |
| test_every_script_loads | c9caa755f | pass | 117 | 3.5 | 0 |
