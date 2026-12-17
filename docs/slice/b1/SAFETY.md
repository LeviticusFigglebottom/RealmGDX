# B1 safety: nobody falls out of the world, old saves load

Branch `claude/cloud-d-safety`, on top of `claude/cloud-d-paging`. This is item 2 of PAGING.md section 6. Gate:
`godot --headless --path game --script res://world/region/tests/test_region_safety.gd` (72 checks, two to four minutes).

## 1. The hold

`ValleyWorld.arrive(body, world_pos)` is the one way a body is set down. `teleport_player` is a call to it.

| Arrival | How it reaches `arrive` |
|---|---|
| Teleport, the barrow's door (both ways), dismount | `ValleyWorld.teleport_player` |
| Load, Continue, quick load | `ValleyEconomyBinding.apply_restored` asks `ValleyWorld.restore_place`, then calls `arrive` |
| Travel to a hamlet in the open country | `LivingValley._travel_to_hamlet` calls `arrive` (no rebuild) |
| The net's rescue | `FallNet.place` is `ValleyWorld._rescue_place` when the region is on |
| Anything that writes `global_position` itself (the Flagon's door, a rider put back in the saddle on load, tools) | `ValleyWorld._physics_process` finds a player over open country whose block is not live and calls `arrive` where it stands, instead of letting the net throw it back |

There is no respawn after death in the valley today: a downed hero gets up where he fell.

With the region on, `arrive` does this:

1. A place that is not a number, or outside Belorgard and every open page, is **corrected** to the nearest point that is
   (2 m in from the edge). The line goes to `arrival_log` and the console.
2. A dungeon position, a place on Belorgard, or a block that is wholly in (`RegionPager.collision_live`: floor and
   trees) sets the body down at once.
3. Otherwise the body is **held** at the place, at its own height or 5 cm over the design's ground, whichever is higher.
   `RegionPager.ground_y` answers from the design before the page's field exists.

While held:
- a `RigActor` hangs on `RigActor.carrier` (the hook the horse uses), so its `_move` does not run: no gravity, no input,
  no push out of the fence box it stands in. A rider's hold pins the horse instead (its physics step is switched off)
  and the rider stays in the saddle. A plain body is put back every physics frame;
- the net does not check the body (`is_held`), so "in country that is not loaded" never throws it back;
- the place is a focus point (`_region_focus_points`), so the page's field is started and kept, and it is a priority
  point (`RegionPager.priority_fn`): the block under it is taken before every other, and may start as a third job
  when two are in flight;
- writing the body's position again is a new arrival at that position.

`ValleyWorld._physics_process` sets the body down when the block is live, at its own height or 5 cm over the live
ground. If that has not happened in `arrival_timeout_s` (60 s), the body goes to the nearest live ground: a live block,
or Belorgard's edge. That is logged too.

Signals `arrival_held(body, at)` and `arrival_released(body, at, corrected)` are there for a HUD. Nothing is shown yet.

With the region off `arrive` is the old teleport, line for line, and none of the rest runs.

Measured headless on the 4-core cloud box: a hold lasted 4.5 to 5.6 s when the page's field had to be built first and
0.1 to 0.3 s when only the block was missing.

## 2. Focus points

The pager streams round every player's camera **and** every player's body, and every held place. Two bodies that share
one camera, or a camera far from its body, are both served. The overworld's own detail switching still uses cameras only,
so Belorgard with the region off does not change.

## 3. Dungeon slots

`ValleyWorld.DUNGEON_WORLD_OFFSET` is (8192, 0, 0). Each dungeon has a 512 m slot along z: `dungeon_origin(slot)` is
(8192, 0, 512 slot), and slot 0 is the Hollowbone Barrow. `ValleyWorld.in_dungeon(pos)` (static) is true for
x >= 7936 and is the only test; `dungeon_slot_at(pos)` names the slot. The three x tests were all in `valley_world.gd`
(`out_of_world`, `_physics_process`, `query_water_y`); no other file had one.

**Precision.** At x = 1400 a 32-bit float steps by 0.12 mm. From 8192 up it steps by 0.98 mm, and the barrow's west half
(x under 8192) by 0.49 mm. Physics held in the tests (standing, walking, the barrow's fights). What nobody has looked at
is the picture: each drawn thing can sit up to about 1 mm off as the camera moves, which is one or two pixels on a
first-person weapon. If that shows, the constant is one line, and 2048 (0.24 mm) clears the mountain ring at 1536 as
well. Shaders that hash world x (`voxel.gdshader` seep columns, `water.gdshader` ripples and foam cells) keep working:
their cells are 62 mm or more.

**Belorgard with the region off.** `tools/perf/load_digest_probe.gd` headless with `REALM_NO_FIELD_CACHE=1`: every line
equals the base branch's but `tree` (and `ALL`, which contains it). One line of the tree differs, the origin of
`ValleySmallDungeon`: (8192, 0, 0) for (1400, 0, 0). With the constant put back to 1400 the run gives the base's `tree`
and `ALL` too.

## 4. Saves

The per-slot player record (`ValleyEconomySave`, chunk `TRVL`) is schema 2 (`PLAYER_SCHEMA_VERSION`):

| Field | Meaning |
|---|---|
| `pos_mm` | world position, whole millimetres. The truth of where the player is |
| `frame` | `"valley"`: the valley of hamlet `hamlet_idx` (region off). `"country"`: the paged country's one frame |
| `hamlet_idx` | region off: which valley. Region on: the hamlet nearest `pos_mm`, for readers that want one |
| `in_dungeon` | region off: the scene's flag, as before. Region on: `in_dungeon(pos)` |

**Migration.** `PlayerAdapter.from_dict` passes every record through `migrate_player_slot`. A schema 1 record with
x >= 1360 m gets x + 6792 m (in millimetres, so it stays exact) and `in_dungeon = true`; every schema 1 record gets
`frame = "valley"`. A schema 2 record comes back unchanged.

**Where a record puts its player** (`ValleyWorld.restore_place`):

| Record | Region off | Region on |
|---|---|---|
| in the dungeon | arrival spawn, as before. With `restore_into_dungeon`: the same place in the dungeon, through the door | the same |
| `valley`, same hamlet as the scene | its position (as before) | - |
| `valley`, hub | - | its position (Belorgard does not move) |
| `valley`, another hamlet | arrival spawn (as before) | that hamlet's place if it is on an open page, else arrival spawn |
| `country` | its position if the scene is the hub and the position is on Belorgard, else arrival spawn | its position |

## 5. Hamlets are places

With the region on the world is always built as the hub (`built_hamlet_idx = 0`), whatever index is passed.
`hamlet_places` is one `{idx, settlement_id, pos, radius_m}` per hamlet, from `opts.region_plan`, or
`region.design.plan` if the design has one, or else the session roster's own `pos_m`. `RegionPlaces` maps the plan's
hamlets to roster indices by settlement id, then by order.

- `hamlet_index_at(pos)`: the hamlet a position is in or nearest to. Region off, or in a dungeon: the built index.
- `hamlet_in_country(idx)`, `hamlet_arrival(idx)`: whether going there is an arrival, and where to stand.
- `LivingValley._travel_to_hamlet` arrives instead of rebuilding when `hamlet_in_country` says so. `_hamlet_idx` then
  means "the hamlet the player is at".

## 6. Decisions

- The hold uses `RigActor.carrier` rather than a new flag in `RigActor`: no edit to the rig, and `_move` already steps aside for it.
- Release waits for the whole block (floor and tree boxes), not the floor alone, so nobody is set down inside a trunk.
- A place with no ground is corrected, not refused: every caller ends with its body on ground.
- The timeout sends the body to live ground rather than waiting for ever; 60 s is ten times the slowest hold measured.
- A body written straight into unloaded country is held where it is, so paths that do not call `arrive` are still safe.
- Bodies are focus points as well as cameras; only for the pager.
- A held arrival may start one block job beyond the pager's two.
- The dungeon is at x = 8192 as PAGING.md says; see the precision note.
- The record's schema went to 2 with its own constant; the shared section stays at 1.
- **A record made in the barrow still wakes the player at the hamlet.** That is what a load has always done (the old
  code never restored a position saved in the dungeon), and `test_ws8b_valley_barrow` L3 needs it: put back inside,
  the player wakes the barrow's faction and its restored state is no longer byte-exact. The record itself is migrated
  to the same dungeon-local place, and `ValleyEconomyBinding.restore_into_dungeon = true` sets the player down there
  (the gate proves both). Turning it on is a design call.
- With the region on the world is built as the hub whatever hamlet is asked for.
- A horse left standing in the country is not held on load. She cannot fall (she walks on `ground_y_at`), but she may
  stand up to a cell off the live ground until she first moves.

## 7. Shared-file edits

| File | Where | Why |
|---|---|---|
| `scenes/valley/valley_world.gd` | constants | dungeon origin 8192, slot size, the schema 1 origin |
| | `build_valley` | drops holds; region on builds the hub; fills `hamlet_places`; gives the pager its focus and priority functions |
| | `_setup_collision_and_fallnet` | the net's rescue goes through `arrive` (region on) |
| | `teleport_player` | calls `arrive` |
| | `out_of_world`, `query_water_y` | `in_dungeon(pos)` instead of the x test |
| | `_physics_process` | ticks holds; skips held bodies; holds a body found over ground that is not live |
| | new | `arrive`, `is_held`, `held_points`, `ground_live_at`, `ground_can_be_at`, `nearest_ground`, `nearest_live_ground`, `in_dungeon`, `dungeon_origin`, `dungeon_slot_at`, `hamlet_index_at`, `hamlet_in_country`, `hamlet_arrival`, `restore_place`, `_region_focus_points`, the hold's helpers, two inner classes, two signals |
| `scenes/valley/living_valley.gd` | `action_toggle_dungeon` | a `restoring` argument: no toast, no autosave when a load goes through the door |
| | `_travel_to_hamlet` | arrives instead of rebuilding when the hamlet is in the open country |
| `world/region/region_pager.gd` | `_want_blocks` | a block under a priority point goes first, and may be a third job |
| | new | `priority_fn`, `is_open`, `block_at`, `collision_live`, `nearest_open`, `nearest_live`, `_nearest_in` |
| `actors/player/fall_net.gd` | `_respawn` | optional `place` callable sets the rescued body down |
| `scenes/valley/valley_economy_binding.gd` | `capture_player_slot`, `apply_restored` | the record's frame and hamlet; the load goes through `restore_place` and `arrive` |
| `scenes/valley/valley_economy_save.gd` | `make_player_slot`, `validate_player_slot`, `PlayerAdapter.from_dict`, new `migrate_player_slot` | schema 2 and the migration |
| `docs/SAVES.md` | the `valley_economy_save.gd` row | names schema 2 |

Not touched: `region_design.gd`, `region_page_field.gd`, the C++ kernel, `voxel_overworld.gd`, `voxel_terrain_field.gd`,
`launcher.gd`, `game/rig/`, `game/mounts/`.
