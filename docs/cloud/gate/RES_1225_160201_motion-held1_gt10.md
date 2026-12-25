# Result 1225_160201_motion-held1_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride-held @ 6702f375; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 16:03 UTC, whole.**

**test_ride_pose: one row red, HELD, the mount:** 31 ticks at most with nothing under him, his soles 1.19 m up then; 0:floor 32:- 63:hands 69:seat. The other HELD rows stand below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ride_pose | 6702f375 | **FAIL** rc=1 | 40 | 3.1 | 0 |

**test_ride_pose** @ 6702f375 (rc=1, 40 s)
```
  [FAIL] HELD :: mount: something carries him all the way — 31 ticks at most with nothing under him, his soles 1.19 m up then; 0:floor 32:- 63:hands 69:seat 
SUMMARY 51/52
```

test_ride_pose @ 6702f375, lines asked for:
```
  [FAIL] HELD :: mount: something carries him all the way — 31 ticks at most with nothing under him, his soles 1.19 m up then; 0:floor 32:- 63:hands 69:seat 
  [PASS] HELD :: dismount: something carries him all the way — 0 ticks at most with nothing under him, his soles 0.00 m up then; 0:iron 4:seat 13:hands 39:floor 
  [PASS] HELD :: planted: beside her with his feet in the air nothing carries him — ["", 0.2994772195816]
SUMMARY 51/52
```
