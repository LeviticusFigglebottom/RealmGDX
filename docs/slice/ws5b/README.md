# WS5b: follow-ups to WS5 deeds

Lane `ws5b`, branch `claude/cloud-ws5b`. It starts from integration `92344e6` (ws4 clock, ws5 deeds, ws8 dungeon) plus
ws7 economy, and later merged integration `633f181` (ws1, ws6, ws7).

It covers the PC lead's WS5 follow-ups:
- (a) the burnt granary in the live town mesh;
- (b) Belorgard's people and the quest loop in the save, plus the Council and Crime pages;
- (c) the watch walking to a wanted player;
- the lead's 06:25 additions: the Market's 1 cp sell rounding, and a town-cell API that ws6b can call.

## What was built

| Piece | File | What it does |
|---|---|---|
| Town-cell patch | `game/world/grammar/craft_cell_patch.gd` (`CraftCellPatch`) | Changes one building of the merged town chunk without re-uploading the chunk. The town mesh has 6.8 M vertices; the granary alone is 672,786 indices. **Drawing:** the building's index range in the chunk mesh and in the valley-wide glow mesh is made degenerate in place (`RenderingServer.mesh_surface_update_index_region`). A replacement is drawn by its own `MeshInstance3D`, `CraftSite_<id>`. **Collision:** the town collides one body per building (`CraftCollision_64_<site>`), and only that body is rebuilt. **Threads:** the work runs on workers (grow from the craft cache, the caller's `volume_fn`, mesh, collision); the main thread only swaps. Calls: `replace_site`, `hide_site`, `restore_site`, then `poll()` / `finish()`. |
| Granary | `game/scenes/valley/valley_granary_mesh.gd` (`ValleyGranaryMesh`) | Reads the session's structure state. A burnt or scorched granary gets the WS5 recipe, `FireDamagePass` on the granary prefab (`ValleyDeeds.granary_voxels()` does the same). It runs on the deed (`apply_deed_voxel_update`) and at build/load, so Continue shows the burnt granary at once. |
| Saves | `game/scenes/valley/valley_people_save.gd` (`ValleyPeopleSave`) | Three adapters on the GameSession subsystem protocol (ws7's pattern), each in the shared section 255 (details below). A typed codec keeps the data exact over canonical JSON: StringName, float bits, vectors, packed and typed arrays, int-keyed dictionaries, and script objects such as `DialogueMemory`. No `var_to_bytes` / `store_var`. |
| Watch pursuit | `game/scenes/valley/valley_watch_pursuit.gd` (`ValleyWatchPursuit`) | The guard named by the slot's warrant (`ValleyDeeds.arrest_goal`) is held off his schedule through ws6's `ValleyResidents.external_hold`, which is already in integration. He walks to the player along the valley's `TownNav` at 2.1 m/s and stops at 1.7 m. The presenter's existing 3 m check opens the arrest card. When the warrant closes, the hold is released and he walks back to his schedule. |
| Market price | `market_screen.gd`, `valley_economy_binding.gd` | The valley's goods rows carry `sell_cp = ValleySurfaces.sell_price(good)`, and the Market page shows that as the sell price. The 75 % formula is still used when the host gives no `sell_cp`. |

The three save adapters:
- `CRIM`: the people.
  - Belorgard's PersonStore, with every table: persons, memories/info, rumours, relations, events, the watch's warrants and goals, the inbox and the journal.
  - The DialogueService memories and the BarkDirector cooldowns.
  - The slot → Person map and the deed log.
  - The Crime page's `CcSession`.
- `NOTB`: the notice board's proclamations and what it has seen, and the M5 `SituationDensityDirector` with its beat engine (its own `to_save_dict`).
- `ECON`: the Council page's `M8Session`.

How saves are staged and applied:
- Each adapter stages what it read.
- `ValleySession.load_valley` applies the staged state once the Chronicle is committed.
- `ensure_hub_models` applies the Council and Crime state when it builds those models.

## For ws6b (cottage double draw): the exact call
ws6b's `ValleySiteDraw` (branch `claude/cloud-ws6b` @ 2f8b9ee) already looks for `res://world/grammar/craft_cell_patch.gd`. With this branch merged, it should use the patch instead of its triangle cut.

**On `site_added(site)`:**
```gdscript
var p := CraftCellPatch.hide_site(world.overworld, site.site_id, true, true)   # hide the drawn cottage, keep its collision
# then each frame: p.poll() until it returns true (p.error == "" on success); or p.finish() to block
```

**On `site_removed(site)`:**
```gdscript
CraftCellPatch.restore_site(world.overworld, site.site_id)                      # the prefab drawn again
```

How it behaves:
- **Which sites.** `site_id` is the site plan id (for example `cottage_nw`). `CraftCellPatch.site_index(ow, id) >= 0` says whether that site is in a patchable chunk; today that is the town chunk, `TOWN_KEY` 64.
- **Hide.** Hiding does not re-merge anything. The cottage's triangles are made degenerate in the chunk and glow index buffers (a few hundred KB written), so there is no hitch.
- **Collision while hidden.** With `keep_collision = true`, the building's own body stays. With `false`, it is removed.
- **Order.** Patches of one overworld are applied in order. A hide issued while the granary is being patched waits for it.
- **State.** `CraftCellPatch.site_state(ow, id)` returns `"prefab" | "replaced" | "hidden" | "absent"`.
- **Building a new damaged version.** To draw a changed cottage instead of hiding it: `CraftCellPatch.replace_site(ow, id, func(vol: VoxelVolume, meta: Dictionary) -> void: ...)`. It edits the prefab volume on a worker thread.

ws6b's header comment says CraftCellPatch "re-merges the chunk on worker threads". It now edits index regions instead; the API is the same.

## Decisions (one line each)
- The chunk is not re-merged: committing a 6.8 M-vertex mesh again costs hundreds of milliseconds on the main thread in the render queue flush (seen headless as 400 to 750 ms frames), so the old building's indices are made degenerate in place and the new one is drawn as a separate mesh (one extra draw call per changed building).
- The town collides per building (`CraftCellPatch.add_site_bodies`, one line in `_build_dressing`): a concave shape's BVH is built on the main thread when its body enters the tree (measured 280 to 350 ms for the whole town, a few ms for one building).
- Only the town chunk keeps its prefab surfaces in memory (`CraftCellPatch.index`, `keep_cells = [TOWN_KEY]`); the rest of the valley's prefab meshes are freed after the build as before.
- The granary's damage state is the session's (`FireDamagePass.state_for(granary_burned, granary_condition)`): burnt after the arson, scorched after the relief grain, and the same at a load.
- The replacement granary mesh comes from the native `VoxelVolume.build_mesh` on the worker (no main-thread readback).
- The granary's biome materials are read on the main thread before the worker starts (M4BiomeData's profile cache is guarded only on `cloud-valley-crash`).
- The people are saved as every script variable of PersonStore, DialogueService and BarkDirector except their data tables (`quirk_reg`, `activities`), the store pointers and Callables, so the next-day consequence continues exactly as if never saved.
- Saves reuse registered tags with a shared section each (`CRIM`, `NOTB`, `ECON`; mixed scope): no new chunk tag, no envelope change.
- A save without these sections (older saves) behaves as before: the people restart from that day.
- The pursuing guard walks at 2.1 m/s (a guard on an errand, not a run) and repaths at most once a second when the player has moved 1.5 m.
- Pursuit runs from `ValleyDeedsPresenter.tick` (lane file), not from the residents' tick: no edit to `valley_residents.gd`.
- The arrest card opens only at 3 m, as before. After the card closes with the warrant still out (resist, no coin), the guard stays at speaking distance.
- The Market shows the stall's own `sell_price`. Before, the page took 75 % of the already-rounded slate price; that differed from what the stall paid in 19 of 88 good × price cases.
- The ws6 cottage double draw is not done here (moved to ws6b); the API above is what it calls.

## Edits to shared files (by function)
- `game/world/grammar/voxel_overworld.gd`:
  - new `var dress`;
  - `_build_dressing`: one line `dress = CraftCellPatch.index(...)` after the site loop, and one `if CraftCellPatch.add_site_bodies(dress, key0): continue` in the collision loop.
  - overhaul-world changes `_build_flora` and the water functions only, so there is no overlap.
- `game/scenes/valley/valley_world.gd` (no branch changes it):
  - new `var granary_mesh` and `func _granary_mesh()`;
  - `build_valley`: `granary_mesh = null` and `_granary_mesh().update(self, true)` after the nav footprints;
  - `apply_deed_voxel_update`: `chunks_rebuilt = _granary_mesh().update(self)`;
  - `_process`: `granary_mesh.poll()`;
  - `_exit_tree`: `granary_mesh.cancel()` (a patch in flight leaves nothing behind).
- `game/scenes/valley/valley_session.gd`:
  - `_register_session_subsystems`: `ValleyPeopleSave.register(self)`;
  - `load_valley`: `ValleyPeopleSave.begin_load(self)` at the start, and `apply_staged(self)` after ws7's `apply_staged`;
  - `ensure_hub_models`: `ValleyPeopleSave.apply_hub(self)` after building `hub_m8` and after building `hub_cc`.
- `game/scenes/valley/valley_deeds_presenter.gd` (ws5 lane file): `var pursuit`; `bind` sets its slot; `tick` calls `pursuit.tick(dt, dl, _residents(), pos)`.
- `game/scenes/valley/valley_economy_binding.gd` `market_state`: adds `"sell_cp"` to each goods row.
- `game/ui/screens/market_screen.gd`:
  - `_rebuild_goods_rows` keeps `sell_cp`;
  - `_rebuild_sell_entries` uses the new `_sell_price_for_good`.
- `docs/SAVES.md`: one mapping row (`valley_people_save.gd`, ENVELOPE). The valley envelope row now lists `CRIM` and `NOTB`.
- `tools/ci/run_godot_headless_ci.ps1`: core rows `test_ws5b_granary_mesh`, `test_ws5b_people_save`, `test_ws5b_watch_pursuit`, `test_ws5b_market_price`. The merge with integration kept all rows (WS5, WS6, WS7).
- Not edited:
  - `living_valley.gd`;
  - `valley_residents.gd` (ws6's `external_hold` is used as merged);
  - `docs/FORK_DRIFT.md`.

## Gates (Linux headless, Godot 4.8-beta5, cloud toolchain .so)
Each gate: `godot --headless --path game --script <res path>`.

### test_ws5b_granary_mesh.gd: 19/19 PASS

The numbers below are from the first full run. The core-list run measured a 30.4 ms worst frame and a 1.1 ms slice.
- Built with visuals (headless keeps mesh arrays): town chunk 6,825,700 vertices and 200,762 collision triangles.
- The recorded index range of the granary equals the chunk mesh's own indices (672,786 at offset 1,154,328).
- CONTROL: a deed update with no deed, and a day later, leaves the chunk mesh and collision byte-identical.
- ARSON:
  - mesh digest changed (672,786 indices degenerate, 1 replacement mesh);
  - collision 200,762 → 199,632 triangles;
  - the granary's voxel hash equals `ValleyDeeds.granary_voxels()` for "burnt" (`afff0335…`).
- Main-thread cost:
  - longest main-thread slice 1.24 ms;
  - starting the patch on the deed frame 0.03 ms;
  - the patch lands in about 0.8 s;
  - worst whole frame while patching 55 ms, against 165 ms for the control's worst frame on this shared 4-core box (load average about 20).
- NEXT DAY: unchanged.
- RELIEF: the "scorched" recipe; longest main-thread slice 1.36 ms.
- HIDE / restore (ws6b's API) of `cottage_nw`: exact round trip.
- LOAD: a new ValleyWorld built on the scorched session has the same collision hash and voxel hash at once.
- Peak RSS about 3.2 GB.

### test_ws5b_people_save.gd: 17/17 PASS
- Through `save_valley`, then a fresh `ValleySession` booted and `load_valley`.
- The save carries CRIM, NOTB and ECON. People capture takes 22.8 ms and is 125,196 chars.
- Byte-exact after the load:
  - the people's canonical text and `state_hash`;
  - the warrant;
  - the board's proclamations;
  - the M5 director's `state_hash`;
  - the Council's `persistent_state_hash`;
  - the Crime page's `state_hash`.
- A second save made with the warrant out (Warden Lyra Fenwick) restores it.
- NEXT DAY after the load, Marta Quillfeather says: "Only yesterday Wendel told me you burned the tithe granary…" (source: Old Wendel Marsh). The line, the warrant and the people hash are identical to the run that never saved.
- CONTROL (people restarted from that day, the old behaviour): no line and no warrant.

### test_ws5b_watch_pursuit.gd: 14/14 PASS
- Run in the real LivingValley.
- UNWANTED: no guard is held.
- After the granary card's arson, Captain Torwald Reed takes the warrant (10 in-game hours).
- From d = 25.0 m he walks 25.5 m along TownNav in 11.9 s (bound 31.4 s) and stops at 2.34 m; the arrest card opens.
- After "go quietly" the warrant closes and the hold is released.
- 0 errors, 0 orphans.

### test_ws5b_market_price.gd: 3/3 PASS
- 8 goods × 11 price levels.
- The shown sell price equals `ValleySurfaces.sell_price`, and every sale pays exactly the shown price.
- The old formula would have differed in 19 of 88 cases.

### Other gates
| Gate | Result |
|---|---|
| `bash tools/ci/data_tools_ci.sh` | 54/55. The only failure is the expected `fork_drift doc check` staleness (not committed, per the lead). `save_audit --check` OK: 372 entry points mapped. |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0, 65 passed. `road_vignettes` FAIL is report-only and pre-existing (static road layout). |
| `python -I -B tools/input_lint/input_lint.py --strict-raw` | 0 raw-key matches |
| `raw_rng_lint.py check` | 0 errors |
| `bash tools/ci/run_godot_headless_ci.sh -q` (core list) | see "Core list run" below |

### Core list run
`bash tools/ci/run_godot_headless_ci.sh -q` on `47e3207` (integration 633f181 merged): all 45 entries ran (6 lint/Python + 39 Godot suites).
- 44 passed. Among them:
  - test_step0_core 508/508;
  - test_release_readiness 24/24;
  - test_journey_continuity 18/18;
  - test_release_flow_probe 12/12;
  - test_m4_proof 21/21, test_valley_crime_chain 28/28, test_valley_quest_board 24/24, test_m4_proof_live_clock 6/6;
  - test_valley_spell_matter 24/24, test_valley_spell_deed 10/10, test_valley_fire_crew 5/5;
  - test_ws7_economy 54/54, test_ws8_dungeon_occupants 11/11;
  - test_living_clock 21/21, test_living_clock_valley 11/11;
  - the four WS5b gates: 19/19, 17/17, 14/14, 3/3.
- 1 failed: `test_valley_deeds_live` 15/16, with 2 orphan nodes and a leaked body RID at teardown.
  - Cause: a granary patch was still in flight when the test freed the valley right after the arson, so its off-tree collision body was never added.
  - Fixed: `ValleyWorld._exit_tree` now cancels it (`ValleyGranaryMesh.cancel` → `CraftCellPatch.cancel`).
  - Rerun alone on the fixed head: **16/16 PASS**, 0 errors, 0 orphans. test_ws5b_granary_mesh was rerun after the fix too: **19/19 PASS**, with a 5.6 ms main-thread slice and a 27.1 ms worst whole frame (control 101.5 ms).
- The second run of the granary gate measured a worst whole frame of 30.4 ms while patching (control 102 ms), with a 1.1 ms main-thread slice.
- The runner's combined stdout file was overwritten by another agent sharing the scratchpad. These numbers come from the runner's per-test logs (`/tmp/realmgdx_headless_ci.II5smo`).

## Frames owed (PC lead: `launcher.tscn`, New Journey, Belorgard)
1. **Granary before.**
   - Game time 11:00, day 1.
   - Camera at (17.0, ground + 3.0, -13.5), looking at (24.25, ground + 2.5, -19.75).
   - Must show: the intact granary with its thatch.
2. **Granary after.**
   - Granary card (stand at (19.25, ground, -18.75), interact key), then "Set the thatch alight"; the same camera about 2 s later.
   - Must show: the charred timber frame, no thatch or infill, an ash floor, the fire light.
   - Must not show: the intact granary drawn through or around it (proves the index-region write works on the real renderer).
   - Also check the frame-time graph across those 2 s: no spike over 33 ms attributable to the swap (headless main-thread slice 1.2 ms; the replacement mesh upload is about 224 k triangles).
3. **Granary next day.**
   - Sleep at the Flagon; the same camera at 11:00 on day 2: still burnt.
   - Then give grain at the granary card; the same camera: the scorched state (thatch partly gone, walls sooted).
4. **Walk into the burnt granary.**
   - Player at the old door: the collision follows the burnt frame (no invisible walls where the infill was).
5. **Guard approaching.**
   - After the arson, wait (or sleep) until the toast "<guard> of the watch is asking after you".
   - Stand about 25 m from that guard in town; third-person camera behind the player, facing the guard.
   - Frames at +0 s, +5 s and +10 s: the guard walking (walk animation, facing the player) on the streets, not through walls.
6. **Arrest.**
   - When the guard is within 3 m: the arrest card open (guard's name, "The watch of Belorgard", Pay the fine / Go quietly / Resist).
7. **Continue after a deed.**
   - Burn the granary, quick-save, quit to menu, Continue.
   - Frames:
     - the granary camera (frame 1 position): burnt at once;
     - the next evening, Marta at the Flagon: the second-hand line naming Wendel (WS3's talk panel, or `session.deeds.opener`);
     - the Council page: the deposit still there;
     - the notice board: proclamations still posted.
8. **Market.**
   - Sell one good at the Market page.
   - Must show: the "sell" price on the slate equals the coin gained (Inventory purse before/after).

## Known gaps / for the PC lead
- **Index writes not seen headless.** The headless dummy renderer ignores `mesh_surface_update_index_region`. The headless gate checks what was sent (the recorded writes applied to the chunk's arrays), and frame 2 must confirm it on the real renderer.
- **M4BiomeData thread safety.** On a worker, `CraftCellPatch.grow_site` reads the craft cache through `VoxelCraftJob._cache_read`, which calls `M4BiomeData.profile`. `cloud-valley-crash` guards that cache with a Mutex; merge it before or with this lane.
- **Arrest choices.** "Pay the fine" needs coin in Belorgard's PersonStore ledger, which a fresh traveller does not have: WS5's existing flow, not changed here. The pursuit gate uses "Go quietly".
- **Leftover lights.** The burnt granary keeps its prefab's interior OmniLights, which are not tracked per site.
- **Lighting rebuild.** `apply_deed_voxel_update` rebuilds the lighting on every call, which already existed. This alone shows up as about 165 ms worst frames headless (the control run).
