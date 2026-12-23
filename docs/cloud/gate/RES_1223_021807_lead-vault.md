# Result 1223_021807_lead-vault (final)
- branch: claude/prod-vault-heap @ 5e92fbd2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 4 pass, 3 red; SCRIPT ERROR 0; leaks at exit: none

- **Replaced by 7275c47b, see RES_1223_022834_dungeons.** What stands below is 5e92fbd2.
- The shipped caches were removed and baked anew first (15 files, 89 s of baking): **the dungeon's file differs from the committed one**, `dungeon_b2986078674efe0dea24994b.bin`, with it the manifest; field, terrain and the 12 craft files are byte for byte the same. The suites below walk the new Vault.
- **VW2 is red on this commit, twice (sword and shield in first person, great axe in third person), always at the same spot.** He climbs the first rise (12 to 16, at z 355) and stops before the second (16 to 20, at z 360): body at (342.0, 16.01, 355.5), on the floor, on a wall, its hit the Voxels body at (342.05, 20.0, 360.0), normal (0, 0.14, -0.99). The tread between is z 355 to 359, 5 cells; the body's radius is 4.5 cells, so he stands on its first half cell. The wait is counted in physics frames, not in time: a busy box does not explain it.
- VW1 is green, and the way itself is found by the test in the voxels (47 points, rises of 4).
- `plant=heap` is red, as it must be ("no way of 4-cell rises from cell (340, 8, 349)").
- **Why he sticks at VW2: his head, not the riser.** Measured where he stands (scratch script, repo untouched): lifting the body by 1 cell is free, by 2, 3 or 4 it hits the Voxels body at cell **(345, 42, 355)**. That is the edge of what still hangs over the drain, x from 345 and z up to 354 (open there only up to cell 40 or 41; right beside it up to 88). With his feet at 16 his crown is at 42. `RigActor._step_up` gives up at the first lift that hits something ("head hits something: no room to step"), and to pass the riser (4) it needs the lift of 4. Raised by 4 the way forward itself is free and lands on the higher tread. So: carve that corner of the ceiling some 5 cells higher (x 345 to 347, z to 354), or lay the way up further from it (his radius is 4.5 cells; he climbs at x 342). A test's `_room` asks for 26 open cells at each tread, not for the lift.
- **VW3 west is red too** (past the heap into the chapel's channel): he stands at (340, 12, 350) for 40 s, way point 24 of 60, (338, 8, 349). Without the heap (plant) he walks it, so the heap is in the way there. VW3 east is green. Told only: VW4 "no way in the voxels", VW5 he sticks at (363, 13, 356), way point 10 of 245.

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_save_released_formats | PASS | 75 | 1.6 |  |
| test_vault_fight | PASS | 64 | 4.0 |  |
| test_vault_hero | PASS | 76 | 3.8 |  |
| test_vault_interior_cut | PASS | 51 | 3.9 |  |
| test_vault_journey | killed for memory | 97 | 4.3 |  |
| test_vault_way_up | **FAIL** (exit 1) | 394 | 4.0 |  |
| test_vault_way_up:plant=heap | red, as the plant must be | 69 | 3.9 |  |

```
test_vault_way_up
  [FAIL] VW2 he walks up over the fallen floor, sword and shield, fp view: 2.9 m, now at cell (342, 16, 355) -- NOT: not there after 40 s, at cell (342, 16, 355), way point 8 of 47 (342, 16, 358)
  [FAIL] VW2 he walks up over the fallen floor, great axe, tp view: 2.9 m, now at cell (342, 16, 355) -- NOT: not there after 40 s, at cell (342, 16, 355), way point 8 of 47 (342, 16, 358)
  [FAIL] VW3 past the heap west into the chapel's channel: 3.8 m, now at cell (340, 12, 350) -- NOT: not there after 40 s, at cell (340, 12, 350), way point 24 of 60 (338, 8, 349)
test_vault_way_up:plant=heap
  [FAIL] VW2 walking up again, sword and shield: no way of 4-cell rises from cell (340, 8, 349)
  [FAIL] VW2 walking up again, great axe: no way of 4-cell rises from cell (340, 8, 349)
```
