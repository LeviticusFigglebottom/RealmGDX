# Result 1222_220425_dungeons (part, 22:18 UTC)
- branch: claude/prod-dungeon-ends @ 073d6f85 (the second half of the list; the first is GT3's); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 6 pass, 3 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 2 runs, 244 objects in 2 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- **test_dungeon_puzzles_integrated is red without a plant, and new**: "Vault unlock emits ... 4-item relic treasure ledger :: pence=900". The test wants `total_treasure_pence` over 5000 (line 256). trial-s4b b0ed0215 passes it. Since then 3a04e18b ("what the saint kept comes into the pack, once") changed the Vault's treasure: the value or the test's floor has to follow.
- With `plant=machine` the caption check goes red as it must; the line above is red there too.
- In the table a run with `plant=` counts as good when it is red.

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_halls | PASS | 298 | 1.8 |  |
| test_dungeon_puzzles_integrated | **FAIL** (exit 1) | 2 | 0.2 |  |
| test_dungeon_puzzles_integrated:plant=machine | red, as the plant must be | 2 | 0.2 |  |
| test_esc_takes_the_top | PASS | 194 | 4.5 |  |
| test_flagon_door | PASS | 111 | 4.4 |  |
| test_item_loop | PASS | 30 | 1.6 |  |
| test_items_valley_live | PASS | 101 | 2.9 |  |
| test_valley_site_dungeon_mount | **FAIL** (exit 1) | 165 | 3.1 |  |
| test_vault_hero | PASS | 39 | 3.8 |  |

```
test_dungeon_puzzles_integrated
  [FAIL] Vault unlock emits deterministic Chronicle Discovery Record & 4-item relic treasure ledger :: pence=900
test_dungeon_puzzles_integrated:plant=machine
  [FAIL] All 47 captions of the five locks are in words :: ["Turns outer rune drum CW (+3): outer->MOON(x)."]
  [FAIL] Vault unlock emits deterministic Chronicle Discovery Record & 4-item relic treasure ledger :: pence=900
test_valley_site_dungeon_mount
  [FAIL] SM14 the level behind the stair was built ahead of him; going down took 823 ms on the main thread
```

To come: test_barrow_keeps_him, test_vault_journey, test_way_back, test_way_back:--seeds,2,--kinds,none,plant=ledge, test_ws5c_one_purse, test_ws8b_valley_barrow
