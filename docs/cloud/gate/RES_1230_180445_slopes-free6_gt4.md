# Result 1230_180445_slopes-free6_gt4 (part, 18:31 UTC, 2 to come)
- branch: claude/prod-slopes-falls; run on 577316d8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 18:06 UTC: test_work_free, test_falls_footing, test_ledge, test_slip_out, test_house_back.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ledge | - | PASS | 101 | 3.3 | 0 | - | 577316d8 |
| test_slip_out | --fixed-fps 60 | PASS | 427 | 3.0 | 0 | - | 577316d8 |
| test_work_free | --fixed-fps 60 | RED (exit 1) | 1298 | 4.7 | 0 | - | 577316d8 |

test_work_free, the failing lines:
```
FAIL WF1 a player gets out of 4 of 9 notches [8.89585113525391, 0.31512469053268, 1.48150730133057, 8.50235939025879, 0.31532192230225, 0.75990724563599, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
FAIL-LIST a player notch 0 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 1 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 1 way 2: (-0.25, 0.2, -0.71) floor 14 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)
FAIL-LIST a player notch 2 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 2 way 2: (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.62 way 0 v (0.0, -15.0, -2.5)
FAIL WF1 a townsman gets out of 8 of 9 notches [8.89585113525391, 8.48994827270508, 1.48150730133057, 8.50235939025879, 8.48995399475098, 0.75990724563599, 8.49465560913086, 8.48994445800781, 1.57460939884186]; planted, without it 3 of them hold him
FAIL-LIST a townsman notch 1 way 2: (-0.25, 0.2, -0.71) floor 14 wall 1 hangs 0.68 way 0 v (0.0, 1.3, -0.1)
FAIL-LIST crypt: 10 rooms, 188952 corners of the body, volume (952, 128, 952), from the first room's middle (59.5, 3.0, 59.5) one sees [(59.5, 0.0, 59.5), (59.5, 16.0, 59.5), "nothing", "nothing", "nothing", "nothing"]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL-LIST barrow: 8 rooms, 177600 corners of the body, volume (720, 128, 720), from the first room's middle (45.0, 5.0, 74.0) one sees [(45.0, 0.0, 74.0), (45.0, 16.0, 74.0), "nothing", "nothing", (45.0, 5.8, 90.0), "nothing"]
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL-LIST sewer: 8 rooms, 55284 corners of the body, volume (968, 128, 732), from the first room's middle (104.75, 3.0, 75.25) one sees [(104.75, 0.0, 75.25), (104.75, 16.0, 75.25), "nothing", (121.0, 3.8, 75.25), (104.75, 3.8, 91.5), "nothing"]
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
```

To come: test_falls_footing, test_house_back
