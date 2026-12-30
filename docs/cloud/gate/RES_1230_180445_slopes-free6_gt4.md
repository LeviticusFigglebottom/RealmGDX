# Result 1230_180445_slopes-free6_gt4 (part, 18:25 UTC, 3 to come)
- branch: claude/prod-slopes-falls; run on 577316d8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

**Taken by GT4, 18:06 UTC: test_work_free, test_falls_footing, test_ledge, test_slip_out, test_house_back.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ledge | - | PASS | 101 | 3.3 | 0 | - | 577316d8 |
| test_slip_out | --fixed-fps 60 | PASS | 427 | 3.0 | 0 | - | 577316d8 |

To come: test_work_free, test_falls_footing, test_house_back
