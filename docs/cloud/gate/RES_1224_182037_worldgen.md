# Result 1224_182037_worldgen (final, 18:43 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 8436e2571; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Red on 8436e257 in worlds 1 and 2, green on the trunk claude/one b7919ac0 and on 99cdb482: it is prod-worldgen-home's own** (each with the test file of its own commit; world 1: 351 samples missed, 43 on 99cdb482; world 2: 177 and 29).

**The counts, whole, for the look lane** (each world: ground water without far water near it, and the other way round):

8436e257 (claude/prod-worldgen-home):
```
     world 1: 12 pages with water, 48612 m2 of it, 14835 ms
FAIL world 1: water of the near ground with no far water within 4 m of it: 351 of 12153 samples
ok   world 1: far water with no near water within 4 m of it: 0 samples
ok   world 1: open water lies at its level where no block stands: 0 of 5736 samples are over 0.3 m off (worst 0.00 m)
     world 1: besides these, off their level in a cell at a named falls 5, in a cell at the shore 209; far water past the near in a shore's or falls' cell 50
ok   planted, a far page without its water: 1441 of 1441 samples are missed
     world 2: 10 pages with water, 42184 m2 of it, 12793 ms
FAIL world 2: water of the near ground with no far water within 4 m of it: 177 of 10546 samples
ok   world 2: far water with no near water within 4 m of it: 0 samples
ok   world 2: open water lies at its level where no block stands: 0 of 4895 samples are over 0.3 m off (worst 0.00 m)
     world 2: besides these, off their level in a cell at a named falls 4, in a cell at the shore 68; far water past the near in a shore's or falls' cell 16
ok   planted, a far page without its water: 1296 of 1296 samples are missed
     world 5: 6 pages with water, 43372 m2 of it, 17237 ms
ok   world 5: water of the near ground with no far water within 4 m of it: 25 of 10843 samples
ok   world 5: far water with no near water within 4 m of it: 0 samples
ok   world 5: open water lies at its level where no block stands: 0 of 6395 samples are over 0.3 m off (worst 0.00 m)
     world 5: besides these, off their level in a cell at a named falls 2, in a cell at the shore 239; far water past the near in a shore's or falls' cell 0
ok   planted, a far page without its water: 1107 of 1107 samples are missed
FAR WATER: 2 FAILED (12 checks)
```

99cdb482 (look):
```
     world 1: 9 pages with water, 38792 m2 of it, 17101 ms
ok   world 1: water of the near ground with no far water within 4 m of it: 43 of 9698 samples
ok   world 1: far water with no near water within 4 m of it: 0 samples
ok   world 1: open water lies at its level where no block stands: 0 of 5144 samples are over 0.3 m off (worst 0.00 m)
     world 1: besides these, off their level in a cell at a named falls 5, in a cell at the shore 195; far water past the near in a shore's or falls' cell 21; the worst of the shore cells 1.51 m, at (-467, 1243): water -5.10, far -3.59, ground -7.26, corners -4.03 2.25 2.25 0.01
ok   world 1: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
ok   world 1: the far ring is one skin over 46362 points, 390 of its cells crossed by river or road: torn at 0 (worst 0.00 m at (0.0, 0.0))
ok   planted, one cell's corner of the ring lifted by 2 m: found
ok   planted, a far page without its water: 1134 of 1134 samples are missed
     world 2: 8 pages with water, 34604 m2 of it, 18045 ms
ok   world 2: water of the near ground with no far water within 4 m of it: 29 of 8651 samples
ok   world 2: far water with no near water within 4 m of it: 0 samples
ok   world 2: open water lies at its level where no block stands: 0 of 4350 samples are over 0.3 m off (worst 0.00 m)
     world 2: besides these, off their level in a cell at a named falls 4, in a cell at the shore 68; far water past the near in a shore's or falls' cell 4; the worst of the shore cells 2.02 m, at (-507, -1257): water 29.95, far 31.97, ground 27.70, corners 1.86 -24.83 2.25 -8.72
ok   world 2: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
ok   world 2: the far ring is one skin over 46413 points, 393 of its cells crossed by river or road: torn at 0 (worst 0.00 m at (0.0, 0.0))
ok   planted, one cell's corner of the ring lifted by 2 m: found
ok   planted, a far page without its water: 1266 of 1266 samples are missed
     world 5: 8 pages with water, 42756 m2 of it, 15312 ms
ok   world 5: water of the near ground with no far water within 4 m of it: 51 of 10689 samples
ok   world 5: far water with no near water within 4 m of it: 0 samples
ok   world 5: open water lies at its level where no block stands: 0 of 6190 samples are over 0.3 m off (worst 0.00 m)
     world 5: besides these, off their level in a cell at a named falls 2, in a cell at the shore 205; far water past the near in a shore's or falls' cell 1; the worst of the shore cells 5.77 m, at (-227, 1245): water -5.10, far 0.67, ground -7.24, corners -15.38 2.20 2.25 0.53
ok   world 5: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
ok   world 5: the far ring is one skin over 46197 points, 379 of its cells crossed by river or road: torn at 0 (worst 0.00 m at (0.0, 0.0))
ok   planted, one cell's corner of the ring lifted by 2 m: found
ok   planted, a far page without its water: 1107 of 1107 samples are missed
ok   world 3: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
ok   world 4: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
ok   world 6: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
ok   world 7: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
ok   world 8: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
ok   world 9: the river leaves the pages at both ends at its own level (worst step 0.00 m); 2 highroads leave them
```

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_far_water | **red** | 167 | 2.1 | 2 |
| test_far_water.on_99cdb482 | PASS | 157 | 2.1 | 3 |
| test_far_water.on_one_b7919ac0 | PASS | 101 | 2.1 | 3 |

test_far_water:
```
FAIL world 1: water of the near ground with no far water within 4 m of it: 351 of 12153 samples
FAIL world 2: water of the near ground with no far water within 4 m of it: 177 of 10546 samples
FAR WATER: 2 FAILED (12 checks)
```
