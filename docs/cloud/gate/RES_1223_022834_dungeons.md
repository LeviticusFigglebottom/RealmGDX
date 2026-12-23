# Result 1223_022834_dungeons (final)
- branch: claude/prod-vault-heap @ 7275c47b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 7 pass, 1 red; SCRIPT ERROR 0; leaks at exit: 244 objects in 1 runs, 491 objects in 1 runs

- The shipped caches were baked first: the dungeon's file and the manifest differ from the committed ones, the other 14 files are the same. test_leaving_asks is from 021807 (the lead), run here on the newer commit.

test_vault_way_up, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== test_vault_way_up ===
Dungeon: loaded from cache
Dungeon: generated in 640 ms, sky baked in 301 ms, meshed in 8058 ms (col=110 backface=110)
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
     beside the hole at cell (312, 48, 349), on the floor true
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (340, 12, 350), life 100 of 100 before
  [PASS] VW2 he walks up over the fallen floor, sword and shield, fp view: 3.1 m, now at cell (313, 48, 366)
     beside the hole at cell (312, 48, 349), on the floor true
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (340, 12, 350), life 100 of 100 before
  [PASS] VW2 he walks up over the fallen floor, great axe, tp view: 3.1 m, now at cell (313, 48, 366)
  [PASS] VW3 past the heap west into the chapel's channel: 3.8 m, now at cell (305, 8, 351)
  [PASS] VW3 past the heap east again: 3.4 m, now at cell (360, 8, 349)
  [told] VW4 up the servants' stair and through the secret door: no way in the voxels, cell (360, 8, 351), doors []
  [told] VW5 through the smugglers' door and the hatch: not there after 60 s, at cell (363, 13, 356), way point 10 of 245 (367, 8, 354), cell (363, 13, 356), doors []
SUMMARY test_vault_way_up: 6 passed, 0 failed
```

test_vault_way_up_plant_heap, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== test_vault_way_up ===
Dungeon: loaded from cache
Dungeon: generated in 3 ms, sky baked in 280 ms, meshed in 9462 ms (col=110 backface=110)
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
     beside the hole at cell (312, 48, 349), on the floor true
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (340, 8, 349), life 100 of 100 before
  [FAIL] VW2 walking up again, sword and shield: no way of 4-cell rises from cell (340, 8, 349)
     beside the hole at cell (312, 48, 349), on the floor true
  [PASS] VW1 through B2's floor he comes to stand in the drains, cell (340, 8, 349), life 100 of 100 before
  [FAIL] VW2 walking up again, great axe: no way of 4-cell rises from cell (340, 8, 349)
  [PASS] VW3 past the heap west into the chapel's channel: 3.5 m, now at cell (305, 8, 351)
  [PASS] VW3 past the heap east again: 3.2 m, now at cell (356, 8, 351)
SUMMARY test_vault_way_up: 4 passed, 2 failed
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_leaving_asks | PASS | 254 | 4.4 |  |
| test_vault_fight | PASS | 68 | 3.9 |  |
| test_vault_hero | PASS | 56 | 3.9 |  |
| test_vault_interior_cut | PASS | 42 | 3.8 |  |
| test_vault_journey | PASS | 303 | 4.8 |  |
| test_vault_way_up | PASS | 136 | 3.8 |  |
| test_vault_way_up:plant=heap | red, as the plant must be | 63 | 3.9 |  |
| test_ws8_vault_hud | PASS | 60 | 3.8 |  |

```
test_vault_way_up:plant=heap
  [FAIL] VW2 walking up again, sword and shield: no way of 4-cell rises from cell (340, 8, 349)
  [FAIL] VW2 walking up again, great axe: no way of 4-cell rises from cell (340, 8, 349)
```
