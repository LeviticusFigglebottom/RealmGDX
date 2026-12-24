# Result 1224_014500_dungeons (part, 4 to come, 01:57 UTC, by GT8)
- branch: claude/prod-lord-probe2@ea15457d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_dungeon_roost | 1 | 58 | 0 | 0 |
| test_lord_roofs | 1 | 325 | 0 | 0 |

**test_dungeon_roost** (rc=1, 58 s)
```
  [FAIL] [RO2] seed 0: clear 24.2 m across, built in 4035 ms, walk [] space ["FIGHT_ROOM_TIGHT:L2R03:194<208"]
SUMMARY: 19/20 PASS, 1 FAIL
(tail)
  [PASS] [RO2] seed 2: clear 27.5 m across, built in 3698 ms, walk [] space []
  [PASS] [RO3] seed 2: 19.6 m of air to the sky; the ledge 6.2 m up with 6.1 m over it
  [PASS] [RO4] seed 2: boulders [2.75, 3.0, 2.5] m high, 1604 of the hoard's columns gold
  [PASS] [RO1] seed 3 tier 6: ["den", "den", "roost"] []
  [PASS] [RO2] seed 3: clear 26.8 m across, built in 3617 ms, walk [] space []
  [PASS] [RO3] seed 3: 19.6 m of air to the sky; the ledge 6.2 m up with 6.1 m over it
  [PASS] [RO4] seed 3: boulders [2.75, 2.5, 2.25] m high, 1595 of the hoard's columns gold
SUMMARY: 19/20 PASS, 1 FAIL
```

**test_lord_roofs** (rc=1, 325 s)
```
PASS lines: 553
  [FAIL] LR2 :: boss_pillar_troll in mine tier 3: room to raise it in 95
  [FAIL] LR2 :: boss_pillar_troll in mine tier 5: room to raise it in 95
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 5: room to raise it in 94
  [FAIL] LR2 :: boss_rat_king in warren tier 5: room to raise it in 93
  [FAIL] LR2 :: boss_pillar_troll in cave tier 5: room to raise it in 95
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 2: room to raise it in 95
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 3: room to raise it in 92
  [FAIL] LR3 :: boss_hive_queen in insect_hive tier 3: a plain blow in 95
```

**test_lord_roofs is NOT at 0 red:** the whole red list stands above, every FAIL line. No lord strikes through a roof (LR1 is 100 of a hundred everywhere); what falls short is the room to raise a blow (LR2, 92 to 95 of a hundred) and one plain blow (LR3).

**test_dungeon_roost RO2, seed 0 only:** 24.2 m of clear floor where 26 are wanted, and "FIGHT_ROOM_TIGHT:L2R03:194<208"; seeds 1, 2 and 3 have 26.4, 27.5 and 26.8 m. On claude/prod-roost-beast the suite was green on 23 December (c2fe7b27, by GT3), so by that it comes with the join of the raised halls. Neither parent of this commit was run again here.

