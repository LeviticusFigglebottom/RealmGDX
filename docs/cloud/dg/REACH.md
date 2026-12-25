# DG: what is there (ways part, step 1)

Read from the code at `ad69750d3`. "As it stands" = can be used without changing it.

## Digging and building
| Thing | Where | Verdict |
|---|---|---|
| `DigMine` | `game/gather/dig_mine.gd:165` `strike_voxel`, `:314` `excavate_voxel`; `BLOCK_DEFS` `:32`, `TOOL_DEFS` `:115` | Works on one `VoxelVolume` of its own voxel ids. Callers: `game/gather/sg_session.gd`, `game/ui/models/camp_gather_model.gd` and tests; none in the walked valley. It builds collision twice for each broken voxel on the caller's thread and only returns vertex counts. The tables (hardness, tool power, drops, noise) are usable; the edit and remesh path is not. |
| `LandPlan` | `game/world/land_plan/land_plan.gd` | A generator of field prefabs. Only its test and a capture tool call it. No ground editing. |
| Quarry card | `game/scenes/valley/n/valley_land.gd:1593` `_dig`, choices `:1266`, data `data/ai/land.json` | Live: a pick (`kit.quarry_pick`, `game/items/data/items.json:73`), 45 min a shift, a shared stock. Takes no ground away. The pick is the tool the ways read. |
| `VOXD` | `docs/SIM_CONTRACT.md:1455`, `:1496` | A chunk format on paper. In code only the siege test simulation writes it (`game/combat/siege/voxel_breach_sim.gd:1460`). Nothing in the valley's save uses it. |
| Ground field | `game/world/grammar/voxel_terrain_field.gd:340` `cell_h`, `:358` `height_at`, `:456` `collision_heights` | One height a column of 0.25 m. A tunnel or an overhang cannot be held in it. |
| Its mesh | `voxel_terrain_mesher.gd:198` `build_tile`; `voxel_overworld.gd:159` `_build_terrain`, `:236` `_mesh_terrain` | Tiles meshed on a worker group at boot, cached to disk. No path to remesh one tile in play. |
| Country pages | `region_pager.gd:625` `_page_task`, `:817` `_block_task`, `:743` `_run_steps` | Fields and blocks on workers, set down in budgeted steps. The pattern to copy. |
| Ground asked | `valley_world.gd:646` `ground_y_at`, `:1640` `query_water_y` | The one place each. Edits must answer here. |

## How a cottage burns
`ValleySpellCaster` wakes a `ValleyMatterSite` near a spell (`valley_spell_caster.gd:346` `add_site`, signal `site_added` `:35`): the building and a 3 m yard as one `MatterRegion` of 1/16 m cells (`valley_matter_site.gd:17`, `:50`). The yard's top row is grass, and grass is the material `foliage`: it lights at 230 degrees and carries fuel (`game/matter/data/base_materials.json:19`), so fire does travel over the yard. Bared dirt has no fuel (`:15`). Fire never leaves its region: one house does not light the next. Residents fetch water (`valley_fire_crew.gd`). `MatterRegion.paint_box` (`game/matter/matter_region.gd:196`) can clear cells.

## The ways
| Way | What is there | Exact place |
|---|---|---|
| Cell | A real pen, not a card: a 3.8 m timber cage behind the road watch's checkpoint, in the open, on ordinary ground. Its walls are a prop (`lockup`), its floor is the terrain, so digging here belongs to `ValleyEarth`. The body is put back in the middle when it strays 1.6 m. | `valley_law_life.gd:67` (place), `:424` `_place_in_cell`, `:466` (put back; the comment says "escaping is a follow-up"), `:514` `_pen` |
| Serving | 4 to 48 h of the game clock, an hour at a time or slept out. Goods and wares are held, but items in the ledger (a pick, a sword) stay with him. Nobody can break out today. | `valley_law.gd:59`, `:972` `start_sentence`, `:1015` `release`; card `valley_law_life.gd:219` |
| Siege | The town has no wall. The one palisade is the besiegers' own, 14 runs of 2.25 m, 9 m before their camp. The assault is a real fight of 5 against 5; held gives a day's relief, lost a breach. | `valley_siege_props.gd:42` (runs), `valley_siege.gd:561` `_assault`, `:585` `_on_assault_closed`; numbers `data/combat/walked_siege.json` |
| Dungeon | A level is one `VoxelVolume` at 1/16 m, made on a worker; blockers are boxes cleared from it, then the touched collision chunks are rebuilt on the main thread. A cave-in can be such a box, and never on the way to anything. | `valley_site_dungeons.gd:97` `prepare`, `:987` `sync_blockers`, `:1021` `_rebuild_chunks`; saves `site_dungeon_progress` |
| Fire | See above: a trench cut into the woken site's cells is a real firebreak. | `valley_matter_site.gd:50` `build` |
| Water | One level for Belorgard's river and millpond, asked by column; swimming, boats and horses all ask it. Water does not flow. | `valley_world.gd:1640`; `game/surfaces/swim_controller.gd:158` |
| Graves | No burial in the valley. Words and kinds exist: deed kinds `Dig`, `Desecrate` (a crime), `Consecrate`, event `Burial`; a churchyard structure outside Belorgard only. | `game/people/people_enums.gd:7`, `game/people/deed_judge.gd:17`, `game/world/structures/m5_structure_builder.gd:1871` |
| Hoards | Chests in dungeons and at some wild places. No cellar in Belorgard, nothing buried. A thing left off the body already has a store that saves. | `valley_site_dungeons.gd` `reward:` points; `game/crafting/item_ledger.gd:544` `ensure_away`, `:736` `move_goods` |

## Where the ways hook in
The interact key asks every provider in `valley_life.gd` `register_all` (above ground), and `site_dungeon_interact` below it (`living_valley.gd:2806`). The ways are one provider, `earth_ways`, and one point kind below ground. No change to the three interact functions.
