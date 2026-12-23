# Result 1223_041742_dungeons (final, 04:33 UTC, by GT3; 3 of 3)
- branch: claude/prod-vault-stairs @ 2f8e59a1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_vault_way_up | **red** | 121 | 3.9 |
| test_vault_hero | PASS | 42 | 3.8 |
| test_vault_interior_cut | PASS | 36 | 3.4 |

test_vault_way_up:
```
[FAIL] VW6 the servants' stair: 21 treads down to 8, the highest 5 cells, least headroom 33, levels [108, 103, 98, 93, 88, 83, 78, 73, 68, 63, 58, 53, 48, 43, 38, 33, 28, 23, 18, 13, 8]
[FAIL] VW6 the cellar's stair: 8 treads down to 8, the highest 5 cells, least headroom 30, levels [43, 38, 33, 28, 23, 18, 13, 8]
```

## Notes
- **These three runs measured the OLD Vault.** The log says "Dungeon: loaded from cache": the shipped copy still matches, because its name is made of the plan's content and the data, not of the building script (dungeon.gd:815, shipped_cache.gd:36). So VW6 sees the old treads of 5 cells, and the two greens say nothing about the new stairs. The same would happen to a player until the cache is baked again.
- All three run again now with REALM_NO_SHIPPED_CACHE=1, which builds the level itself; the answer follows here.

## Built fresh (REALM_NO_SHIPPED_CACHE=1)
- **test_vault_way_up: 8 of 8 green.** Servants' stair 26 treads, cellar's stair 9, none higher than 4 cells. test_vault_hero and test_vault_interior_cut follow.
- Not counted by the test, but open: VW4 (up the servants' stair and through the secret door) "no way in the voxels", VW5 (smugglers' door and hatch) "not there after 60 s, way point 10 of 253". With the old stairs both lines say the same.
```
Dungeon: generated in 6294 ms, sky baked in 211 ms, meshed in 5826 ms (col=110 backface=110)
     beside the hole at cell (312, 48, 349), on the floor true
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (340, 12, 350), life 100 of 100 before
  [PASS] VW2 he walks up over the fallen floor, sword and shield, fp view: 3.1 m, now at cell (313, 48, 366)
     beside the hole at cell (312, 48, 349), on the floor true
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
- **Final: test_vault_hero (42 s) and test_vault_interior_cut (40 s) green on the freshly built level too.**
