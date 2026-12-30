# Result 1230_165518_worldgen_gt4 (part, 17:05 UTC, 3 to come)
- branch: claude/prod-worldgen-four-try6; run on 2a0f84a2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 1

**Taken by GT4, 16:59 UTC: zz_dbg4.gd and zz_dbg5.gd (whole output), test_town_inn_bed three times (seed=1 let=1; seed=2 let=1; plain).** What is not named here is not mine.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_dbg4 tool | 1:x 2:x 3:x 1:0 2:0 3:0 4:0 7:0 | PASS | 501 | 3.2 | 0 | - | 2a0f84a2 |
| zz_dbg5 tool | - | RED (exit -15) | 497 | 3.2 | 1 | - | 2a0f84a2 |

zz_dbg5 tool, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'herds' on a base object of type 'Dictionary'.
```

To come: test_town_inn_bed seed 1 let 1, test_town_inn_bed seed 2 let 1, test_town_inn_bed
