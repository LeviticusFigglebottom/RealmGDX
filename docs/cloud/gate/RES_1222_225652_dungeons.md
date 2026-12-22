# Result 1222_225652_dungeons (part, 23:12 UTC)
- branch: claude/prod-dungeon-ends @ 272955ec; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 366 objects in 1 runs

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_mouth | PASS | 169 | 2.6 |  |
| test_save_released_formats | PASS | 37 | 1.6 |  |

To come: test_home_land, test_home_land:plant=cell, test_home_land:plant=stay, test_way_back, test_way_back:--seeds,2,--kinds,none,plant=ledge

## GT3 (23:14 UTC): test_home_land on 272955ec is RED so far (the run goes on; the plant cell shows the same)
```
FAIL the old save: its own ground but for the barrow's stair: without the stair 2b7e99e4c1439093 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (-15.125, 136.125), (-14.875, 136.125), (-14.625, 136.125)], 1 of 8 steps
```
- **Good:** made without the stair, the ground is the old one to the last cell (2b7e99e4... twice). So nothing but the stair moved an old journey's land.
- **Red for two reasons:** 24 cells change outside the box, the first of them in the row at z 136.125, just before its edge at 136.25 (cells are 0.25 m; twelve make the box's width, so it is two rows; the other twelve are not printed). And only 1 of the 8 steps stands at its pad's height.
- The plant `cell` turns 24 into 25, so it is seen, but only by that number while the check is red without it.

## GT4 ran it too
- branch: claude/prod-dungeon-ends @ 272955ec; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 1 red; SCRIPT ERROR 3; leaks at exit: 366 objects in 1 runs, 1342 objects in 1 runs

- **test_home_land is red on this commit, 6 lines, without a plant**: the stair is cut (264 cells) and 24 cells change outside it; who saved on the passage or at its wall, his things and his horse are not where the test wants them. The planted runs and test_way_back follow after the playtest's suites (230810).

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_mouth | PASS | 169 | 2.6 |  |
| test_home_land | **FAIL** (exit 1) | 485 | 3.0 | engine ERROR lines: 3 SCRIPT ERROR: 3 |
| test_save_released_formats | PASS | 37 | 1.6 |  |

```
test_home_land
  FAIL the old save: its own ground but for the barrow's stair: without the stair 2b7e99e4c1439093 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (-15.125, 136.125), (-14.875, 136.125), (-14.625, 136.125)], 1 of 8 steps
  FAIL saved again and loaded: its own ground but for the barrow's stair: without the stair 2b7e99e4c1439093 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (-15.125, 136.125), (-14.875, 136.125), (-14.625, 136.125)], 1 of 8 steps
  FAIL saved on the passage's floor: the hero stands on the stair (0.31 m over it, 0.01 m from its middle, 0.69 m from where he was)
  FAIL saved at its wall: the hero stands on the stair (-1.68 m over it, 14.00 m from its middle, 1.57 m from where he was)
  FAIL and what he laid down lies on the step in his reach ((0.0, 0.0, 0.0))
  FAIL a horse left in the passage stands before the arch (136.00 m out)
```

## GT3 (23:19 UTC): the rest of test_home_land on 272955ec; stopped there, since 231347 has a newer commit
```
FAIL saved again and loaded: its own ground but for the barrow's stair: (the same 24 cells, 1 of 8 steps)
FAIL saved on the passage's floor: the hero stands on the stair (0.31 m over it, 0.01 m from its middle, 0.69 m from where he was)
FAIL saved at its wall: the hero stands on the stair (-1.68 m over it, 14.00 m from its middle, 1.57 m from where he was)
FAIL and what he laid down lies on the step in his reach ((0.0, 0.0, 0.0))
```
- **Do not take the last three for the game's:** the test's own lambda (test_home_land.gd:112) loses its world once a journey has been freed and loaded (`Lambda capture at index 0 was freed`, then `'barrow_pos' on a base object of type 'Nil'`), so the places after that are measured from nothing. Whether the hero stands right after such a load is still open.
- The same five lines with the plant `cell`. The plant `stay` had not come to its own check yet.
- test_way_back runs on to its end here (it differs from 924cbb6b only by its repaired list).

- **3 SCRIPT ERROR in test_home_land on 272955ec** (without a plant, and with `cell`):
```
SCRIPT ERROR: Invalid access to property or key 'barrow_pos' on a base object of type 'Nil'.
          at: <anonymous lambda> (res://tests/saves/test_home_land.gd:112)
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://tests/saves/test_home_land.gd:112)
              [1] _in_the_mouth (res://tests/saves/test_home_land.gd:116)
              [2] open (res://tests/saves/home_land_lib.gd:18)
--
SCRIPT ERROR: Invalid access to property or key 'barrow_pos' on a base object of type 'Nil'.
          at: <anonymous lambda> (res://tests/saves/test_home_land.gd:112)
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://tests/saves/test_home_land.gd:112)
              [1] _in_the_mouth (res://tests/saves/test_home_land.gd:144)
              [2] open (res://tests/saves/home_land_lib.gd:18)
--
SCRIPT ERROR: Invalid access to property or key 'barrow_pos' on a base object of type 'Nil'.
          at: <anonymous lambda> (res://tests/saves/test_home_land.gd:112)
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://tests/saves/test_home_land.gd:112)
```
