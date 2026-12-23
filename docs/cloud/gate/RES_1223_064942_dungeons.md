# Result 1223_064942_dungeons (final, 07:01 UTC, by GT3; 4 of 4)
- branch: claude/prod-vault-stairs @ 6c0a96c8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_vault_way_up | PASS | 121 | 4.2 |
| test_shipped_cache | PASS | 40 | 2.2 |
| test_dungeon_puzzles_integrated | **red** | 4 | 0.2 |
| test_shipped_cache_fresh | PASS | 135 | 3.4 |

test_dungeon_puzzles_integrated:
```
[FAIL] Correct first flagstone advances harmonic progress (1/4) with explicit G-33 visual glyph cue
[FAIL] Wrong acoustic flagstone resets sequence to 0/4, emits warning rumble & G-33 visual reset cue :: { "ok": true, "slot_id": 0, "stone_id": "MID_CHIME", "matched": false, "reset_triggered": true, "visual_glyph": "◇ II", "visual_cue": "◇ II rings out of turn; the stones fall silent and the order starts again.", "sfx_cue": "spell_earth_cast", "progress_index": 0, "reset_count": 1, "solved": false, "newly_solved": false }
```

## Notes
- **Good for the batch: nothing red that the base does not have.** test_dungeon_puzzles_integrated has the same two red rows on 6578bc119 (45 passed, 2 failed on both).
- **test_vault_way_up 8 of 8 from the shipped cache itself** ("Dungeon: loaded from cache"): the inn baked again carries the new stairs (26 and 9 treads, none over 4 cells). VW4 and VW5 stay "told", as before. test_shipped_cache_fresh green.
- No test has "undercroft" in its name on this commit; test_vault_way_up is the one that walks it.
- op_lint 0 open operators; lambda_lint ok; theme_lint check 0 T01, 0 T02 (baseline 13048); theme_lint branches 0.
```
Dungeon: loaded from cache
Dungeon: generated in 416 ms, sky baked in 210 ms, meshed in 5527 ms (col=110 backface=110)
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (340, 12, 350), life 100 of 100 before
  [PASS] VW2 he walks up over the fallen floor, sword and shield, fp view: 3.1 m, now at cell (313, 48, 366)
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (340, 12, 350), life 100 of 100 before
  [PASS] VW2 he walks up over the fallen floor, great axe, tp view: 3.1 m, now at cell (313, 48, 366)
  [PASS] VW3 past the heap west into the chapel's channel: 3.8 m, now at cell (305, 8, 351)
  [PASS] VW3 past the heap east again: 3.4 m, now at cell (360, 8, 349)
  [told] VW4 up the servants' stair and through the secret door: no way in the voxels, cell (360, 8, 351), doors []
  [told] VW5 through the smugglers' door and the hatch: not there after 60 s, at cell (363, 13, 356), way point 10 of 253 (367, 8, 354), cell (363, 13, 356), doors []
  [PASS] VW6 the servants' stair: 26 treads down to 8, the highest 4 cells, least headroom 33, levels [108, 104, 100, 96, 92, 88, 84, 80, 76, 72, 68, 64, 60, 56, 52, 48, 44, 40, 36, 32, 28, 24, 20, 16, 12, 8]
  [PASS] VW6 the cellar's stair: 9 treads down to 8, the highest 4 cells, least headroom 31, levels [40, 36, 32, 28, 24, 20, 16, 12, 8]
  [told] how the cellar's stair is stepped into behind the bar, floors from z 530: [[530, [48]], [528, [48]], [526, [48]], [524, [48]], [522, [48]], [520, [48, 8]], [518, [48, 8]], [516, [48, 8]], [514, [48, 8]], [512, [48, 8]], [510, [48, 8]], [508, [48, 8]], [506, [48, 8]], [504, [44]], [502, [44]]]
SUMMARY test_vault_way_up: 8 passed, 0 failed
```
