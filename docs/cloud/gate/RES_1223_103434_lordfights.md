# Result 1223_103434_lordfights (final, 10:57 UTC, by GT3)
- branch: claude/prod-lord-probe @ 5e4a8599b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_lord_bodies 220 of 223 and one SCRIPT ERROR (it was green on 09573912): boss_rat_king has no `feint` clip**, so READ (breaks its habit once) and SHOW (every clip of a lord) are red and `test_lord_bodies.gd:122` in `_shows` reads a missing key. Third row, END: boss_house_founder leaves what one takes at (-0.89, -0.05, 0.63), 5 cm under the floor.

**test_lord_fights 99 of 100: LF4 again, the bog hag is 4.54 m high in a hall 3.6 m high**, the same row as twice on 09573912 (100128), so not run again; the founder's and rat king's added rows pass.
A second run of test_lord_bodies gives the same three rows and the same SCRIPT ERROR.

0 pass, 4 not; SCRIPT ERROR 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_boss_duels | **killed (memory?)** | 511 | 2.9 | 3 |
| test_lord_bodies | **red** | 8 | 0.5 | 3 |
| test_lord_bodies.run2 | **red** | 11 | 0.5 | 3 |
| test_lord_fights | **red** | 391 | 2.4 | 3 |

test_db_boss_duels:
```
|---|---|---|---|---|---|---|---|---|---|---|
| barrow_king | draugr | 2 | won 53 s, 83% left, 0 used | fell 59 s, 0% left, 3 used | fell 74 s, 0% left, 5 used | 3/3 | heavy sweep | adds dark | 1 | fell 5 s, boss 84% |
| bone_lich | lich | 2 | won 30 s, 64% left, 0 used | won 46 s, 100% left, 0 used | won 33 s, 83% left, 0 used | 3/3 | heavy gaze sweep | ward collapse | 1 | fell 6 s, boss 74% |
| bandit_captain | bandit | 2 | won 77 s, 81% left, 1 used | won 57 s, 77% left, 1 used | won 56 s, 57% left, 2 used | 3/3 | heavy | adds fire | 2 | fell 9 s, boss 50% |
| house_founder | revenant_soldier | 2 | won 46 s, 100% left, 0 used | won 59 s, 57% left, 1 used | fell 94 s, 0% left, 5 used | 3/3 | heavy sweep | ward adds | 1 | fell 6 s, boss 74% |
| forge_thrall | stone_giant | 2 | won 30 s, 100% left, 0 used | won 44 s, 75% left, 1 used | won 38 s, 79% left, 2 used | 3/3 | sweep heavy | fire collapse | 1 | fell 8 s, boss 65% |
| smuggler_queen | wreckers | 2 | won 98 s, 59% left, 3 used | won 58 s, 50% left, 1 used | won 34 s, 45% left, 3 used | 3/3 | sweep heavy | flood adds | 1 | fell 10 s, boss 46% |
| goblin_warchief | goblin_tribe | 2 | won 23 s, 100% left, 0 used | won 41 s, 83% left, 0 used | won 26 s, 77% left, 0 used | 3/3 | heavy | adds fire | 1 | fell 7 s, boss 65% |
| pillar_troll | cave_troll | 2 | won 39 s, 97% left, 0 used | won 68 s, 100% left, 0 used | won 46 s, 63% left, 0 used | 3/3 | heavy sweep | collapse | 2 | fell 6 s, boss 76% |
| rat_king | rat_king | 2 | won 25 s, 83% left, 0 used | won 71 s, 74% left, 0 used | won 99 s, 53% left, 5 used | 2/2 | sweep heavy | adds dark | 1 | fell 6 s, boss 61% |
| den_mother | cave_bear | 2 | won 34 s, 100% left, 0 used | won 68 s, 61% left, 0 used | won 47 s, 79% left, 1 used | 2/2 | heavy sweep | adds | 1 | fell 5 s, boss 79% |
| deep_serpent | giant_serpent | 2 | won 32 s, 65% left, 0 used | won 57 s, 79% left, 2 used | won 44 s, 67% left, 2 used | 3/3 | sweep heavy | flood | 1 | fell 13 s, boss 47% |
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
