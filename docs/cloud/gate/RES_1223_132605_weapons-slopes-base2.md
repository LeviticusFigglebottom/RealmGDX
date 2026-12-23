# Result 1223_132605_weapons-slopes-base2 (complete, by GT6)
- branch: claude/cloud-z-trial5 @ 5bd352fb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_poi_setpieces | 5bd352fb | **FAIL** rc=1 | 300 | 2.7 | 0 |

**test_poi_setpieces** @ 5bd352fb (rc=1, 300 s)
```
  FAIL landforms: grown set pieces on the page ground (seeds 1-2): 53696 columns at 0.5 m, 5 floating, 0 buried ["badlands 1 poi_border_post_-418_60: 5 floating (gap 0.42 m), 0 buried (0.00 m)"]
RESULT: FAIL
```
