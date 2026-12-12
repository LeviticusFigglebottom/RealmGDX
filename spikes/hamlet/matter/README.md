# game/matter — local MatterSim region (M2)

Owner: magic/matter agent. Everything here is plain GDScript on top of the native `MatterSim` (gdx). No
scene files, autoloads or project settings are touched; the integrator wires it in (see "Wiring").

## Pieces

| File | Class | What it is |
|---|---|---|
| `matter_registry.gd` | `MatterRegistry` | Materials from data: `data/base_materials.json` (21 base rows, palette map, debris, custom shades, fluid colours) + `data/magic/materials.json` (+ `requested_base_links`) + `data/crafting/materials.json` + monster materials. `load_all()`, `props(n)`, `id_of(n)`, `has(n)`, `define_into(sim, pal, vol)`, `palette_map(pal, ids)`, `warnings`. |
| `matter_region.gd` | `MatterRegion` | One live region: `create_from_volume(world, pal, origin, size)` (copies a box out of the world volume) or `create_from_local(vol, pal, reg)`; `write_back(world)`, `deactivate()`. Coordinates: `world_to_cell / cell_of / cell_to_world` (slice.gd vpos convention). Attributed ops: `begin_act(actor, act) -> slot`, `paint / paint_box / add_heat / discharge(slot, ...)`. Stepping: `step(delta)` (30 Hz accumulator) / `step_once()`, threaded in native. Remesh: `pump_remesh(near, voxel_cb, fluid_cb)` time-budgeted (`remesh_ms` 8, `fluid_ms` 5, nearest first) or `take_remesh(near)` (`take_dirty_chunks_budget(remesh_budget)`). Focus: `set_focus_points([p...], r)` — N points (one per player). Queries: `material_at, blame_at, sample_world, scan, count_box, hot_spots, settle_unsupported, timing_stats`. |
| `blame_table.gd` | `BlameTable` | SIM_CONTRACT §10.3: blame slot (1..254) -> {actor, act, event, tick, generation}; census from `blame_histogram`, eviction remaps to 255 (lost), `pin`, `encode/decode`, `encode_delta/apply_delta` (BUBL non-contract data). |
| `matter_actors.gd` | `MatterActors` | Bodies are not cells (MAGIC Q2): bodies sample the sim and get the same rules (soak conductance, flood loss, arc jump at L>=141 over <=0.25 m, body->ground relay, heat/burning, soak pins at boiling). Every harm carries `attribution_for()` (agent, act, instruments, DamageShare). `damage_sink` lets vitals take over hp. Signals `harmed`, `status_changed`, `arc`. |
| `matter_deeds.gd` | `MatterDeeds` | §10.1 Deed dictionaries (kind, kind_name, subkind, agent, targets, instruments, place, magnitude, witnesses, trace, attribution, slot, bubble_seq, tick) -> `sink` (chronicle). Events (FireStarted, FireOut) -> `event_sink`. `watch_harm(actors)` turns harm into Wound / Kill / Death. |
| `matter_watch.gd` | `MatterWatch` | Turns sim state into world facts, bounded work per tick: `watch_opening` (door/route: opened when a person-sized gap exists -> `route_opened`, Vandalism), `watch_footprint` (BuildingDamaged per 25 %), fires (`fire_started/fire_out`, `detect_fire` -> Arson once per act). |
| `fire_response.gd` | `FireResponse` | Owner decision 8. API for minds: `throw_water(actor, at, litres)`, `wet_area(actor, c, r)`, `fires()`, `nearest_fire(p)`, `add_water_source(p)`. Minimal default brain (`default_brain`): after `response_delay_s`, Bold (>=50) or `fire_warden` fetch water and throw it, others flee; writes `intents[actor] = {kind, target}`. Extinguish deed to whoever threw most near a fire that went out. |
| `matter_view.gd` | `MatterView` | VFX: voxel chunks (voxel.gdshader / voxel_glow), liquid + gas meshes (`shaders/matter_*.gdshader`), fire OmniLights tuned from `LightPool.LOOK[FIRE]`, embers, arcs, bolt motes and flashes. `bind(region)`, `watch_actors`, `watch_magic`, `update(eye, dt)`. |

## Native change (gdx, MatterSim)
- `blame` byte per cell, parallel to `cause` (§10.3). Ops stamp `op_blame` (`set_op_blame`); every propagation
  rule copies it (move/swap, ignition from the hottest blamed neighbour, flame/smoke/steam spawn, corrosion,
  absorb/wick, charge flood/jump). `get_blame`, `blame_histogram(from,to)`, `remap_blame(from,to)`.
- Focus set: `set_focus_points(points, r)` / `get_focus_points()`; `set_focus()` clears it (reference behaviour).
- Gates after the change: run_matter 226/226, run_ours 239/239 (bit-exact). game/bin DLL rebuilt.

## Wiring (for the integrator)
1. On entering a slice: `reg = MatterRegistry.new().load_all()`; `region.create_from_volume(world, pal, box_origin, box_size)`; `MatterView.bind(region)` and hide the world chunks under the box.
2. Per sim tick (30 Hz): `region.step_once()`, `actors.step(dt)`, `watch.step()`, `fire.step(dt)`, `magic.tick(dt)`; per frame `view.update(cam, dt)`.
3. `actors.register(id, pos, {traits})` for every body in the box; `set_position` each tick; `damage_sink` -> vitals.
4. `deeds.sink = chronicle.submit_deed`, `deeds.event_sink = chronicle.submit_event`, `deeds.slot = PlayerSlots.slot_of(...)`.
5. `region.set_focus_points(player positions)` each tick.
6. Minds: call `FireResponse.throw_water/wet_area`; set `default_brain = false` when minds drive villagers.
7. Leaving: `region.write_back(world)` (powder/liquid kept per contract), `deactivate()`.

## Requests (not mine to change)
- Move `matter/data/base_materials.json` into `data/` (CONFIG_SCHEMA owner); add `verdigris`, `tarnish` (dropped links, see `warnings`).
- MatterSim state serialisation API (cells + blame) for BUBL snapshots.
- CottageBuilder: export door/opening anchors (tests find the door bay by scanning planks).
- `cast` executor registration on the command bus (RigActor -> `MagicSystem.execute`).

## Tests (headless)
`godot --headless --path game --script res://matter/tests/<x>.gd`
- `test_attribution.gd` — blame through every rule, BlameTable, focus set (19/19).
- `test_perf.gd [-- light|heavy]` — per-tick numbers; writes `tests/results/perf_*.json`.
- `capture_fire.gd` (windowed, `--fixed-fps 30`) — renders the door burn to `tests/results/fire_*.png`.
