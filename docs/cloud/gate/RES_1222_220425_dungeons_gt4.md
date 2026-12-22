# Result 1222_220425_dungeons (part, 22:12 UTC)
- branch: claude/prod-dungeon-ends @ 073d6f85 (the second half of the list; the first is GT3's); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 2 red; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_halls | PASS | 298 | 1.8 |  |
| test_dungeon_puzzles_integrated | **FAIL** (exit 1) | 2 | 0.2 |  |
| test_dungeon_puzzles_integrated:plant=machine | red, as the plant must be | 2 | 0.2 |  |

```
test_dungeon_puzzles_integrated
  [FAIL] Vault unlock emits deterministic Chronicle Discovery Record & 4-item relic treasure ledger :: pence=900
test_dungeon_puzzles_integrated:plant=machine
  [FAIL] All 47 captions of the five locks are in words :: ["Turns outer rune drum CW (+3): outer->MOON(x)."]
  [FAIL] Vault unlock emits deterministic Chronicle Discovery Record & 4-item relic treasure ledger :: pence=900
```

To come: test_barrow_keeps_him, test_esc_takes_the_top, test_flagon_door, test_item_loop, test_items_valley_live, test_valley_site_dungeon_mount, test_vault_hero, test_vault_journey, test_way_back, test_way_back:--seeds,2,--kinds,none,plant=ledge, test_ws5c_one_purse, test_ws8b_valley_barrow
