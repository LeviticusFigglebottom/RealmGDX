# Result 1223_035826_dungeons_b (final, 04:46 UTC, by GT3; 10 of 10)
- branch: claude/prod-wide-bodies @ 81967d28 (from hoard_wakes on f657733e or 776037e0: only the mount test differs); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_wide_bodies+narrow | **red** | 361 | 2.3 |
| test_foes_come | PASS | 416 | 3.3 |
| test_wide_bodies+2 | **red** | 928 | 2.4 |
| test_every_foe_hurts | PASS | 90 | 3.1 |
| test_hoard_wakes | PASS | 96 | 2.9 |
| test_ws8b_species_hooks | PASS | 32 | 0.7 |
| test_ws8b_barrow_save | PASS | 92 | 2.3 |
| test_vault_fight | PASS | 50 | 3.8 |
| test_combat_blow_order | PASS | 89 | 3.0 |
| test_db_bosses_e2e | PASS | 201 | 3.7 |

test_wide_bodies+narrow:
```
[FAIL] WB3 448 pushes against the walls, 398 ended too near ["barrow/s1/L1 L1R03 a boss of 1.13 m to side 0 at (714, 24, 241)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 1 at (687, 24, 313)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 2 at (582, 32, 432)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 3 at (546, 24, 316)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 4 at (520, 24, 271)", "barrow/s1/L1 L1R03 a boss of 1.13 m to side 5 at (525, 24, 203)"]
```

test_wide_bodies+2:
```
[FAIL] WB2 132 walks: 0 species shut in, 1 no more to the door
```

## Notes
- **The other suites are all green.** test_valley_site_dungeon_mount: see RES_1223_042320_dungeons.md (776037e0, four of four green). The whole outputs of test_wide_bodies stand in RES_1223_035826_dungeons_a.md.
