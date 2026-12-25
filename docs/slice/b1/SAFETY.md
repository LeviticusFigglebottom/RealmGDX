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
ground. While that very ground is still being built it waits on, however slow the machine: `RegionPager.ground_work` counts
what of it has been finished (parts of its page, its blocks' jobs and steps, the houses and steps of a site it lies in). It
is moved only when a build there broke off twice (`failed`), or when that count has stood still for `arrival_timeout_s`
(60 s): to live ground if that is nearest, else it waits once more at the nearest place that can still be built (within
160 m), and if that does not come either it goes to the nearest live ground wherever it is. The card says that the land is
still being laid; who was moved is told where he stands and why (`arrival_moved`, ui/arrival_card.gd). Gates: W5, W5b, W5c.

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

## 8. 2026-12-17, safety2: on the real plan world

Branch `claude/cloud-d-safety2`, started on `claude/cloud-d-plan` 6e5d692b, merged up to the plan tip e4f9847e (plan,
callers, readers, integration with shipped caches, pads). Items 1 to 4 of the brief are all done, so there is no
separate safe point: the branch tip is the commit to merge (see "Gates" below).

### 8.1 The merge's faults, repaired

- **One option, two meanings.** This lane passed a list of hamlets as `opts.region_plan`; `RegionDesign.plan_for`
  takes that option for a whole plan, so the design was built from a dictionary with nothing but `hamlets` in it and
  the run printed errors without end. `ValleyWorld._region_hamlet_places` no longer reads the option at all: the
  hamlets come from `region.design.plan`, the plan the design was really built from (from the journey's Chronicle,
  or the seed). No new option name was needed.
- **Hamlets by settlement id only** (cloud C's review note). `RegionPlaces.hamlet_places` used to fall back to the
  plan hamlet's own index in the session roster when its settlement was not there, which named a plan hamlet after an
  unrelated roster hamlet (and a synthetic one, id 0, too). Now it matches by `settlement_id` and leaves unmatched and
  synthetic plan hamlets out. With no roster at all (a world built without a session) the plan is its own roster
  (`idx` = plan index). New `RegionPlaces.roster_index`, `RegionPlaces.containing`.
- **Corrected arrivals stayed off the map.** The plan world's open pages reach 1280 m, past the unseen wall at
  `world_bounds` (1072 m), so `arrive` corrected a place 3 km out to x = 1278, where `out_of_world` said "left valley
  basin" and the net threw the body back. `ground_can_be_at` now also requires `world_bounds`, and `nearest_ground` /
  `nearest_live_ground` clamp into it.
- **The callers test** asked for `road_splines["vale_highroad"]`, a road of the spike; it now walks the plan's east
  highroad (`RegionDesign.highroad_from("gate_east")`). Every check is the same check on that road.

What the real plan world means for hamlets (`test_region_safety` R2 prints it): with the valley's own Chronicle (seed
42) the roster is the four lowest settlement ids and the plan picks the four settlements nearest the hub, and the two
share only the hub. So today, in the real game, **no outlying roster hamlet is a place in the country**: travel to any
of them rebuilds the world exactly as with the region off. That is right by the format (match by id, never by order);
the cure is for `ValleyMap.build_from_chronicle` (or the session) to take its roster from `plan.inputs.settlement_ids`,
or for the plan to be made from the roster's ids. Neither file is this lane's: **decision for the lead.**

### 8.2 Checks replaced (not weakened)

| Old check (spike: one open page east) | Now (plan world: 24 open pages round Belorgard) |
|---|---|
| W2/W5 "back home the country lets go" waited for `blocks_live == 0` from Belorgard's west edge | No place in Belorgard is out of reach of every page now. Home is Belorgard's middle; the test waits until the blocks at the three target places (all 512 m or more from home, beyond `unload_m`) are let go and their pages' fields are still built; the second rider target moved from (400, -150) to (-600, -150) for that |
| W3 "corrected to x < 768" | corrected to the edge of the playable country: ground there, none 4 m further out |
| W3 "north of Belorgard's closed side lands on Belorgard (z = -254)" | north is open now: lands straight south on the playable edge |
| W5 "set down at x < 256" (Belorgard) | set down on live ground that is not where it was bound (the nearest live block may be on a page) |
| W6 three made-up hamlets, one on a closed page | the plan's own hamlets, every one a place; an index that is no hamlet of the country is not one; an old record of such an index keeps the spawn |
| R2 travel to roster hamlet 1 | first: a roster hamlet is a place exactly when the plan has its settlement (1 of 4 here); then the travel itself with roster hamlet 1 given plan hamlet 1's settlement, as a roster built from `plan.inputs.settlement_ids` would be |
| W2 the horse ends within 1 m of its place | unchanged, but the rider now lets go of the reins when his horse is set down (the test pushed him on until all three bodies were down, so the horse's end point hung on timing) |

### 8.3 The loading card on a long hold

`game/ui/arrival_card.gd` (preloaded, no class_name), made once per Living Valley by
`ValleyEconomyBinding.after_world_ready`. It listens to the world's `arrival_held` / `arrival_released`, keeps a clock
per held body, and raises its own `LoadingVeil` (the perf lane's card: "The Way Ahead", a line saying the country is
still being laid down, the nearest hamlet's name above) once any **local** player's hold has lasted 0.4 s; it is
lowered on that player's `arrival_released`, or when the world ends the hold without a signal (another arrival set
him down, a rebuild). It follows a new world by itself. Remote players' holds never raise it. Local = the host's
`player_actor`, plus any body in `local_player_bodies()` should the host grow one.

Split-screen limit: the card is one full-screen layer, so while one local player waits it covers every view. A
per-view card needs one veil per viewport; nothing in the game has split viewports yet. While the card is up it
swallows input (the veil's own rule); a hold ends 60 s after the last work on its ground (`arrival_timeout_s`).

Measured (R1, headless 4-core box, others' tests running): the card came up 441 ms into a 2941 ms hold and was gone
on release. Gate: `res://ui/tests/test_arrival_card.gd` (timing logic and the signal wiring, 16 checks).

### 8.4 Waking inside the barrow

`ValleyEconomyBinding.restore_into_dungeon` is now **true**: a player who saved inside the barrow wakes there.

Why `test_ws8b_valley_barrow` L3 broke: nothing in the restore is inexact. A probe snapshotting the faction every
frame after Continue found it byte-exact at the restore and through the first ticks (sim time 0.016 s), then changed
at the AI's first 10 Hz step: skeletons and goblins sense the player standing among them, wake and stalk. L1/L2
had frozen the barrow (`hold_t = 1e9` on every occupant, runtime only, not saved), so the saved faction had never
reacted to the player in its halls; restored with the clock running, it does. Woken at the hamlet the barrow never
ticks, which is all the old "byte-exact after settling" was proving. So L3 now compares the faction as Continue
restored it, before its first tick (sim_time 0), checks the slot's record, checks that the player wakes inside at
his saved place (under 1 mm), then lets the barrow run 7 frames and checks it runs with the slot's record unchanged.
No change to the bestiary or the save format; the dungeon's generated bytes are untouched (`test_shipped_cache`).

Old saves: a schema 1 record made in the barrow migrates to the same place in the barrow at x = 8192 and now loads
there (safety R4/O4); with the switch off the old behaviour (wake at the hamlet) is still there and still tested.

### 8.5 Prices and the active settlement follow the position (region on)

`ValleyWorld.hamlet_containing(pos)`: Belorgard's hub anywhere on Belorgard's page (the hub's plan `radius_m` is
nominal), another hamlet inside its plan pad, else -1 (also in a dungeon, and with the region off).
`ValleyEconomyBinding.follow_place({slot: pos})`, every binding tick (0.25 s): per slot, the hamlet that holds the
position, else the last one, is written to `session.slot_locations[slot]` (the per-player place the session already
keeps). The host's own slot also moves `session.active_settlement_id` and calls `session.sync_all()` (the market's
prices, as travel does). Arrival digests are not popped (only travel shows them). Several local players: each slot's
place follows its own body; `active_settlement_id` and the market are one per session (`ValleySurfaces.market`), so
they follow the host's local slot only, which is what the API allows. `LivingValley._hamlet_idx` is not moved.
Region off: `follow_place` returns at once and nothing is read or written (safety O5).

### 8.6 Shared-file edits (this section)

| File | Function | Why |
|---|---|---|
| `scenes/valley/valley_world.gd` | `_region_hamlet_places` | hamlets from the design's plan, not `opts.region_plan` |
| | `ground_can_be_at`, `nearest_ground`, `nearest_live_ground` | corrected arrivals stay inside `world_bounds` |
| | new `hamlet_containing` | the hamlet whose ground holds a position |
| `scenes/valley/valley_economy_binding.gd` | `restore_into_dungeon` (on), `apply_restored` (one message, its doc) | wake inside the barrow |
| | `after_world_ready` (one line), `_process` (two lines), new `follow_place`, one preload const | the card; hamlet by position |
| `world/region/region_places.gd` | `hamlet_places`; new `roster_index`, `containing` | match by settlement id only |
| new `ui/arrival_card.gd`, `ui/tests/test_arrival_card.gd` | | the card |
| tests | `test_region_safety`, `test_region_callers`, `test_ws8b_valley_barrow` L3 | as above |

Not touched: `living_valley.gd`, `region_pager.gd`, `fall_net.gd`, `valley_economy_save.gd`, `voxel_overworld.gd`,
`voxel_terrain_field.gd`, `region_design.gd`, `region_page_field.gd`, `gdx/`, `loading_veil.gd`.

### 8.7 Gates (headless, 4-core cloud box, tree merged with plan e4f9847e, re-imported, native rebuilt)

| Gate | Result |
|---|---|
| `world/region/tests/test_region_safety` | 83/83 (was 65/72 on the merged base) |
| `world/region/tests/test_region_callers` | 15/15 (stopped on a script error on the merged base) |
| `test_region_pages` / `test_region_sweep` / `test_region_valley_build` / `test_region_plan` | PASS 39 ok / PASS 10 ok / PASS 8 ok / 71/71 |
| `test_region_sites` / `test_region_readers` (came with the merge) | PASS 18 ok / 35/35 |
| `ui/tests/test_arrival_card` | 16/16 |
| `scenes/valley/tests/test_ws8b_valley_barrow` | 7/7 |
| `test_valley_spell_barrow`, `test_ws8_valley_dungeon_combat` | 6/6, 6/6 |
| `world/dungeons/tests/` `test_ws8b_barrow_save`, `test_ws8b_ranged_spells`, `test_ws8b_species_hooks`, `test_ws8c_barrow_fire_save`, `test_ws8c_lurk_lock`, `test_ws8_dungeon_occupants` | 11/11, 8/8, 10/10, 11/11, 6/6, 11/11 |
| `tests/prod_perf/test_shipped_cache`; `tools/ci/shipped_cache_check.sh` | 4/4; PASS (rebaked bytes equal the shipped ones: the dungeon's bytes do not change) |
| `tools/perf/tests/test_draw_call_count` | **28/29**: "every MultiMesh of the valley has a box (17 without)" fails. The same check fails the same way on the bases 6e5d692b and e4f9847e without this lane's changes; not this lane's, not looked into |
| `tools/perf/load_digest_probe.gd`, region off, `REALM_NO_FIELD_CACHE=1`, against e4f9847e | all 11 lines identical, `tree` and `ALL` included |
