# Result 1223_142942_creatures (final, 16:09 UTC, by GT3)
- branch: claude/prod-roost-beast @ a9c881235; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_fauna_life 1972 of 1974:** the new warmth rows, "the warmth is the planner's own, 0.101 C off at most", where under 0.05 is wanted, in the frozen and in the warm world alike (one figure in both: a steady offset, not chance). The antelope has its body. A second run gives the same.
**The other eleven suites are green, test_biome_fauna among them** (otters and swans are no longer counted as beasts in the water) and test_dungeon_roost.

11 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_biome_fauna, test_creature_voices, test_yard_animals

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_hunt | PASS | 76 | 2.6 | 2 |
| test_beast_tracks | PASS | 2 | 0 | 3 |
| test_beast_warns | PASS | 27 | 1.9 | 3 |
| test_biome_fauna | PASS | 107 | 2.7 | 2 |
| test_creature_voices | PASS | 111 | 3.1 | 2 |
| test_dungeon_roost | PASS | 52 | 2.6 | 2 |
| test_fauna_life | **red** | 121 | 2.6 | 2 |
| test_fauna_life.run2 | **red** | 114 | 2.6 | 2 |
| test_hero_framing | PASS | 2 | 0 | 3 |
| test_roost_beast | PASS | 67 | 2.5 | 2 |
| test_wide_bodies | PASS | 344 | 2.4 | 2 |
| test_wild_monsters | PASS | 66 | 1.9 | 3 |
| test_yard_animals | PASS | 103 | 3.2 | 2 |

test_fauna_life:
```
FAIL frozen: the warmth is the planner's own, 0.101 C off at most
FAIL warm: the warmth is the planner's own, 0.101 C off at most
FAUNA LIFE: FAILED (1972 passed, 2 failed)
```

test_fauna_life.run2:
```
FAIL frozen: the warmth is the planner's own, 0.101 C off at most
FAIL warm: the warmth is the planner's own, 0.101 C off at most
FAUNA LIFE: FAILED (1972 passed, 2 failed)
```
