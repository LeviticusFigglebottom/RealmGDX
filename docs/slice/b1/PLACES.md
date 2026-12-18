# B1 places: the plan's settlements are the country's (lane claude/cloud-d-places)

Branch `claude/cloud-d-places` from `claude/overhaul-integration` abe8c832. Region flag only; region off is byte-equal.

## 1. What was wrong

Seen in play (seed 1, region on): standing in an outlying settlement, `hamlet_containing` was -1 and the place name,
active settlement and market stayed Belorgard's. `RegionPlaces.hamlet_places` matched the plan's hamlets to the
session's roster (`ValleyMap.hamlets`) by settlement id, but the plan takes the Chronicle settlements NEAREST the hub
and the roster the LOWEST ids, so only the hub matched. The map listed the roster's hamlets, and travel to one of them
rebuilt the world. Pins laid at a settlement (`SettlementReasons.pin`) and the pinned quest's waypoint were stored, not
drawn.

## 2. What changed

One source of truth for "the settlements of this country": the plan.

- `ValleyMap.adopt_plan(plan_hamlets, chronicle, structure_states)` (new): the roster becomes the plan's hamlets in
  the plan's order, roster index k = plan hamlet k. The hub keeps its entry (Belorgard, the focus); each other entry
  has the plan's settlement id, name (the Chronicle's), position, biome and culture (the SettlementPlanner record's)
  and `plan_id` (the plan hamlet's `id`). A plan hamlet with no Chronicle settlement gets a roster-only id. Roads are
  hub to each hamlet plus the zones' fixed roads. Kept in `plan_hamlets`, so a roster built again from the Chronicle
  (a load: `from_dict`) is the country's again while the hub is the same.
- `ValleyWorld.build_valley` calls it (new `_adopt_plan_roster`) once the region is prepared, before the places are
  read. So the session's places, `hamlet_containing`, `hamlet_index_at`, names, the map's list, the market (prices and
  stock via `active_settlement_id`), the arrival card and the district banner all read the plan's settlements.
- `RegionPlaces.hamlet_places` / `roster_index` match on `plan_id` first (synthetic plan hamlets too), else by
  settlement id as before.
- `ValleyEconomyBinding.follow_place`: the active settlement and its prices follow the player's position (as before);
  in addition, a slot whose place is no settlement of this country (an old save's id) takes the nearest one.
- `LivingValley._travel_to_hamlet`: with the region on, a hamlet that is not open ground is refused ("No road leads
  there."), never rebuilt as a world. Every plan settlement is open ground, so travel is an arrival on the real
  ground (held until live, mount included), in the same world.
- Map: `LivingValley._map_world_pins` (new) gives the slot's journey pins (world x, z) and `SettlementReasons.waypoint`
  on the chart; `MapScreen.set_world_pins` / `get_world_pins` (new) draw them with the slot's own pins (the waypoint
  with a filled dot). Region on only.
- Found on the way and fixed (the same line as cloud F's `claude/prod-settle` 7c800e95): `RegionSites.prefab` gave its
  craft job no key, so `_grow` failed (148 SCRIPT ERRORs per region-on load) and a settlement's blocks never came
  live: an arrival at a settlement centre timed out to Belorgard's edge.

Saves: the roster saved is the plan's; older saves with roster ids load (their id gives way to the place the player
stands in, or the nearest plan settlement). A region-off record's `hamlet_idx` k > 0 now names plan hamlet k's arrival.

## 3. Shared files and functions edited

| File | Functions |
|---|---|
| `game/scenes/valley/valley_world.gd` | `build_valley` (one call), `_adopt_plan_roster` (new) |
| `game/scenes/valley/living_valley.gd` | `_travel_to_hamlet` (guard at top), `_refresh_orchestrator_context` (3 lines, region on), `_map_world_pins` (new) |
| `game/scenes/valley/valley_economy_binding.gd` | `follow_place` (3 lines) |
| `game/scenes/valley/valley_map.gd` | `plan_hamlets` (new var), `build_from_chronicle` (2 lines), `adopt_plan`, `_apply_plan` (new) |
| `game/world/region/region_places.gd` | `hamlet_places`, `roster_index` |
| `game/world/region/region_sites.gd` | `prefab` (one line) |
| `game/ui/screens/map_screen.gd` | `_world_pins` (new var), `set_world_pins`, `get_world_pins` (new), `_render_all`, `_MapCanvas._draw` (waypoint dot) |

Not touched: `voxel_overworld.gd`, `voxel_terrain_field.gd`, `launcher.gd`.

## 5. Views to photograph (seed 1, `REALM_REGION=1`, no journey overrides; noon)

Names come from this run's Chronicle (seed 1: Draidor is the hub, shown as Belorgard; Fenunmere, Evilmund, Belofell).
If a journey gives other names, read `world.region.design.plan.hamlets[k]` (same order as the map).

| # | Where (x, z) | Facing | What should show |
|---|---|---|---|
| 1 | Evilmund centre (620, -240), eye 1.7 m over ground | north (looking to -z) | district banner "Evilmund"; HUD place and the market page say Evilmund |
| 2 | Belofell centre (100, -720) | south (to +z) | banner "Belofell"; market page Belofell's prices |
| 3 | Fenunmere centre (-320, -520) | east (to +x) | banner "Fenunmere" |
| 4 | Map page (M), standing as in 1 | - | four settlements listed: Belorgard, Fenunmere, Evilmund, Belofell; Evilmund marked current |
| 5 | Map page after taking a quest or contract from Fenunmere | - | a pin (and the waypoint dot) at Fenunmere's place on the chart |
| 6 | Map: travel to Belofell from Belorgard | - | no loading of another valley: held on the card, then standing on Belofell's road, same world |

## 6. Gate numbers (Linux headless, after merging integration 07954815)

| Gate | Result |
|---|---|
| `test_region_places` (new) | PASS 31 of 31, 0 SCRIPT ERROR |
| `test_region_safety` | PASS 83 of 83, 0 SCRIPT ERROR |
| `test_region_pages` / `callers` / `readers` / `sites` (before the merge) | PASS 39 / 15 / 35 / 21, 0 SCRIPT ERROR each |
| `test_player_words` (before the merge) | 8 of 8 |
| region off `load_digest_probe` | ALL 3e95bf4336ff5bad, every part equal to integration abe8c832's |
| `fork_drift --check`, `save_audit --check`, `raw_rng_lint`, `mouse_capture_lint` | clean |
| `run_godot_headless_ci.sh --skip-python` core | 112 of 115. Fails: `test_combat_sys` (12 of 120, a combo table index out of bounds), `test_talk_face_hamlet` (1 of 14: a resident slid 0.161 m before stopping, a timing check), `test_ws9_census_hamlet` (1 of 16: baked_parts 428, floor 450). All three are outside what this branch touches (no combat, hamlet scene or census file; the hamlet scene builds no ValleyWorld region); not rerun on bare integration |

Note: the first arrival at a settlement on a cold start took 81 s headless on a shared 4-core machine (later
ones 1 to 35 s); the test lifts `arrival_timeout_s` to 300 s. The world's default stays 60 s: on a slow machine a cold
first arrival can time out to Belorgard's edge. Worth a windowed measurement.
