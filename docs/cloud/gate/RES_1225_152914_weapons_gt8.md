# Result 1225_152914_weapons_gt8 (final, 16:01 UTC, by GT8)
- branch: claude/prod-weapons-probe@f194a8b4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **FAIL** | 1 | 579 | 0 | 0 |

**test_cloak_falls** (rc=1, 579 s)
```
  [FAIL] CF7 ok   planted, it is where it has to be at once: [27, 70, 81] mm in a frame, still, walking, running
  [FAIL] at rest its hem stands off by 241 mm (plumb 232), for [(0.730364, 0.230406), (0.733464, 0.219017), (0.739468, 0.190809), (0.484732, 0.171465)]
  [FAIL] at rest its hem stands off by 228 mm (plumb 217), for [(0.740471, 0.220853), (0.735213, 0.216655), (0.740982, 0.176109), (0.755348, 0.174462)]
  [FAIL] at rest its hem stands off by 207 mm (plumb 186), for [(0.759634, 0.199448), (0.752373, 0.197502), (0.619912, 0.160974), (0.751945, 0.159332)]
  [FAIL] at rest its hem stands off by 214 mm (plumb 186), for [(0.757941, 0.200085), (0.757376, 0.192234), (0.763946, 0.157316), (0.621662, 0.156376)]
  [FAIL] at rest its hem stands off by 238 mm (plumb 219), for [(0.736982, 0.222723), (0.742936, 0.208964), (0.741691, 0.185375), (0.757956, 0.158718)]
  [FAIL] at rest its hem stands off by 244 mm (plumb 232), for [(0.728638, 0.232187), (0.73211, 0.22047), (0.737782, 0.192901), (0.48501, 0.172545)]
  [FAIL] at rest its hem stands off by 220 mm (plumb 203), for [(0.747162, 0.213313), (0.742486, 0.20879), (0.747088, 0.167945), (0.759863, 0.167276)]
  [FAIL] CF10 ok   ... and at rest its hem hangs 9.3 cm behind his calf, where his tunic ends the cloth is 3.7 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 7.3 cm behind his calf, where his tunic ends the cloth is 3.7 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 11.3 cm behind his calf, where his tunic ends the cloth is 5.7 cm behind that
  [FAIL] CF10 BAD  ... and at rest its hem hangs 12.0 cm behind his calf, where his tunic ends the cloth is 6.5 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 10.1 cm behind his calf, where his tunic ends the cloth is 4.5 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 7.1 cm behind his calf, where his tunic ends the cloth is 3.5 cm behind that
  [FAIL] CF9 ok   planted, one stiff piece: 65.8 cm
  [FAIL] CF10 ok   planted, the hem held out: 36.1 cm
  [FAIL] the board ends 0.69 down the cloak, which gives way by 105 mm there
  [FAIL] CF8 ok   planted, the board does not go with the cloth: that is 52.9 cm before it
```

**Taken by GT8, 15:32 UTC: test_cloak_falls.** What is not named here is not mine.

**67 of 68 (55 of 64 on fd823606): one BAD left,** `[FAIL] CF10 BAD  ... and at rest its hem hangs 12.0 cm behind his calf, where his tunic ends the cloth is 6.5 cm behind that`
All CF lines (the test's own words: ok or BAD counts):
```
  [PASS] CF0 ok   cloak: his near body is there, and the cloak on it
  [PASS] CF1 ok   cloak, walk: the hem goes 43 mm in a frame at most (5 frames after he sets off), a foot 72
  [PASS] CF2 ok   cloak, walk: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 200 and 282 mm out
  [PASS] CF3 ok   cloak, walk: short of what is under it by 0.0 mm near by, by 0 mm at 12 m
  [PASS] CF4 ok   cloak, walk planted: 75 mm in a frame, and 19 times back
  [PASS] CF1 ok   cloak, trot: the hem goes 43 mm in a frame at most (5 frames after he sets off), a foot 142
  [PASS] CF2 ok   cloak, trot: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 262 and 389 mm out
  [PASS] CF3 ok   cloak, trot: short of what is under it by 0.0 mm near by, by 29 mm at 12 m
  [PASS] CF4 ok   cloak, trot planted: 135 mm in a frame, and 22 times back
  [PASS] CF1 ok   cloak, run: the hem goes 43 mm in a frame at most (6 frames after he sets off), a foot 157
  [PASS] CF2 ok   cloak, run: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 200 and 299 mm out
  [PASS] CF3 ok   cloak, run: short of what is under it by 0.0 mm near by, by 0 mm at 12 m
  [PASS] CF4 ok   cloak, run planted: 202 mm in a frame, and 32 times back
  [PASS] CF0 ok   mail+cloak: his near body is there, and the cloak on it
  [PASS] CF1 ok   mail+cloak, walk: the hem goes 43 mm in a frame at most (5 frames after he sets off), a foot 72
  [PASS] CF2 ok   mail+cloak, walk: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 200 and 280 mm out
  [PASS] CF3 ok   mail+cloak, walk: short of what is under it by 0.0 mm near by, by 0 mm at 12 m
  [PASS] CF4 ok   mail+cloak, walk planted: 75 mm in a frame, and 19 times back
  [PASS] CF1 ok   mail+cloak, trot: the hem goes 43 mm in a frame at most (4 frames after he sets off), a foot 142
  [PASS] CF2 ok   mail+cloak, trot: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 261 and 387 mm out
  [PASS] CF3 ok   mail+cloak, trot: short of what is under it by 0.0 mm near by, by 27 mm at 12 m
  [PASS] CF4 ok   mail+cloak, trot planted: 135 mm in a frame, and 22 times back
  [PASS] CF1 ok   mail+cloak, run: the hem goes 43 mm in a frame at most (5 frames after he sets off), a foot 157
  [PASS] CF2 ok   mail+cloak, run: it turns back by more than 100 mm 0 times in 4.0 s; it hangs between 200 and 299 mm out
  [PASS] CF3 ok   mail+cloak, run: short of what is under it by 0.0 mm near by, by 0 mm at 12 m
  [PASS] CF4 ok   mail+cloak, run planted: 201 mm in a frame, and 32 times back
  [PASS] CF7 ok   still and strikes: the hem goes 43 mm in a frame at most (planted, it is where it has to be at once: 27)
  [PASS] CF7 ok   walks and strikes: the hem goes 43 mm in a frame at most (planted, it is where it has to be at once: 70)
  [PASS] CF7 ok   runs and strikes: the hem goes 43 mm in a frame at most (planted, it is where it has to be at once: 81)
  [FAIL] CF7 ok   planted, it is where it has to be at once: [27, 70, 81] mm in a frame, still, walking, running
  [FAIL] at rest its hem stands off by 241 mm (plumb 232), for [(0.730364, 0.230406), (0.733464, 0.219017), (0.739468, 0.190809), (0.484732, 0.171465)]
  [PASS] CF5 ok   hem 1.6 under the knee, walks: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 246724 corners met cloth
  [FAIL] at rest its hem stands off by 228 mm (plumb 217), for [(0.740471, 0.220853), (0.735213, 0.216655), (0.740982, 0.176109), (0.755348, 0.174462)]
  [PASS] CF5 ok   hem 1.6 under the knee, trots: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 271616 corners met cloth
  [FAIL] at rest its hem stands off by 207 mm (plumb 186), for [(0.759634, 0.199448), (0.752373, 0.197502), (0.619912, 0.160974), (0.751945, 0.159332)]
  [PASS] CF5 ok   hem 1.6 under the knee, runs: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 226749 corners met cloth
  [FAIL] at rest its hem stands off by 214 mm (plumb 186), for [(0.757941, 0.200085), (0.757376, 0.192234), (0.763946, 0.157316), (0.621662, 0.156376)]
  [PASS] CF5 ok   hem 1.6 under the knee, back: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 278556 corners met cloth
  [FAIL] at rest its hem stands off by 238 mm (plumb 219), for [(0.736982, 0.222723), (0.742936, 0.208964), (0.741691, 0.185375), (0.757956, 0.158718)]
  [PASS] CF5 ok   hem 1.6 under the knee, left: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 69528 corners met cloth
  [FAIL] at rest its hem stands off by 244 mm (plumb 232), for [(0.728638, 0.232187), (0.73211, 0.22047), (0.737782, 0.192901), (0.48501, 0.172545)]
  [PASS] CF5 ok   hem 1.6 under the knee, right: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 251474 corners met cloth
  [FAIL] at rest its hem stands off by 220 mm (plumb 203), for [(0.747162, 0.213313), (0.742486, 0.20879), (0.747088, 0.167945), (0.759863, 0.167276)]
  [PASS] CF6 ok   hem 1.6, planted, a cloak that stands off for nobody, he runs: 25.1 cm (223061 corners met cloth, 1344647 in the rows above)
  [PASS] CF8 ok   shield on his back, walks: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 131411 corners met cloth; the hem goes 43 mm in a frame at most
  [PASS] CF8 ok   ... and the cloth is 0.0 cm before the board at most (187973 places looked at); it tips by 10.2 degrees at most
  [PASS] CF9 ok   ... no cloth further forward than -2.1 cm before the middle of his hips, at (3.9, -9.400001, -0.4)
  [FAIL] CF10 ok   ... and at rest its hem hangs 9.3 cm behind his calf, where his tunic ends the cloth is 3.7 cm behind that
  [PASS] CF8 ok   shield on his back, trots: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 97994 corners met cloth; the hem goes 43 mm in a frame at most
  [PASS] CF8 ok   ... and the cloth is 0.0 cm before the board at most (186135 places looked at); it tips by 10.2 degrees at most
  [PASS] CF9 ok   ... no cloth further forward than -2.1 cm before the middle of his hips, at (-3.9, -9.400001, -0.4)
  [FAIL] CF10 ok   ... and at rest its hem hangs 7.3 cm behind his calf, where his tunic ends the cloth is 3.7 cm behind that
  [PASS] CF8 ok   shield on his back, runs: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 98729 corners met cloth; the hem goes 43 mm in a frame at most
  [PASS] CF8 ok   ... and the cloth is 0.0 cm before the board at most (186704 places looked at); it tips by 10.2 degrees at most
  [PASS] CF9 ok   ... no cloth further forward than -4.1 cm before the middle of his hips, at (-4.2, -9.2, -0.4)
  [FAIL] CF10 ok   ... and at rest its hem hangs 11.3 cm behind his calf, where his tunic ends the cloth is 5.7 cm behind that
  [PASS] CF8 ok   shield on his back, back: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 86059 corners met cloth; the hem goes 43 mm in a frame at most
  [PASS] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188318 places looked at); it tips by 10.2 degrees at most
  [PASS] CF9 ok   ... no cloth further forward than -3.7 cm before the middle of his hips, at (-3.7, -4.1, -1.1)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 12.0 cm behind his calf, where his tunic ends the cloth is 6.5 cm behind that
  [PASS] CF8 ok   shield on his back, left: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 66275 corners met cloth; the hem goes 43 mm in a frame at most
  [PASS] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188966 places looked at); it tips by 9.4 degrees at most
  [PASS] CF9 ok   ... no cloth further forward than -2.9 cm before the middle of his hips, at (-4.2, -9.400001, -0.4)
  [FAIL] CF10 ok   ... and at rest its hem hangs 10.1 cm behind his calf, where his tunic ends the cloth is 4.5 cm behind that
  [PASS] CF8 ok   shield on his back, right: a boot, calf or his tunic 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 76926 corners met cloth; the hem goes 43 mm in a frame at most
  [PASS] CF8 ok   ... and the cloth is 0.0 cm before the board at most (189676 places looked at); it tips by 9.5 degrees at most
  [PASS] CF9 ok   ... no cloth further forward than -1.9 cm before the middle of his hips, at (-3.9, -9.400001, -0.4)
  [FAIL] CF10 ok   ... and at rest its hem hangs 7.1 cm behind his calf, where his tunic ends the cloth is 3.5 cm behind that
  [FAIL] CF9 ok   planted, one stiff piece: 65.8 cm
  [FAIL] CF10 ok   planted, the hem held out: 36.1 cm
  [FAIL] CF8 ok   planted, the board does not go with the cloth: that is 52.9 cm before it
  [PASS] CF0 ok   a woman in a gown, and a cloak over it
  [PASS] CF5 ok   a gown under it, walks: a boot, calf or her gown 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 169349 corners met cloth
  [PASS] CF5 ok   a gown under it, runs: a boot, calf or her gown 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 165856 corners met cloth
  [PASS] CF5 ok   a gown under it, back: a boot, calf or her gown 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 273241 corners met cloth
CLOAK FALLS: 67 of 68
```

