# Result 1225_021923_weapons_gt3 (final, 02:43 UTC, by GT3)
- branch: claude/prod-weapons-near @ 73fece245; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_near_miss: 24 of 29 (with `--fixed-fps 60`, as its head says). What the aid is for works: ND1, ND2, ND3, ND5, ND6, ND8 are green in both views, for bow, crossbow and sling.** The five rows:
- **ND4, fp and tp: the one to look at. The shot does leap.** From the beast's back out to the open it rises by 10.28 degrees (fp) and 9.81 (tp) within one tenth of a degree of the crosshair; allowed are 0.7. That is as hard as the planted hard edge (8.43), so on this box the soft strip between FULL_DEG and GONE_DEG does nothing at one place. The two ends are right (3.1 to 13.6; "ten degrees off it is the shot it always was"). One step taking the whole rise fits the beast dropping out of the marks, or out of sight (`sees`), at once, rather than a wrong curve; read from the numbers, not traced.
- **ND7, fp and tp, "planted, the old rule: the one that runs across is missed": the plant hits here.** "inf m" stands for a shot that never passed over because it struck. So the old rule too can hit a deer running across at 12 m/s; the row does not tell the two rules apart.
- **ND1 with the javelin at 13 m: "passes inf m over its back":** it struck the deer or came down before it; the row prints the same for both.

**test_every_script_loads: one script, not yours:** tests/sk/test_sk_magic_saves.gd line 86 calls `_set_down()`, which got lost in a merge (c41e50f60). 0e1889845 on claude/pc-country-on has it back and is green in this suite; it comes with the next join.

**test_n_hunt_e2e: 4 of 7; the test is the old one here.** The same three rows (HU02 to HU04) were red on d7bfed25 with the country on and green without it, before any of this work; T has mended the test (claude/cloud-t-switch 080afce9). **With T's file (row test_n_hunt_e2e.with_Ts_test_080afce9): 6 of 7, HU03 and HU04 are green.** HU02 is left, by its sentence and not by what happens: the deer falls to one hit, E dresses it, 2 of meat and the hide are packed. The row also wants exactly one beast fewer in the whole valley than before the shot; with the country on, herds come and go with the land round him, so that count is likely what fails (it does not print it). For T, not for weapons.

**test_near_miss: ba217282 is answered in RES_1225_023109_weapons_gt3.md, 7534330b (the leap is cured) in RES_1225_023705_weapons_gt3.md.**

0 pass, 4 not; SCRIPT ERROR lines 1; leaks at exit: test_n_hunt_e2e, test_n_hunt_e2e.with_Ts_test_080afce9, test_near_miss

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 154 | 2.5 | 2 |
| test_n_hunt_e2e | **red** | 194 | 4.2 | 2 |
| test_n_hunt_e2e.with_Ts_test_080afce9 | **red** | 182 | 4.1 | 1 |
| test_near_miss | **red** | 12 | 3.9 | 2 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Function "_set_down()" not found in base self.
FAIL ES0 2934 scripts load  [res://tests/sk/test_sk_magic_saves.gd]
```

test_n_hunt_e2e:
```
  [FAIL] HU02 :: a grazing deer hit once falls, and E dresses it -- 46 beasts; You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown's Greenwood it was Cedric of Selibrook's game all the same.
  [FAIL] HU03 :: a deer hit on the run goes on, and falls some way off, where it is found -- 13 m off; You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown's Greenwood it was Cedric of Selibrook's game all the same.
  [FAIL] HU04 :: killed, they do not stand there again after a load; their days over, they do -- ["1099511627872", "1099511627873"] of 72 beasts
```

test_n_hunt_e2e.with_Ts_test_080afce9:
```
  [FAIL] HU02 :: a grazing deer hit once falls, and E dresses it -- 46 beasts; You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown's Greenwood it was Cedric of Selibrook's game all the same.
```

test_near_miss:
```
  [FAIL] ND4 fp: from its back out to the open the shot rises from 3.1 to 13.6 degrees over the look, by no more than 10.28 for a tenth of a degree
  [FAIL] ND7 fp: planted, the old rule: the one that runs across is missed by inf m
  [FAIL] ND4 tp: from its back out to the open the shot rises from 3.8 to 13.7 degrees over the look, by no more than 9.81 for a tenth of a degree
  [FAIL] ND7 tp: planted, the old rule: the one that runs across is missed by inf m
  [FAIL] ND1 wpn.thrown.javelin, a deer at 13 m: passes inf m over its back
```
