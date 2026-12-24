# Result 1224_233151_motion-ride_gt3 (part, 1 to come, 23:39 UTC, by GT3)
- branch: claude/prod-motion-ride @ d93db4166; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_saddle_pass 101 of 101 on d93db416.** For the reader: the corner that was red before (he more than 0.4 m lower and more than 1.1 m to the side) is asked with the game's own limit there now, MeleeContact.MISS_M (0.30 m) and not with 0.10 m; the reason stands beside it in the test (EDGE: the end of arm and blade together). Everywhere else 0.10 m holds, and the plant finds the old stroke out. test_horse_river is green too.

**test_horse_river_country, 6 of 7: CR1 is mended whole: riding on finds the way out at all 13 places (4 were missed before).** Red is another row now, CR2, at one place: she comes out at (56, -880) by a new way and stands at (63.5, -873.3), and there he cannot get down on any of the six sides. Its own list: left, both places: 1.5 and 2.0 m lower and water; right at 1.2 m: 1.5 m higher, no room; before and behind: no room or not walkable; **right at 1.8 m: walkable and with room, but 1.7 m higher than she stands (0.6 allowed).** A bank that steep is no slope he should step onto from the saddle, so the likelier cure is that she goes a step or two further out before she stands. One run; a second one follows when the switch's suites leave room.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_horse_river, test_horse_river_country

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_river | PASS | 181 | 3.6 | 2 |
| test_horse_river_country | **red** | 226 | 3.6 | 2 |
| test_saddle_pass | PASS | 237 | 2.2 | 1 |

test_horse_river_country:
```
FAIL CR2 on the bank he can get down  [["(56.0, -880.0) at (63.5, 25.5, -873.3): l -1.5 m unwalkable water, r +1.5 m unwalkable no room, l2 -2.0 m unwalkable water, r2 +1.7 m, back +0.0 m unwalkable, front +0.0 m unwalkable no room"]]
HORSE RIVER COUNTRY: FAIL
```
