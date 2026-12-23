# Result 1223_111843_creatures (final, 13:07 UTC, by GT5; 10 of 10)
- taken by GT5, 2026-12-23 12:15 UTC
- branch: claude/prod-roost-beast @ e7513099; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_lord_bodies | PASS | 36 | 1.9 | 0 | 0 |
| test_beast_tracks | PASS | 1 | 0.0 | 0 | 0 |
| test_dungeon_roost | PASS | 86 | 2.6 | 0 | 0 |
| test_beast_hunt | PASS | 110 | 2.6 | 0 | 0 |
| test_roost_beast | PASS | 105 | 2.7 | 0 | 0 |
| test_ws8_dungeon_occupants | **red** (exit 1) | 149 | 2.5 | 0 | 1 |
| test_fauna_life | PASS | 114 | 2.6 | 0 | 0 |
| test_biome_fauna | PASS | 150 | 2.7 | 0 | 1 |
| test_wide_bodies | PASS | 602 | 2.4 | 0 | 0 |
| test_wild_monsters | PASS | 74 | 1.9 | 0 | 0 |



### test_ws8_dungeon_occupants: failing lines
```
  [FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.24 ms over 40 frames
SUMMARY: 10/11 PASS, 1 FAIL (104676 ms)
```

## Notes
- test_valley_combat_encounters does not exist at e7513099 (GT3's finding): not run.
- test_ws8_dungeon_occupants W3 (no live web cells) is not this branch's: red on a62d002e too (GT3, RES 024748_lead-one).
