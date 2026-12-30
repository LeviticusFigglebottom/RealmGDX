# Result 1229_225045_weapons-round2_gt3 (part, 1 to come, 00:08 UTC, by GT3)
- branch: claude/prod-weapons-round2-1229 @ 13c50cfae; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_fix_defeat.on_86ae5988.** Whoever takes one of these: name it in your RES file, and it leaves this list.

- **test_deaths_valley** is not in the tree of the asked commit, under any folder, and git finds no file of that name in the history I have. Nothing was run for it. Which suite is meant? The other rows run.

- **test_wind_mercy_lock: 82 of 91, nine reds, all MD8** (the rows new in 9237197bf0; the older rows of the file are green). Eight are the table **between** him and the one who lies, "its edge": at 1.2 m no cut lands in any of the four (0 of 3), at 0.8 m 0 of 3 when he fell to the side and 2 of 3 when he fell away. First and third person say the same. `may` is true each time: the lock allows it, the wood stops the blade (within 0.02 to 0.27). The ninth: first person, a table left, 1.2 m: 2 of 3 (not chance: the same in the repeat). The row "planted, the line from the shoulder alone" prints the very same numbers as the first person row (fell away, 1.2 m) it is meant to differ from. **The repeat gives the very same nine.** The lines:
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

- **test_fix_defeat does not load, and so test_every_script_loads is red:** `Parse Error: Identifier "ScreenWords" not declared`, tests/life/test_fix_defeat.gd lines 359 and 364, new in 13c50cfae0. ScreenWords is no global class; each script loads it for itself. test_life_captive, test_life_dungeon_defeat and test_life_permadeath extend this file and do not load either. Cure, one line in test_fix_defeat.gd: `const ScreenWords := preload("res://ui/kit/screen_words.gd")`. I run a copy of the test with this line, so that you have its verdict too: row test_fix_defeat.with_the_line.

- **Given over to GT10**, who has the whole list: test_town_dead, test_defeat_frame.

- **test_fix_defeat with the missing line** (13c50cfa): 15 green, 1 red, 1 skipped. Green are all the new ones: DF6b his own blow ends the grace, DF6c he reads that he is let be and when it is over. **Red: DW1**, standing still at the wolves' den the pack does not down him, so DW2 to DW5 are not asked. **NEW with this branch:** on 6cde80064, the commit it grew from, the pack downs him and DW1 to DW6 are all green. Only seen once each; the row on 61241e44 (1229_235501) is the repeat. Between the two lie e632e878e6 (a blow ends the grace) and the test's own DF6b and DF6c, played before the wolves; I have not looked for which.

2 pass, 4 not; SCRIPT ERROR lines 5; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 128 | 3.0 | 2 |
| test_fix_defeat.on_6cde8006 | PASS | 653 | 4.6 | 1 |
| test_fix_defeat.with_the_line | **red** | 666 | 4.7 | 1 |
| test_throwing | PASS | 171 | 4.5 | 1 |
| test_wind_mercy_lock | **red** | 79 | 3.0 | 1 |
| test_wind_mercy_lock.again | **red** | 87 | 3.0 | 1 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
FAIL ES0 3669 scripts load  [res://tests/life/test_fix_defeat.gd, res://tests/life/test_life_captive.gd, res://tests/life/test_life_dungeon_defeat.gd, res://tests/life/test_life_permadeath.gd]
```

test_fix_defeat.with_the_line:
```
FAIL DW1 the pack downs him (standing still at the den)  [seq 1]
```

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

test_wind_mercy_lock.again:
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
