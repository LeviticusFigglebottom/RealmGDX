# Result 1223_030604_weapons-ways (final)
- branch: claude/fix-barrow-stone @ 143437a9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 20 pass, 6 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 9 runs, 244 objects in 3 runs, 366 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**A and B say what the lane expects: the ground behind the stone was the cause, and the fix holds.**
- A, on 143437a9: test_barrow_ways_round 3 of 3 green. test_barrow_nowhere_safe with seed=11, which was red at 37 places on d32fce20, is green, 2 of 2.
- B, the same test on a62d002e: WR1 and WR2 RED as expected. WR1 names one single occupant without a way to the bier, `barrow_skeleton_1 at (138, 24, 622)` in the barrow of seed 11: the one the bots never could draw out. WR2: in 11 of 14 barrows there is no way round under 29 m.
- Beside the list asked for, the suites a grep for "dais" or "reliquary" names round the barrow run too: test_out_of_the_water, test_dungeon_roster, test_valley_site_dungeon_mount, test_living_valley_integrated.
- **C, final: no red of this commit.** test_dungeon_roster R2 is red with the same three unknown biomes on a62d002e, so it is old. test_foes_come (FC6) and test_every_foe_hurts are green here.
- test_out_of_the_water OW4 is red on a62d002e with the same words, so it is old. test_ws8_dungeon_occupants W3 is the known old one. test_way_back, test_dungeon_space, test_ws8_valley_dungeon_combat, test_living_valley_integrated and test_valley_site_dungeon_mount are green.

A. test_barrow_ways_round on 143437a9, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [WR1] 14 barrows; without a way to the bier: 
  [PASS] [WR2] round behind the stone, more than 9 m or no way: 
  [PASS] [WR3] planted, the ground behind the stone shut: 14 of 14 find no short way
BARROW_WAYS_ROUND_SUMMARY: passed=3 failed=0
```

A. test_barrow_nowhere_safe, seed=11, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [NS0] the leader at the hoard, and the bier
  bier (8178.25, 1.5, 12.75), stone (8178.281, 2.75, 13.65625), chest (8176.156, 1.8125, 11.90625), leader at home (149.0, 24.0, 486.0) = (8179.812, 1.5, 8.375)
  [PASS] [NS1] 67 places tried round the bier; it never struck him at 0: 
BARROW_NOWHERE_SAFE_SUMMARY: passed=2 failed=0
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

A. test_barrow_nowhere_safe, seed=42, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [NS0] the leader at the hoard, and the bier
  bier (8178.5, 1.5, -12.875), stone (8178.531, 2.75, -13.71875), chest (8180.656, 1.8125, -11.96875), leader at home (66.0, 24.0, 267.0) = (8174.625, 1.5, -5.3125)
  [PASS] [NS1] 69 places tried round the bier; it never struck him at 0: 
BARROW_NOWHERE_SAFE_SUMMARY: passed=2 failed=0
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

B. the same test_barrow_ways_round on a62d002e, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] [WR1] 14 barrows; without a way to the bier: 1233533940 barrow_skeleton_1 at (138, 24, 622)
  [FAIL] [WR2] round behind the stone, more than 9 m or no way: 1233533940 29.1 m, 1930790595 28.9 m, 4075 28.9 m, 4112 28.9 m, 4149 29.1 m, 4186 29.1 m, 4223 29.1 m, 4260 29.1 m, 4371 29.1 m, 4408 29.1 m, 4445 28.9 m
  [PASS] [WR3] planted, the ground behind the stone shut: 14 of 14 find no short way
BARROW_WAYS_ROUND_SUMMARY: passed=1 failed=2
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_end | PASS | 156 | 2.6 |  |
| test_barrow_halls | PASS | 414 | 1.8 |  |
| test_barrow_keeps_him | PASS | 462 | 2.4 |  |
| test_barrow_mouth | PASS | 168 | 2.7 |  |
| test_barrow_nowhere_safe:seed=11 | PASS | 118 | 2.4 |  |
| test_barrow_nowhere_safe:seed=42 | PASS | 138 | 2.4 |  |
| test_barrow_ways_round | PASS | 312 | 1.7 |  |
| test_barrow_ways_round_on_a62d002e | **FAIL** (exit 1) | 308 | 1.7 |  |
| test_dungeon_roster | **FAIL** (exit 1) | 502 | 1.7 |  |
| test_dungeon_roster_on_a62d002e | **FAIL** (exit 1) | 484 | 1.7 |  |
| test_dungeon_space | PASS | 624 | 1.9 |  |
| test_every_foe_hurts | PASS | 72 | 2.4 |  |
| test_foes_come | PASS | 358 | 2.8 |  |
| test_living_valley_integrated | PASS | 306 | 3.2 |  |
| test_out_of_the_water | **FAIL** (exit 1) | 953 | 2.4 |  |
| test_out_of_the_water_on_a62d002e | **FAIL** (exit 1) | 963 | 2.4 |  |
| test_valley_site_dungeon_mount | PASS | 174 | 3.0 |  |
| test_way_back | PASS | 879 | 2.0 |  |
| test_ws8_dungeon_occupants | **FAIL** (exit 1) | 94 | 1.8 |  |
| test_ws8_valley_dungeon_combat | PASS | 66 | 2.4 |  |
| test_ws8b_barrow_save | PASS | 118 | 2.0 |  |
| test_ws8b_ranged_spells | PASS | 54 | 1.7 |  |
| test_ws8b_species_hooks | PASS | 58 | 1.7 |  |
| test_ws8b_valley_barrow | PASS | 100 | 2.6 |  |
| test_ws8c_barrow_fire_save | PASS | 186 | 1.8 |  |
| test_ws8c_lurk_lock | PASS | 50 | 1.7 |  |

```
test_barrow_ways_round_on_a62d002e
  [FAIL] [WR1] 14 barrows; without a way to the bier: 1233533940 barrow_skeleton_1 at (138, 24, 622)
  [FAIL] [WR2] round behind the stone, more than 9 m or no way: 1233533940 29.1 m, 1930790595 28.9 m, 4075 28.9 m, 4112 28.9 m, 4149 29.1 m, 4186 29.1 m, 4223 29.1 m, 4260 29.1 m, 4371 29.1 m, 4408 29.1 m, 4445 28.9 m
test_dungeon_roster
  [FAIL] [R2] site_kinds matches the biome, era, template and bestiary registries -- ["unknown_biome:cactus_scrub", "unknown_biome:laurel_forest", "unknown_biome:olive_terraces"]
test_dungeon_roster_on_a62d002e
  [FAIL] [R2] site_kinds matches the biome, era, template and bestiary registries -- ["unknown_biome:cactus_scrub", "unknown_biome:laurel_forest", "unknown_biome:olive_terraces"]
test_out_of_the_water
  [FAIL] OW4 :: planted, 0 kg, without the jump: 4 of 10 upright banks hold him
test_out_of_the_water_on_a62d002e
  [FAIL] OW4 :: planted, 0 kg, without the jump: 4 of 10 upright banks hold him
test_ws8_dungeon_occupants
  [FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.14 ms over 40 frames
```
