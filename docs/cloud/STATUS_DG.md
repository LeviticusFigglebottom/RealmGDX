# STATUS DG: digging, building, a homestead that becomes a hamlet

Linux headless only; any render is `llvmpipe / NOT GPU-verified`. How the parts fit: `docs/cloud/dg/CONTRACT.md` on `claude/cloud-dg-base`.

## Now
All on `claude/one` ad69750d3. **Nothing is READY yet.** `chronicle/` not changed by digging or building.

| Part | Branch | Commit | State | Gates so far | What the PC must look at |
|---|---|---|---|---|---|
| digging, with building joined | `claude/cloud-dg-earth` | c44521654 | WIP; digs in the walked valley by keys | `test_earth_ground` 19/19 (before the join); `test_dg_earth_e2e` 25 of 32 on its first full run, since repaired, running again | the seam between dug and whole ground; ore and passages in the dark; spade and pick in both views; the stroke; dust |
| building | `claude/cloud-dg-build` | af8771820 | its session's work is done; last changes not run | `test_works_unit` 35/35; `test_dg_works_e2e` 34/34 on slightly older code; `test_m6_integrated` 19896/19896 | the ghost, fire light, the door leaf |
| hamlet | `claude/cloud-dg-hamlet` | see branch | WIP | - | - |
| ways it matters, `docs/cloud/dg/REACH.md` | `claude/cloud-dg-ways` | see branch | WIP: the cell first | - | - |

**What a player can do on the joined branch:** buy a pick or a spade of the foreman at the old quarry, take it in hand with `[` (pad LB + L3), dig cell by cell with Attack, put earth back with Block. Roads, water, buildings and the story's places are refused in words; a farmer's field or the town's ground is a deed. The hole is saved.

**Measured:** ten thousand ragged cells are 6,943 bytes in the save, written in 8 ms. A dug plot is meshed on a worker in about 10 ms, a first opening in some hundred. The swap on the main thread took 13 ms at worst on a crowded box; the likely cause is removed, not yet measured again.

**Changed for others:** Belorgard's ground collision is 128 height-map pieces of 129 x 65 nodes instead of one of 1025 x 1025 (as the country's blocks are), so that a hole changes one small piece. `ValleyWorld.ground_y_at` answers with the dug ground; `natural_y_at` is the ground as made. 133 input actions.

**Seen, not touched (N, W):** the building part reports by reading that `ValleyLand._give` ignores negative amounts, so eating one's own goods and feeding the pen from one's own grain cost nothing. Not proved by a run.

## Log
- **2026-12-23 06:30 UTC:** digging and building joined. The dungeons lane's note on the mine's cave-in and the oubliette is read and given to the ways part.
- **2026-12-23 05:50 UTC:** first session started. The walked ground is a height table (0.25 m cells) with height-map collision. It cannot hold a tunnel, and `DigMine` works on a `VoxelVolume` that no walked place uses. So digging gets its own layer of edited cells over that ground, on the same grid.
