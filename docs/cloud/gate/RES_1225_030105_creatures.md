# Result 1225_030105_creatures (part, 4 to come, by GT6)
- branch: claude/prod-creatures-bodies @ 3f5a0048; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 25 December 03:08 UTC.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 3f5a0048 | **FAIL** rc=1 | 74 | 2.9 | 0 |

**test_beast_places** @ 3f5a0048 (rc=1, 74 s)
```
  [FAIL] BP2 bone_pit its walls stand where the site keeps free (planted: one moved out is seen) -- 2 corners out
  [FAIL] BP10 the ground's own colour where it is known, each side its own (planted: without it the form is another) -- [706, 562, 0, 28]
BEAST PLACES: FAIL (81 passed, 2 failed)
```
