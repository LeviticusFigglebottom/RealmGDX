# Result 1229_153553_slopes-beds_gt4 (final)
- branch: claude/prod-slopes-r29; run on 3b971d9d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_rock_body on 3b971d9d, 8 of 11 rows, three red.** RB1: 8 of 316 blocks are off the measure (0.87 m out at the most, the row allows 0.02 to 0.75 m and a root of 0.10 m). RB2: at 39 degrees it still lays 2 ledges, on the 1.5 m bank none. RB3: 7 of 6258 stones on the 24 other faces are buried, none afloat. No parent of this commit was run here. The branch has moved on to 15e885ecb (the blocks' sides lean back by 0.09), called "WIP, not run" by its own message; that one was not asked for and is not run.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_rock_body | - | RED (exit 1) | 72 | 2.9 | 0 | - | 3b971d9d |
| test_every_script_loads | - | PASS | 241 | 2.9 | 0 | - | 3b971d9d |

test_rock_body, the failing lines:
```
FAIL RB1 316 blocks stand out of the face by 0.87 m at the most, 8 wrongly, 316 with a level top; planted, pushed 0.9 m out: 316 told
FAIL RB2 at 39 degrees 2 ledges and 1 outcrops, on a bank of 1.5 m 0 ledges; planted: the 60 degrees above have 316
FAIL RB3 6258 stones on 24 other faces: 7 buried, 0 afloat; planted, a metre lower: 4986 buried; 0.4 m higher: 580 afloat
```
