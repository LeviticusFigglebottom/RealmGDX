# Result 1223_103434_lordfights (final, 11:17 UTC, by GT3)
- branch: claude/prod-lord-probe @ 5e4a8599b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_lord_bodies 220 of 223 and one SCRIPT ERROR (it was green on 09573912): boss_rat_king has no `feint` clip**, so READ (breaks its habit once) and SHOW (every clip of a lord) are red and `test_lord_bodies.gd:122` in `_shows` reads a missing key. Third row, END: boss_house_founder leaves what one takes at (-0.89, -0.05, 0.63), 5 cm under the floor.

**test_lord_fights 99 of 100: LF4 again, the bog hag is 4.54 m high in a hall 3.6 m high**, the same row as twice on 09573912 (100128), so not run again; the founder's and rat king's added rows pass.
A second run of test_lord_bodies gives the same three rows and the same SCRIPT ERROR.

test_db_boss_duels was killed for memory by this box after 511 s (too many jobs of mine beside it; no verdict of the test) and runs again.

0 pass, 4 not; SCRIPT ERROR 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_boss_duels | **killed (memory?)** | 1135 | 3.6 | 3 |
| test_lord_bodies | **red** | 8 | 0.5 | 3 |
| test_lord_bodies.run2 | **red** | 11 | 0.5 | 3 |
| test_lord_fights | **red** | 391 | 2.4 | 3 |

test_db_boss_duels:
```
| deep_serpent | giant_serpent | 2 | won 32 s, 65% left, 0 used | won 57 s, 79% left, 2 used | won 44 s, 67% left, 2 used | 3/3 | sweep heavy | flood | 1 | fell 13 s, boss 47% |
| naga_oracle | naga | 2 | won 27 s, 97% left, 0 used | won 48 s, 85% left, 0 used | won 32 s, 49% left, 0 used | 3/3 | gaze heavy | ward flood | 1 | fell 10 s, boss 65% |
| flood_spirit | flood_spirit | 2 | won 31 s, 60% left, 0 used | won 59 s, 83% left, 0 used | won 36 s, 59% left, 2 used | 2/2 | sweep heavy | flood dark | 1 | fell 5 s, boss 83% |
| obsidian_warden | obsidian_golem | 2 | won 65 s, 72% left, 1 used | won 83 s, 62% left, 0 used | won 95 s, 75% left, 1 used | 3/3 | heavy sweep | fire collapse | 1 | fell 7 s, boss 88% |
| ember_wyrm | salamander_drake | 2 | won 31 s, 73% left, 0 used | won 48 s, 78% left, 0 used | won 37 s, 55% left, 0 used | 3/3 | sweep heavy | fire collapse | 1 | fell 12 s, boss 65% |
| basilisk | sand_wyrm | 2 | won 56 s, 71% left, 2 used | won 65 s, 80% left, 0 used | won 50 s, 78% left, 1 used | 3/3 | heavy sweep gaze | collapse | 1 | fell 6 s, boss 81% |
| bog_hag | hag | 2 | won 36 s, 89% left, 0 used | won 62 s, 48% left, 1 used | won 53 s, 55% left, 0 used | 3/3 | gaze heavy sweep | dark adds | 1 | fell 9 s, boss 65% |
| roost_dragon | hearth_drake | 2 | won 40 s, 100% left, 0 used | won 38 s, 62% left, 0 used | won 66 s, 82% left, 0 used | 3/3 | sweep heavy | fire collapse dark | 1 | fell 7 s, boss 73% |
| hive_queen | wasp_queen | 2 | won 16 s, 76% left, 0 used | won 39 s, 60% left, 5 used | won 21 s, 61% left, 0 used | 2/2 | sweep heavy | adds dark | 1 | fell 7 s, boss 56% |
| gaoler | revenant_soldier | 2 | won 32 s, 58% left, 1 used | fell 108 s, 0% left, 5 used | won 72 s, 47% left, 3 used | 3/3 | heavy | adds dark | 1 | fell 5 s, boss 83% |
| grey_lady | revenant_soldier | 2 | won 33 s, 50% left, 0 used | won 154 s, 75% left, 2 used | fell 89 s, 0% left, 5 used | 3/3 | gaze heavy sweep | dark adds | 1 | fell 10 s, boss 56% |
| rime_wight | frost_giant | 2 | won 28 s, 100% left, 0 used | won 42 s, 100% left, 0 used | won 31 s, 81% left, 0 used | 3/3 | heavy | collapse dark | 1 | fell 8 s, boss 74% |
```

test_lord_bodies:
```
  [FAIL] END :: boss_house_founder: what one takes is within a man's reach where it lies - (-0.893, -0.052, 0.631), alone at -0.05 m
  [FAIL] READ :: boss_rat_king: it breaks its habit once
  [FAIL] SHOW :: boss_rat_king: every clip of a lord - ["feint"]
SCRIPT ERROR: Invalid access to property or key 'feint' on a base object of type 'Dictionary'.
```

test_lord_bodies.run2:
```
  [FAIL] END :: boss_house_founder: what one takes is within a man's reach where it lies - (-0.893, -0.052, 0.631), alone at -0.05 m
  [FAIL] READ :: boss_rat_king: it breaks its habit once
  [FAIL] SHOW :: boss_rat_king: every clip of a lord - ["feint"]
SCRIPT ERROR: Invalid access to property or key 'feint' on a base object of type 'Dictionary'.
```

test_lord_fights:
```
  [FAIL] bog_hag: LF4 his hall holds him -- 14.0 x 3.6 m; he 4.54 high, 2.84 to a side (size 1.00), low
SUMMARY: 99/100 PASS, 1 FAIL
```
