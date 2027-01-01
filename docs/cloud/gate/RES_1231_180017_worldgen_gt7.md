# RES 1231_180017_worldgen_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:12 UTC. claude/prod-worldgen-five-try13 b78470166. **Taken by GT7, 18:08 UTC: test_every_script_loads, test_towns_whole:only=old_empire:1,old_empire:2,old_empire:3,old_empire:4, test_towns_whole:only=free_cities:1,free_cities:2,free_cities:3,free_cities:4, test_towns_whole:only=frontier_colonies:1,frontier_colonies:2,frontier_colonies:3,frontier_colonies:4.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**free_cities and frontier_colonies were not run here:** 1231_184803_worldgen (6ab138cb7) takes the place of what had not begun, by the lane's word. old_empire 1 to 4 did run, below.

## Red
- `test_towns_whole:only=old_empire:1,old_empire:2,old_empire:3,old_empire:4` rc 1, 299 s, 0 SCRIPT ERROR, peak 3463 MB, 2 beside at start
    - FAIL TW1 nothing askew, open or loose: 1 faults  [old_empire:4 wall hamlet_5: a gap of 8.0 m at (-487, -2663)]
    - FAIL TW3 the wall ends at the water in a tower: 1 faults  [old_empire:4 Ashebrook: the wall ends at the water without a tower at (-493.6, -2667.3)]
    - FAIL TW5 nobody looks out of the town from the market: 2 faults  [old_empire:4 Caelawyn: the way to the gate at (1598.2, 101.0) is straight (4.0 m aside at most, 82 m long); old_empire:4 Caelawyn: the way to the gate at (1443.6, 100.8) is straight (3.4 m aside at most, 81 m long)]
    - test_towns_whole: FAIL (3)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | b78470166 | pass | 128 | 3.1 | 0 |
