# Result 1225_170930_weapons-ownground5_gt10 (complete, by GT10)
- branch: claude/prod-slopes-ground @ 3f0b07ec; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 17:29 UTC, whole, three suites.** An import comes first.

**test_nature, test_place_bodies_walk: green. test_place_bodies_stand: two rows red.** BS3 at standing_stones: "rest" is not done at the thing, he is 3.0 m short and is told "You have done that here today. Come back tomorrow.", nothing changed. BS0: 14 of 77 kinds have no place in this country, or the other way round: the suite prints only "[14 of 77]".

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_nature | 3f0b07ec | pass | 146 | 6.0 | 0 |
| test_place_bodies_stand | 3f0b07ec | **FAIL** rc=1 | 1336 | 5.5 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | 3f0b07ec | pass | 703 | 3.3 | 0 |

**test_place_bodies_stand** @ 3f0b07ec (rc=1, 1336 s)
```
FAIL BS0 every kind asked for has a place in this country  [14 of 77]
FAIL BS3 standing_stones rest done at the thing, and seen  [3.0 m short, '[@interact] Touch the tallest stone as the sun goes down' (his words: 'Sit a while and rest') | You have done that here today. Come back tomorrow. / after dark: You have done that here today. Come back tomorrow. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 101, "dropped": 93, "make_ms_max": 2808.479, "set_ms_max": 93.301, "faces": 30304 }]
```
