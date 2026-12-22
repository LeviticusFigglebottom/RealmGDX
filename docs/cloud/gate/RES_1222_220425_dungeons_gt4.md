# Result 1222_220425_dungeons (final)
- branch: claude/prod-dungeon-ends @ 073d6f85 (the second half of the list; the first is GT3's); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 10 pass, 5 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 4 runs, 244 objects in 4 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- **test_dungeon_puzzles_integrated is red without a plant, and new**: "Vault unlock emits ... 4-item relic treasure ledger :: pence=900". The test wants `total_treasure_pence` over 5000 (line 256). trial-s4b b0ed0215 passes it. Since then 3a04e18b ("what the saint kept comes into the pack, once") changed the Vault's treasure: the value or the test's floor has to follow.
- With `plant=machine` the caption check goes red as it must; the line above is red there too.
- In the table a run with `plant=` counts as good when it is red.
- **test_way_back is red in all 14 kinds, and the fault is the test's, not the dungeons'** (as far as its own search goes): line 37, `(cols[c] as PackedInt32Array).append(p.y)`. In this engine the `as` makes a copy, so the append is lost and `cols` stays empty; tried by itself: `as`-append gives `[]`, `plain[1].append(7)` gives `[7]`. The walk back then never leaves its first cell, and every cell counts as lost (185379 at seed 4001). **For the same reason its red with `plant=ledge` proves nothing: same number, same cell.** Repair: `cols[c].append(p.y)`. **Shown with a repaired scratch copy** (`-- --seeds 2 --kinds none`): PASS, 351243 cells, a way back from each; with `plant=ledge` red by 32 cells, as it should be. **The full list with the repaired copy: 14 of 14 kinds PASS, 22.6 million cells, a way back from each, 847 s. The dungeons are sound; only line 37 needs the repair.**
- **test_valley_site_dungeon_mount SM14 is the load, not the branch.** Alone on the box, in turn: this branch 38 and 39 ms, trial-s4b b0ed0215 44 and 37 ms, all four green. The red (823 ms) came with two jobs beside it.

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_halls | PASS | 298 | 1.8 |  |
| test_barrow_keeps_him | PASS | 458 | 2.5 |  |
| test_dungeon_puzzles_integrated | **FAIL** (exit 1) | 2 | 0.2 |  |
| test_dungeon_puzzles_integrated:plant=machine | red, as the plant must be | 2 | 0.2 |  |
| test_esc_takes_the_top | PASS | 194 | 4.5 |  |
| test_flagon_door | PASS | 111 | 4.4 |  |
| test_item_loop | PASS | 30 | 1.6 |  |
| test_items_valley_live | PASS | 101 | 2.9 |  |
| test_valley_site_dungeon_mount | **FAIL** (exit 1) | 165 | 3.1 |  |
| test_vault_hero | PASS | 39 | 3.8 |  |
| test_vault_journey | PASS | 249 | 4.9 |  |
| test_way_back | **FAIL** (exit 1) | 756 | 2.0 |  |
| test_way_back:--seeds,2,--kinds,none,plant=ledge | red, as the plant must be | 46 | 1.7 |  |
| test_ws5c_one_purse | PASS | 78 | 2.5 |  |
| test_ws8b_valley_barrow | PASS | 100 | 2.7 |  |

```
test_dungeon_puzzles_integrated
  [FAIL] Vault unlock emits deterministic Chronicle Discovery Record & 4-item relic treasure ledger :: pence=900
test_dungeon_puzzles_integrated:plant=machine
  [FAIL] All 47 captions of the five locks are in words :: ["Turns outer rune drum CW (+3): outer->MOON(x)."]
  [FAIL] Vault unlock emits deterministic Chronicle Discovery Record & 4-item relic treasure ledger :: pence=900
test_valley_site_dungeon_mount
  [FAIL] SM14 the level behind the stair was built ahead of him; going down took 823 ms on the main thread
test_way_back
  [FAIL] WB1 the barrow: 8 built, 1381657 cells, a way back from each -- NOT: seed 4001 level 0: 185379 cells without a way back, one at (573, 40, 576); walk clean true
  [FAIL] WB2 barrow: 7 built, 1901541 cells, a way back from each -- NOT: seed 8919 level 0: 116476 cells without a way back, one at (283, 24, 51); walk clean true
  [FAIL] WB2 catacomb: 7 built, 1787817 cells, a way back from each -- NOT: seed 8919 level 0: 152841 cells without a way back, one at (301, 24, 50); walk clean true
  [FAIL] WB2 cave: 7 built, 1576644 cells, a way back from each -- NOT: seed 8919 level 0: 73231 cells without a way back, one at (641, 36, 33); walk clean true
  [FAIL] WB2 delve_hold: 7 built, 1644331 cells, a way back from each -- NOT: seed 8919 level 0: 155451 cells without a way back, one at (302, 24, 54); walk clean true
  [FAIL] WB2 flooded_depth: 7 built, 1560614 cells, a way back from each -- NOT: seed 8919 level 0: 121879 cells without a way back, one at (364, 26, 141); walk clean true
  [FAIL] WB2 lair: 7 built, 1041709 cells, a way back from each -- NOT: seed 8919 level 0: 79054 cells without a way back, one at (167, 42, 68); walk clean true
  [FAIL] WB2 lava_depth: 7 built, 1484487 cells, a way back from each -- NOT: seed 8919 level 0: 140842 cells without a way back, one at (836, 26, 143); walk clean true
  [FAIL] WB2 mine: 7 built, 1341277 cells, a way back from each -- NOT: seed 8919 level 0: 165705 cells without a way back, one at (532, 24, 52); walk clean true
  [FAIL] WB2 ruin_hideout: 7 built, 2310873 cells, a way back from each -- NOT: seed 8919 level 0: 160676 cells without a way back, one at (512, 24, 50); walk clean true
  [FAIL] WB2 sewer: 7 built, 1402087 cells, a way back from each -- NOT: seed 8919 level 0: 114493 cells without a way back, one at (105, 24, 50); walk clean true
  [FAIL] WB2 spire: 21 built, 2172845 cells, a way back from each -- NOT: seed 8919 level 0: 103971 cells without a way back, one at (595, 24, 58); walk clean true
  [FAIL] WB2 sunken_temple: 7 built, 1553496 cells, a way back from each -- NOT: seed 8919 level 0: 163444 cells without a way back, one at (311, 24, 71); walk clean true
  [FAIL] WB2 warren: 7 built, 1483164 cells, a way back from each -- NOT: seed 8919 level 0: 91602 cells without a way back, one at (616, 24, 62); walk clean true
test_way_back:--seeds,2,--kinds,none,plant=ledge
  [FAIL] WB1 the barrow: 2 built, 351243 cells, a way back from each -- NOT: seed 4001 level 0: 185379 cells without a way back, one at (573, 40, 576); walk clean true
```

## On 924cbb6b (GT3 asked for these), GT4
test_item_loop PASS 34 s, test_flagon_door PASS 129 s, test_esc_takes_the_top PASS 210 s, test_items_valley_live PASS 111 s; SCRIPT ERROR 0. test_vault_hero, test_ws5c_one_purse and test_region_safety were not run: GT3 has them.
