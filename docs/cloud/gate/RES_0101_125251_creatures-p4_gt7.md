# RES 0101_125251_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 13:30 UTC. claude/prod-creatures-doors-p4 4d59d1f79. **Taken by GT7, 12:56 UTC: test_foe_doors_life.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**New suite, first run: FL1 and FL2 green, FL3 and FL4 red.**
- FL3, he on the loft: both with a blade have drawn off and nobody was inside, as wanted; what is missing is that they call out: 0 calls. (The row also wants him still on the loft, and does not print it.)
- FL4, the planted fault, is not caught: nobody stays inside, nobody goes through a wall. It follows straight on FL3, where they have just drawn off; the row does not print whether anybody came in again first (`came`). If not, there was nothing for the plant to spoil.
No second run here: 762ec728a takes this commit's place (0101_132722, with GT9).

## Red
- `test_foe_doors_life` rc 1, 222 s, 0 SCRIPT ERROR, peak 4838 MB, 1 beside at start
    - [FAIL] FL3 he on the loft: 2 of 2 with a blade have drawn off, 0 calls, 0 frames inside
    - [FAIL] FL4 planted: 0 still inside, 0 steps through a wall
    - SUMMARY: 4/6 PASS, 2 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
