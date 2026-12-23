# Result 1223_021807_lead-vault (part, 02:28 UTC)
- branch: claude/prod-vault-heap @ 5e92fbd2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 1 red; SCRIPT ERROR 0; leaks at exit: none

- The shipped caches were removed and baked anew first (15 files, 89 s of baking): **the dungeon's file differs from the committed one**, `dungeon_b2986078674efe0dea24994b.bin`, with it the manifest; field, terrain and the 12 craft files are byte for byte the same. The suites below walk the new Vault.
- **VW2 is red on this commit, twice (sword and shield in first person, great axe in third person), always at the same spot.** He climbs the first rise (12 to 16, at z 355) and stops before the second (16 to 20, at z 360): body at (342.0, 16.01, 355.5), on the floor, on a wall, its hit the Voxels body at (342.05, 20.0, 360.0), normal (0, 0.14, -0.99). The tread between is z 355 to 359, 5 cells; the body's radius is 4.5 cells, so he stands on its first half cell. The wait is counted in physics frames, not in time: a busy box does not explain it.
- VW1 is green, and the way itself is found by the test in the voxels (47 points, rises of 4).
- `plant=heap` is red, as it must be ("no way of 4-cell rises from cell (340, 8, 349)").

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_save_released_formats | PASS | 75 | 1.6 |  |
| test_vault_hero | PASS | 76 | 3.8 |  |
| test_vault_way_up:plant=heap | red, as the plant must be | 69 | 3.9 |  |

```
test_vault_way_up:plant=heap
  [FAIL] VW2 walking up again, sword and shield: no way of 4-cell rises from cell (340, 8, 349)
  [FAIL] VW2 walking up again, great axe: no way of 4-cell rises from cell (340, 8, 349)
```

To come: test_leaving_asks, test_vault_fight, test_vault_interior_cut, test_vault_journey, test_vault_way_up, test_ws8_vault_hud
