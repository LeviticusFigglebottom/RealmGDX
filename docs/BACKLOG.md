# Backlog: verifier findings carried forward (2026-12-10)

## Rig (merge into game/ at M2)
- Overhead and axe-heavy swings skip past the head in one 1/60 s tick, and hitstop freezes the blade 0.24–0.28 m short of the hurtbox. Hits register, but visibly miss. Fix: sub-step the swing arc and freeze at the actual contact pose.
- The pose sheet still has village NPCs in frame. Capture the poses in an empty yard.

## Content
- The region fern classifier accepts up to about 300 stray floating fern voxels, and its distance rule rejected a genuine oracle run (603 > 564). Tighten it with a floating-voxel check and recalibrate the distance bound across all oracle pairs.
- The dungeon scene sun (`dungeon.gd:180`), the chapel light lean (`dungeon_chapel.gd:211`) and the FY/GALLERY_Y constants in the set pieces, dungeon.gd and dungeon_life.gd still read constants. Lift them before generating dungeons (M5).
- The back-view cottage sheet camera (about 57°) is steeper than the roof pitch, so it can't be used to judge ridges. Use elevation ≤ 0.3 for back sheets.
- New cottage interiors are empty shells with floors only. They need furnishing kits (M3/M4).
- `game/scenes/dungeon/dungeon.gd:134` sets `backface_collision = true`, but this hasn't been tested in the game yet.

## Fall-through (ported to game/ M2; wire into every new scene + port swimming)

In proto-0.1 (`spikes/rig` `rig_village.tscn`) the player fell through the map. `game/` now carries the reworked port (`game/actors/player/fall_net.gd`, `collision_stream.gd`, `rig_village.gd`, and `game/scenes/inn/tests/{fall_sweep,test_fall}.gd`). Remaining work during integration Step 1: wire `FallNet` + fall sweeps into every newly added scene (hamlet, valley, dungeon) and port swimming (`SwimController` + `wet_cold`) from `spikes/m4_dungeon` so the player no longer walks on lake/pond beds. Original diagnosis for reference:

1. **Collision covers the whole region** (`scenes/rig/rig_village.gd`). Every 64-voxel chunk gets a body, 132 chunks in all. The chunks round the spawn (`NEAR_CHUNKS` = 1, so 9 chunks) are built first, in parallel on the `WorkerThreadPool`, in about 0.65 s. The rest are built nearest-first in a background `add_group_task` that only makes faces. The main thread attaches `SHAPES_PER_FRAME` (6) shapes per physics frame under a mutex, then calls `wait_for_group_task_completion`; `_exit_tree` waits too. Building serially would take 19.7 s; the threads take about 3.7 s. Nearly all of that time is spent in `VoxelVolume.build_collision`; the shapes take about 0.5 s in total.
2. **Gate the player on collision being ready.** While any chunk within 1 of the player's chunk has no collision, the player's physics is switched off (`collision_ready_at`, counted in `holds`).
3. **Safe spawn probe.** The player is created with physics off. On the first physics frame, a downward ray at the spawn column (falling back to a spiral of radius 4 to 32 voxels) looks for an upward face (normal.y ≥ 0.7). The capsule is then lifted 0 to 8 voxels until a standing-capsule query is clear, and only then is physics switched on. Uneven voxel ground blocks a capsule placed exactly on the hit point, so the lift is required.
4. **Edge walls.** Four `BoxShape3D` walls sit on layer 1 just outside the region bounds, running from -20 m to the sky height + 20 m.
5. **Safety net** (`_safety_net` / `_respawn`). The last 8 safe floor spots are kept in a ring, each at least 0.5 m apart. The player is respawned at the oldest one if it drops below the kill plane (the lowest ground - 4 m), leaves the region, or stays more than 1 m under the column's terrain top for 6 frames. Each respawn is logged with `print` and `push_warning`, appended to `user://fall_log.txt`, and counted in `respawns`. Scripts that teleport the player call `teleported(w)`.
6. **Fall speed and continuous-collision backstop** (`actors/rig_actor.gd`, which applies to every RigActor). `MAX_FALL` = 15 m/s terminal speed, which is 0.25 m per 60 Hz tick, less than the 0.28 m capsule radius. `_fall_guard(before)` runs after `move_and_slide`: a vertical ray from last tick's waist height to the new feet checks for an upward face above the feet. If it finds one, the feet are put back on top. It counts in `fall_guards`, which stayed at 0 in all sweeps; it is only a backstop.
7. **Regression test.** `tests/fall_sweep.gd` (a Node that runs inside the scene, so it also works in an export) and `tests/test_fall.gd`. Run: `godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_fall.gd -- minutes=3`. Add the `legacy` user arg to reproduce proto-0.1. The sweep has 5 parts:
   - collision coverage, one ray every 4 voxels;
   - a standing spot every 48 voxels, with a sprint and a jump;
   - 16 runs at the region edges;
   - 15 m drops on an 8 x 8 grid;
   - a seeded random walk/sprint/jump/dodge/crouch run, re-seeded at a random spot every 20 s.

   A fall is the feet more than 0.5 m under the terrain top, leaving the region, or a safety-net respawn. **Results** (2026-12-10):
   - Legacy: FAIL. 28,672 of 33,792 columns have no collision; the grid had 13 falls, the edges 2, the 3-minute random run 59.
   - Fixed: PASS. 0 falls; 0 of 33,792 columns missing; 222 grid spots, 16 edge runs and 53 drops, 0 falls; 3-minute random run with 258 step-ups and 128 mantles, 0 falls.
   - Exported debug exe (`REALM_Prototype.exe --headless --fixed-fps 60 -- --test-sweep minutes=3`): PASS, exit code 0.
   - `test_village` 0 failed; `test_rig` 121/121.
8. **Still open (not part of this fix):** water has no physics, so the player walks on the lake and pond beds; there is no swimming. The 15 m/s terminal speed is a gameplay value that needs review alongside fall damage.

## POI builders (data added in PR #5; game-side builders needed)
All five are `planned:<id>` in `data/biomes/_pois.json`. They are PC work for the milestone that builds POIs. Dark ones need the off/low/full gore variants from STYLE_RULES §7.2.
- `woodcutters_camp` (mixed_forest): felling clearing, log stacks, saw-pit, lean-to. Reuse the `sawmill` (sawpit) structure type and the `stump`/`fallen_log` flora ops.
- `charcoal_burners_clearing` (mixed_forest): earth-covered clamps with a smoke emitter, turf hut, ladders. Reuse `charcoal_camp`; needs a smoulder/flare hook into MatterSim fire.
- `hunting_lodge` (mixed_forest, lightly dark): timber lodge with antler racks, kennel, and a poacher's gibbet at the gate. Reuse the `hunting_lodge` structure type plus the `gibbet` dark type. The POI id and the structure id coincide; they live in separate registries, which is fine.
- `sand_swallowed_caravan` (desert_dunes, dark): half-buried wagons and animal remains, hooked into the `migrating_dunes` bury/reveal cycle and a Chronicle caravan-loss cargo table.
- `mirage_shrine` (desert_dunes, whimsy): small tiled shrine with a bell. Visible and solid only in the hour after dawn and the hour before dusk, heat-haze fx otherwise. A water-bowl interaction surfaces a lost item.

## MatterSim materials named by data but not defined (datalint R104, PR #8)
`verdigris` (x3), `tarnish`, `milk`, `tallow` and `char` are corrosion, burn or base products that crafting, magic and monster data already reference. Add them to the MatterSim material table (C++ `matter_sim` and `game/matter/matter_registry.gd`) with burn and corrosion links: copper/bronze to verdigris, silver to tarnish, fat to tallow, wood to char. Then datalint goes to 0 warnings. This is PC work for the M2 native/matter owner.

## M2 follow-ups (from the M2 recheck, 2026-12-10)
- `magic.fire_spread_rate` is read from `PeopleData.knob_defaults()` in `inn_evening.gd` `_make_region()`, which runs before the bubble/store exists, so a world override would not reach it. Fix: build the store first, or pass resolved knobs into `_make_region`. Add a test that sets non-default `magic.fire_spread_rate`, `sim.fire_response` (none/basic), `magic.will_regen` and `time.day_length_min`, and checks that each one takes effect. Today only defaults are tested.
- Tobble's seat (from the world plan) puts his back in the centre of the spawn view (capture 01). Move the seat or the spawn facing so the room reads first. This is a world-plan change, so do it after the scale/walkability work lands.
- Capture 06: the dialogue camera sits very close to Marta (head fills the screen). Pull it back to a two-shot distance.
- Captures 10/12: small dark cubes on the walls near the burnt door are either char marks or floating debris. Confirm, and make sure door debris falls.
- Capture 13: the "full" gibbet variant barely differs from "low", because the cage hangs over the stair and the leavings and fallen cage door are hidden under it. Move the gibbet or its leavings into view.
- Pause menu: the "Lift Marta's purse" prompt shows faintly behind the sensitivity slider. Hide world prompts while paused.
- Chronicle S11 perf: 400 settlements × 100 years now takes 13.7–15.6 s (from 23 s; target 4 s). That is still 3.4–3.9× over the target and stays the top sim perf item.
- PractRand script: report "unusual" lines in run.log as well, and add doubling checkpoints (`-tlmin` < `-tlmax`).

## Game grammar fixes (`game/dialogue/text_grammar.gd`, found by PR #11's parity work)
The preview now mirrors the game exactly (139/139 parity rows, run through Godot on the PC). These are the game's own rough edges. Fix them in the game, then update the preview and its parity table to match. Each fix needs a parity row.
1. `end_exclaim` after a trailing ellipsis gives "..!" (timid_trail then hot_exclaim, or a hot speaker on a line ending "..."): skip it when the line ends with "...".
2. A prefix or suffix meeting a piece that starts with "..." gives ". ...". Fold ". ..." into "... " in `_tidy`.
3. `_lower_first` lowers names ("Ivy said so" becomes "ivy said so"). Don't lower a token that is a known name or `{…name}` binding.
4. `slur` double-hits ("Pass" becomes "Pashh"). Replace "ss" first, then "s ".
5. `_sentence_case` skips leading dots ("...tell" stays lower case). Decide whether that's intended and pin it either way.
6. `quirk_interject` doesn't sentence-case the tic ("Go home. hm").
7. `_lower_first` also lowers the piece after a prefix or opener that ends a sentence ("Is that you? the crows are early.", "Gods? pfah, …"). Only lower after a comma or a mid-sentence join, never after ".", "?" or "!". It appears 3 times in a seed-1 preview.
8. Deed retelling default: `dialogue_service.gd` `deed_line()` falls back to `Judge.FALLBACK.get(kind, &"Assault")`, so any deed kind with no `deeds.what.*` line is retold as an assault. Change the default to a neutral `deeds.what._generic` ("you did something they're still talking about") and add a test that every judged DeedKind resolves to its own symbol. The data side is job 19.
9. First-person retelling only checks `victim_id` (`deed_line()`: "if victim_id == npc"). For helpful deeds the person helped is the `target`, so "you healed Mags", said to Mags, names her instead of saying "you healed me". Apply the same first-person rewrite when `target_id == npc` for non-harmful kinds, and add a test.
Also still different between tool and game (listed in docs/TEXTGEN_PREVIEW.md): role/place multipliers, the `chatty` knob, the time-of-day opener check, `min_weight` vs the variety exponent, and `true`/`false`/`and`/`or` in `when`.

## Rebuild the Chronicle DLL into game/ (after the close-out workflow)
`chronicle/cli/pool.h` gained a yield backoff (2026-12-10). It fixes a stall when Chronicle's pool has more threads than free cores, which affects the game's DLL too (chronicle_gd.cpp uses this pool). Rebuild `chronicle.windows.template_debug.x86_64.dll` (MinGW in hymn), copy it into `game/bin`, and run `chronicle/tests/run_tests.ps1` (CLI vs DLL hashes identical) and the M2 gate run. Don't swap the DLL while a workflow is running Godot against `game/bin`.

## Integration & platform gaps (slated 2026-12-13, before any new feature work)
Tracked from the PR #25–#29 audit and ranked in priority order. Feature milestones (M7 structures, M8 structures, M9, M10+) stay paused until `game/` integrates M3–M8 cleanly per `docs/INTEGRATION_PLAN.md`.

1. **No integrated game (PC — Integration Steps 0–6):** Fold M3 hamlet and M4–M8 systems into `game/` before new features; each step ends with a playable check, 2-player isolation test, and singleton lint.
2. **Copied scripts drifting apart (PC — Step 0+, tracked by `docs/FORK_DRIFT.md`):** 66 truly diverged shared scripts across 24 projects; consolidate one canonical copy per script into `game/` and eliminate the `RigArena` `class_name` collision.
3. **Player screens, culture skins & main menu (`JOB-036` cloud spec/skins + PC UI build):** Implement `UiSkin` + 13 bundled OFL fonts (logged in `CREDITS.md`, G-42), reskin `dialogue_panel.gd`, `pause_menu.gd`, and `inn_hud.gd` per `docs/UI_STYLE.md` §9, then build main menu → New Game, journal (G-31), inventory (G-30), map/travel (G-10, G-29), market/trade (G-55), crafting, progression, banking, council, companions, property, Chronicle viewer, and magic/dark variants.
4. **Unified world-event notice feed (`JOB-037` cloud data gaps + PC `NoticeFeed` in Step 0/2):** Build one per-slot notice feed driven by `data/surfacing/channels.json` (`docs/SURFACING.md`).
5. **One `RLMSAVE` save system in `game/` (PC — Integration Step 0, `docs/SAVES.md`):** Consolidate 223 entry points into one `.rlmsav` envelope (format-2 trailing-chunk bridge immediately, upgrading to format 3 + TLV header + header CRC + `END_`), atomic writes, keep-last-good, rotating autosaves, and ironman.
6. **Combat, magic & biome audio coverage (`JOB-034` cloud audit/requests + PC asset generation):** Fill the 58-file audio gap (combat swings/impacts/blocks, magic casts/impacts, hurt/death, fire, biome ambience, UI cues).
7. **Unified `InputMap` actions & gamepad bindings (`JOB-031` cloud schema/lint + PC rewiring, G-34):** Replace raw `KEY_*` / `MOUSE_BUTTON_*` checks with remappable actions.
8. **Per-player client preferences & accessibility settings (`JOB-032` cloud schema/lint + PC settings screen, G-33):** Volume sliders, invert Y, FOV, head bob / motion reduction, text size / UI scale, subtitles & speaker captions, colour-blind cues, hold-vs-toggle, render distance, window mode, and host/autosave prefs (`save.autosave_*`).
9. **In-game dev console (PC — G-39, Integration Step 1/2):** Teleport, time skip, spawn item/person, live knob inspect/override, awareness/blame/MatterSim overlays, entity inspector, and Deed/Event "Why?" viewer.
10. **Runtime config-override validation (PC — Step 0/4):** Ensure `game/` validates and applies world config overrides (not just schema defaults, closing the M2 `inn_evening.gd` `knob_defaults()` bug and wiring `Chronicle` rule validation).
11. **Calendar & seasons on screen (PC — G-48, Step 2/6):** HUD/calendar display with holidays/observances, seasonal visuals, and seasonal price shifts.
12. **Carry-forward open items & M2 UX bugs:**
    - **M2 UX bug (fix in Step 1):** Dialogue camera sits too close to Marta (`Capture 06`); pull back to two-shot framing.
    - **M2 UX bug (fix in Step 1):** World interaction prompts ("Lift Marta's purse") show faintly behind the pause menu; hide world prompts while paused.
    - **Onboarding (G-32, `docs/OPENING.md`):** Integrate opening playable guidance during Step 4 (New Game flow).
    - **Localisation string tables (G-35):** Decision deferred until post-integration / M14 ship-quality pass (keep player-facing UI strings isolated in tables/data where practical so G-35 stays low-cost).

