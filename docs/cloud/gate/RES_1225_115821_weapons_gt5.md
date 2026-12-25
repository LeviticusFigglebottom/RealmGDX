# Result 1225_115821_weapons_gt5 (final, 12:27 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 12:02 UTC
- branch: claude/prod-weapons-cloak @ 7efccd2c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 211 | 2.5 | 0 | 0 |
| test_cloak_falls | **red** (exit 1) | 361 | 2.6 | 0 | 0 |

### test_cloak_falls: failing lines
```
  [FAIL] CF3 cloak, trot: short of what is under it by 45.4 mm near by, by 29 mm at 12 m
  [FAIL] CF3 cloak, run: short of what is under it by 138.4 mm near by, by 0 mm at 12 m
  [FAIL] CF3 mail+cloak, trot: short of what is under it by 45.8 mm near by, by 29 mm at 12 m
  [FAIL] CF3 mail+cloak, run: short of what is under it by 139.9 mm near by, by 0 mm at 12 m
  [FAIL] CF8 shield on his back, walks: a boot 2.6 cm through the cloth at (-4.2, -11.4, -6.5), frame 21, in 1 of 90 looks; 499 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ... and the cloth is 0.0 cm before the board at most (187277 places looked at); it tips by 11.4 degrees at most
  [FAIL] CF10 ... and at rest its hem hangs 24.5 cm behind his calf
  [FAIL] CF8 shield on his back, trots: a boot 8.6 cm through the cloth at (-4.3, -10.9, -8.400001), frame 18, in 10 of 90 looks; 2877 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ... and the cloth is 0.0 cm before the board at most (186461 places looked at); it tips by 11.5 degrees at most
  [FAIL] CF10 ... and at rest its hem hangs 25.5 cm behind his calf
  [FAIL] CF8 shield on his back, runs: a boot 10.0 cm through the cloth at (-4.1, -10.7, -8.8), frame 15, in 1 of 90 looks; 39129 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ... and the cloth is 0.0 cm before the board at most (186707 places looked at); it tips by 11.4 degrees at most
  [FAIL] CF10 ... and at rest its hem hangs 20.7 cm behind his calf
  [FAIL] CF8 ... and the cloth is 0.0 cm before the board at most (188329 places looked at); it tips by 11.4 degrees at most
  [FAIL] CF9 ... no cloth further forward than 13.8 cm before the middle of his hips
  [FAIL] CF10 ... and at rest its hem hangs 27.4 cm behind his calf
  [FAIL] CF8 ... and the cloth is 0.0 cm before the board at most (187727 places looked at); it tips by 11.3 degrees at most
  [FAIL] CF10 ... and at rest its hem hangs 22.5 cm behind his calf
  [FAIL] CF8 ... and the cloth is 0.0 cm before the board at most (187922 places looked at); it tips by 11.2 degrees at most
  [FAIL] CF10 ... and at rest its hem hangs 24.3 cm behind his calf
```

## Notes
- test_cloak_falls on 7efccd2c: 44 of 64, against 45 of 50 on d2869c40 (14 rows are new). By kind: **CF10, new, six: at rest the hem hangs 20.7 to 27.4 cm behind his calf, a hand's breadth is wanted; the plant 'hem held out' reads 27.7, so at rest it hangs nearly as far out as the plant.** CF3, four, and it was green on d2869c40: at a run the cloak is short of what is under it by 138 to 140 mm near by, at a trot by 45 to 46 mm. CF8, nine: with a shield on his back the cloth is never before the board (0.0 cm of some 187,000 places) but the board tips by 11.2 to 11.5 degrees. CF9, one. All whole above.
- Put right to CF8: three of its nine rows are boots through the cloth, with the shield on his back: 10.0 cm at a run (1 of 90 looks), 8.6 cm at a trot (10 of 90), 2.6 cm at a walk (1 of 90). The other six are the board's tilt, 11.2 to 11.5 degrees with 10.5 allowed. CF9: cloth reaches 13.8 cm before the middle of his hips.
