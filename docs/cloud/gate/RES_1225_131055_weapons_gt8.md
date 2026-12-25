# Result 1225_131055_weapons_gt8 (final, 13:45 UTC, by GT8)
- branch: claude/prod-weapons-probe@4da9826a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **FAIL** | 1 | 273 | 0 | 0 |

**test_cloak_falls** (rc=1, 273 s)
```
  [FAIL] CF2 BAD  cloak, walk: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 197 and 334 mm out
  [FAIL] CF3 BAD  cloak, run: short of what is under it by 11.1 mm near by, by 17 mm at 12 m
  [FAIL] CF2 BAD  mail+cloak, walk: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 196 and 337 mm out
  [FAIL] CF3 BAD  mail+cloak, run: short of what is under it by 11.0 mm near by, by 17 mm at 12 m
  [FAIL] CF8 ok   shield on his back, walks: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 45905 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185352 places looked at); it tips by 11.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -7.3 cm before the middle of his hips, at (-3.4, -3.6, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 26.4 cm behind his calf
  [FAIL] CF8 ok   shield on his back, trots: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 57203 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185137 places looked at); it tips by 11.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -7.1 cm before the middle of his hips, at (3.7, -3.5, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 27.7 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, runs: a boot or calf 4.4 cm through the cloth at (-4.1, -10.3, -8.400001), frame 15, in 1 of 90 looks; 133017 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185381 places looked at); it tips by 11.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -6.9 cm before the middle of his hips, at (-3.5, -3.8, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 24.1 cm behind his calf
  [FAIL] CF8 ok   shield on his back, back: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 75106 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (186925 places looked at); it tips by 11.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -2.0 cm before the middle of his hips, at (-3.3, -4.2, -1.3)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 27.8 cm behind his calf
  [FAIL] CF8 ok   shield on his back, left: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 42891 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185856 places looked at); it tips by 10.7 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -6.3 cm before the middle of his hips, at (3.4, -4.2, -1.5)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 24.3 cm behind his calf
  [FAIL] CF8 ok   shield on his back, right: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 42205 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185957 places looked at); it tips by 10.8 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -7.0 cm before the middle of his hips, at (-3.3, -3.9, -1.6)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 25.9 cm behind his calf
  [FAIL] CF9 ok   planted, one stiff piece: 53.7 cm
  [FAIL] CF10 ok   planted, the hem held out: 29.1 cm
  [FAIL] the board ends 0.69 down the cloak, which gives way by 118 mm there
  [FAIL] CF8 ok   planted, the board does not go with the cloth: that is 43.7 cm before it
```

**Taken by GT8, 13:18 UTC: test_cloak_falls.** What is not named here is not mine.

**47 of 64 (43ad8a8d had 54); the engine refuses no mesh any more (644 there).** All CF lines (the test's own words: ok or BAD counts):
```
  [PASS] CF0 ok   cloak: his near body is there, and the cloak on it
  [PASS] CF1 ok   cloak, walk: the hem goes 40 mm in a frame at most (16 frames after he sets off), a foot 72
  [FAIL] CF2 BAD  cloak, walk: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 197 and 334 mm out
  [PASS] CF3 ok   cloak, walk: short of what is under it by 0.0 mm near by, by 51 mm at 12 m
  [PASS] CF4 ok   cloak, walk planted: 106 mm in a frame, and 19 times back
  [PASS] CF1 ok   cloak, trot: the hem goes 40 mm in a frame at most (9 frames after he sets off), a foot 142
  [PASS] CF2 ok   cloak, trot: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 199 and 322 mm out
  [PASS] CF3 ok   cloak, trot: short of what is under it by 0.0 mm near by, by 28 mm at 12 m
  [PASS] CF4 ok   cloak, trot planted: 126 mm in a frame, and 22 times back
  [PASS] CF1 ok   cloak, run: the hem goes 40 mm in a frame at most (19 frames after he sets off), a foot 157
  [PASS] CF2 ok   cloak, run: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 46 and 180 mm out
  [FAIL] CF3 BAD  cloak, run: short of what is under it by 11.1 mm near by, by 17 mm at 12 m
  [PASS] CF4 ok   cloak, run planted: 215 mm in a frame, and 32 times back
  [PASS] CF0 ok   mail+cloak: his near body is there, and the cloak on it
  [PASS] CF1 ok   mail+cloak, walk: the hem goes 40 mm in a frame at most (16 frames after he sets off), a foot 72
  [FAIL] CF2 BAD  mail+cloak, walk: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 196 and 337 mm out
  [PASS] CF3 ok   mail+cloak, walk: short of what is under it by 0.0 mm near by, by 51 mm at 12 m
  [PASS] CF4 ok   mail+cloak, walk planted: 105 mm in a frame, and 19 times back
  [PASS] CF1 ok   mail+cloak, trot: the hem goes 40 mm in a frame at most (9 frames after he sets off), a foot 142
  [PASS] CF2 ok   mail+cloak, trot: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 200 and 325 mm out
  [PASS] CF3 ok   mail+cloak, trot: short of what is under it by 0.0 mm near by, by 30 mm at 12 m
  [PASS] CF4 ok   mail+cloak, trot planted: 126 mm in a frame, and 22 times back
  [PASS] CF1 ok   mail+cloak, run: the hem goes 40 mm in a frame at most (18 frames after he sets off), a foot 157
  [PASS] CF2 ok   mail+cloak, run: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 47 and 182 mm out
  [FAIL] CF3 BAD  mail+cloak, run: short of what is under it by 11.0 mm near by, by 17 mm at 12 m
  [PASS] CF4 ok   mail+cloak, run planted: 216 mm in a frame, and 32 times back
  [PASS] CF7 ok   still and strikes: the hem goes 40 mm in a frame at most (planted, it is where it has to be at once: 48)
  [PASS] CF7 ok   walks and strikes: the hem goes 40 mm in a frame at most (planted, it is where it has to be at once: 73)
  [PASS] CF7 ok   runs and strikes: the hem goes 40 mm in a frame at most (planted, it is where it has to be at once: 101)
  [PASS] CF7 ok   planted, it is where it has to be at once: [48, 73, 101] mm in a frame, still, walking, running
  [PASS] CF5 ok   hem 1.6 under the knee, walks: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 201199 corners met cloth
  [PASS] CF5 ok   hem 1.6 under the knee, trots: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 248853 corners met cloth
  [PASS] CF5 ok   hem 1.6 under the knee, runs: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 214926 corners met cloth
  [PASS] CF5 ok   hem 1.6 under the knee, back: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 271601 corners met cloth
  [PASS] CF5 ok   hem 1.6 under the knee, left: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 42504 corners met cloth
  [PASS] CF5 ok   hem 1.6 under the knee, right: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 206846 corners met cloth
  [PASS] CF6 ok   hem 1.6, planted, a cloak that stands off for nobody, he runs: 25.0 cm (217594 corners met cloth, 1185929 in the rows above)
  [FAIL] CF8 ok   shield on his back, walks: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 45905 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185352 places looked at); it tips by 11.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -7.3 cm before the middle of his hips, at (-3.4, -3.6, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 26.4 cm behind his calf
  [FAIL] CF8 ok   shield on his back, trots: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 57203 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185137 places looked at); it tips by 11.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -7.1 cm before the middle of his hips, at (3.7, -3.5, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 27.7 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, runs: a boot or calf 4.4 cm through the cloth at (-4.1, -10.3, -8.400001), frame 15, in 1 of 90 looks; 133017 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185381 places looked at); it tips by 11.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -6.9 cm before the middle of his hips, at (-3.5, -3.8, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 24.1 cm behind his calf
  [FAIL] CF8 ok   shield on his back, back: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 75106 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (186925 places looked at); it tips by 11.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -2.0 cm before the middle of his hips, at (-3.3, -4.2, -1.3)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 27.8 cm behind his calf
  [FAIL] CF8 ok   shield on his back, left: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 42891 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185856 places looked at); it tips by 10.7 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -6.3 cm before the middle of his hips, at (3.4, -4.2, -1.5)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 24.3 cm behind his calf
  [FAIL] CF8 ok   shield on his back, right: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 42205 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185957 places looked at); it tips by 10.8 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -7.0 cm before the middle of his hips, at (-3.3, -3.9, -1.6)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 25.9 cm behind his calf
  [FAIL] CF9 ok   planted, one stiff piece: 53.7 cm
  [FAIL] CF10 ok   planted, the hem held out: 29.1 cm
  [FAIL] CF8 ok   planted, the board does not go with the cloth: that is 43.7 cm before it
CLOAK FALLS: 47 of 64
```

