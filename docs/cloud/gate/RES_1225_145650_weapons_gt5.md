# Result 1225_145650_weapons_gt5 (final, 15:13 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 14:58 UTC
- branch: claude/prod-weapons-probe @ 64aeb654; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **red** (exit 1) | 557 | 2.6 | 0 | 0 |

### test_cloak_falls: failing lines
```
  [FAIL] CF3 BAD  cloak, run: short of what is under it by 5.7 mm near by, by 22 mm at 12 m
  [FAIL] CF3 BAD  mail+cloak, run: short of what is under it by 5.3 mm near by, by 23 mm at 12 m
  [FAIL] CF7 ok   planted, it is where it has to be at once: [26, 70, 89] mm in a frame, still, walking, running
  [FAIL] at rest its hem stands off by 214 mm (plumb 194), for [(0.75326, 0.20622), (0.749347, 0.201192), (0.763723, 0.160721), (0.753033, 0.159884)]
  [FAIL] at rest its hem stands off by 236 mm (plumb 225), for [(0.735941, 0.22548), (0.732542, 0.219619), (0.750086, 0.180651), (0.7408, 0.177381)]
  [FAIL] at rest its hem stands off by 212 mm (plumb 184), for [(0.754788, 0.202424), (0.760771, 0.188736), (0.755076, 0.165126), (0.62084, 0.151904)]
  [FAIL] at rest its hem stands off by 228 mm (plumb 219), for [(0.739836, 0.221947), (0.7322, 0.21972), (0.736305, 0.181162), (0.757165, 0.173672)]
  [FAIL] at rest its hem stands off by 229 mm (plumb 204), for [(0.747875, 0.2113), (0.74964, 0.201251), (0.75408, 0.170507), (0.758903, 0.154852)]
  [FAIL] at rest its hem stands off by 219 mm (plumb 198), for [(0.74829, 0.210667), (0.750872, 0.199914), (0.753584, 0.170544), (0.76064, 0.152808)]
  [FAIL] at rest its hem stands off by 233 mm (plumb 223), for [(0.739416, 0.222458), (0.731462, 0.220483), (0.735423, 0.182179), (0.757151, 0.17394)]
  [FAIL] CF10 ok   ... and at rest its hem hangs 10.8 cm behind his calf, where his tunic ends the cloth is 5.4 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 8.7 cm behind his calf, where his tunic ends the cloth is 5.1 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 8.8 cm behind his calf, where his tunic ends the cloth is 3.4 cm behind that
  [FAIL] CF10 BAD  ... and at rest its hem hangs 14.5 cm behind his calf, where his tunic ends the cloth is 8.7 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 7.5 cm behind his calf, where his tunic ends the cloth is 3.8 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 10.4 cm behind his calf, where his tunic ends the cloth is 5.3 cm behind that
  [FAIL] CF9 ok   planted, one stiff piece: 60.6 cm
  [FAIL] CF10 ok   planted, the hem held out: 37.9 cm
  [FAIL] the board ends 0.69 down the cloak, which gives way by 105 mm there
  [FAIL] CF8 ok   planted, the board does not go with the cloth: that is 48.1 cm before it
```

## Notes
- test_cloak_falls on 64aeb654: 65 of 68. The three that count (marked BAD): CF3 cloak, run: 5.7 mm short near by, 22 mm at 12 m; CF3 mail+cloak, run: 5.3 mm and 23 mm; CF10: at rest one hem hangs 14.5 cm behind his calf (12 allowed), 8.7 cm behind where his tunic ends. The boots through the cloth of 7efccd2c are gone. The other lines with [FAIL] in this log are marked ok by the suite itself.
