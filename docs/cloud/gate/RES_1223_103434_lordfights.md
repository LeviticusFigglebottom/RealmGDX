# Result 1223_103434_lordfights (final, 16:09 UTC, by GT3)
- branch: claude/prod-lord-probe @ 5e4a8599b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_lord_bodies 220 of 223 and one SCRIPT ERROR (it was green on 09573912): boss_rat_king has no `feint` clip**, so READ (breaks its habit once) and SHOW (every clip of a lord) are red and `test_lord_bodies.gd:122` in `_shows` reads a missing key. Third row, END: boss_house_founder leaves what one takes at (-0.89, -0.05, 0.63), 5 cm under the floor.

**test_lord_fights 99 of 100: LF4 again, the bog hag is 4.54 m high in a hall 3.6 m high**, the same row as twice on 09573912 (100128), so not run again; the founder's and rat king's added rows pass.
A second run of test_lord_bodies gives the same three rows and the same SCRIPT ERROR.

test_db_boss_duels gave no verdict on 5e4a8599: this box killed it twice for memory (my jobs beside it) and the third run gave way to three urgent ones. It is asked for on the newer 642e7f5a (1223_115642_creatures, GT5). Its verdict on 09573912 stands in RES_1223_100128_creatures.md.

0 pass, 3 not; SCRIPT ERROR lines 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_lord_bodies | **red** | 8 | 0.5 | 3 |
| test_lord_bodies.run2 | **red** | 11 | 0.5 | 3 |
| test_lord_fights | **red** | 391 | 2.4 | 3 |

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
