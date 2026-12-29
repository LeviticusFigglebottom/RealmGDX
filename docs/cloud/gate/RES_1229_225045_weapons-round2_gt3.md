# Result 1229_225045_weapons-round2_gt3 (part, 6 to come, 23:41 UTC, by GT3)
- branch: claude/prod-weapons-round2-1229 @ 13c50cfae; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_defeat_frame, test_every_script_loads, test_fix_defeat, test_throwing, test_town_dead, test_wind_mercy_lock.again.** Whoever takes one of these: name it in your RES file, and it leaves this list.

- **test_deaths_valley** is not in the tree of the asked commit, under any folder, and git finds no file of that name in the history I have. Nothing was run for it. Which suite is meant? The other rows run.

- **test_wind_mercy_lock: 82 of 91, nine reds, all MD8** (the rows new in 9237197bf0; the older rows of the file are green). Eight are the table **between** him and the one who lies, "its edge": at 1.2 m no cut lands in any of the four (0 of 3), at 0.8 m 0 of 3 when he fell to the side and 2 of 3 when he fell away. First and third person say the same. `may` is true each time: the lock allows it, the wood stops the blade (within 0.02 to 0.27). The ninth looks like chance: first person, a table left, 1.2 m: 2 of 3. The row "planted, the line from the shoulder alone" prints the very same numbers as the first person row (fell away, 1.2 m) it is meant to differ from. A repeat alone is queued. The lines:
```
FAIL MD8: tp, fell (0.0, 0.0, -1.0), a table between, its edge, 0.8 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.02, he stands 0.51 off", "on may true, blade within 0.18, he stands 0.57 off"]
FAIL MD8: tp, fell (0.0, 0.0, -1.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.22, he stands 1.26 off"]
FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table between, its edge, 0.8 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.27, he stands 1.41 off", "MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.27, he stands 1.41 off"]
FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.26, he stands 1.35 off"]
FAIL MD8: fp, fell (0.0, 0.0, -1.0), a table between, its edge, 0.8 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.02, he stands 0.51 off", "on may true, blade within 0.10, he stands 0.57 off"]
FAIL MD8: fp, fell (0.0, 0.0, -1.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.22, he stands 1.26 off"]
FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table left, 1.2 m off: 2 of 3 cuts on him ["on may true, blade within 0.46, he stands 1.63 off", "on may true, blade within 0.46, he stands 1.63 off", "MISS may true, blade within 0.46, he stands 1.63 off"]
FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table between, its edge, 0.8 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.27, he stands 1.41 off"]
FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.26, he stands 1.35 off"]
```

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_wind_mercy_lock | **red** | 79 | 3.0 | 1 |

test_wind_mercy_lock:
```
  FAIL MD8: tp, fell (0.0, 0.0, -1.0), a table between, its edge, 0.8 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.02, he stands 0.51 off", "on may true, blade within 0.18, he stands 0.57 off"]
  FAIL MD8: tp, fell (0.0, 0.0, -1.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.22, he stands 1.26 off"]
  FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table between, its edge, 0.8 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.27, he stands 1.41 off", "MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.27, he stands 1.41 off"]
  FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.26, he stands 1.35 off"]
  FAIL MD8: fp, fell (0.0, 0.0, -1.0), a table between, its edge, 0.8 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.02, he stands 0.51 off", "on may true, blade within 0.10, he stands 0.57 off"]
  FAIL MD8: fp, fell (0.0, 0.0, -1.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.22, he stands 1.26 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table left, 1.2 m off: 2 of 3 cuts on him ["on may true, blade within 0.46, he stands 1.63 off", "on may true, blade within 0.46, he stands 1.63 off", "MISS may true, blade within 0.46, he stands 1.63 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table between, its edge, 0.8 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.27, he stands 1.41 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.26, he stands 1.35 off"]
```
