# Result 1223_030604_weapons-ways (part, 03:14 UTC)
- branch: claude/fix-barrow-stone @ 143437a9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

A. test_barrow_ways_round on 143437a9, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [WR1] 14 barrows; without a way to the bier: 
  [PASS] [WR2] round behind the stone, more than 9 m or no way: 
  [PASS] [WR3] planted, the ground behind the stone shut: 14 of 14 find no short way
BARROW_WAYS_ROUND_SUMMARY: passed=3 failed=0
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_ways_round | PASS | 312 | 1.7 |  |

To come: test_barrow_end, test_barrow_halls, test_barrow_keeps_him, test_barrow_mouth, test_barrow_nowhere_safe:seed=11, test_barrow_nowhere_safe:seed=42, test_barrow_ways_round_on_a62d002e, test_dungeon_roster, test_dungeon_space, test_every_foe_hurts, test_foes_come, test_living_valley_integrated, test_out_of_the_water, test_valley_site_dungeon_mount, test_way_back, test_ws8_dungeon_occupants, test_ws8_valley_dungeon_combat, test_ws8b_barrow_save, test_ws8b_ranged_spells, test_ws8b_species_hooks, test_ws8b_valley_barrow, test_ws8c_barrow_fire_save, test_ws8c_lurk_lock
