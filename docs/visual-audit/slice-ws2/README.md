# Vertical slice WS2: the first ten minutes, and the Sunken Flagon from the valley

Branch `claude/slice-ws2`. Base: slice-ws1 `c5c76db` + integration `92344e6` (merge `709a658`). This lane then merged
integration `633f181` (WS1, WS6 magic, WS7 economy; merge `94d1f57`) and overhaul-world `3d7fea2` (the walkable
Flagon hall and its door contract; merge `cd6285d`). Scope: slice plan WS2, R8, R13 (inn side), R16, R24, Q3, Q4 and
lead decision (e).

## What changed

- **The Flagon's door enters the inn scene as an interior.** In Belorgard, the interact key at the Flagon's door, or
  walking in through the open doorway, swaps the valley for the inn scene (`scenes/inn/inn_evening.tscn`) through
  `RealmLauncher.enter_interior("sunken_flagon")`. This is realm travel's swap, with the travel snapshot and the
  journey keys, but without a carriage hop (the waypost journal is not written; `receipt.via = "door"`). The F7
  waypost stays as fast travel.
- **Shared session state across the door:**
  - Same seed and journey: background, OPENING preset, name, start settlement.
  - Same Chronicle: the travel snapshot, with the same `state_hash` at the restore.
  - Same per-slot player state: WS7's one purse, item ledger, loadout and position all live in the snapshot.
  - Same time of day: the inn starts at the valley's sky minute. When the player walks out, the valley's clock moves on
    by the game minutes spent inside, so resting in the inn is resting in the valley.
- **Back out through the door.** At the inn's threshold (where the player came in), turned toward the way out, the
  prompt reads "E  Step back out into Pellaemund" (the start settlement's name). `RealmLauncher.leave_interior()`
  puts the player on the forecourt, at World's `tavern_entry.outside`, facing out of the door.
- **`Opening.apply` runs in the valley session with the wizard's background.** `ValleyOpening` joins the player to
  Belorgard's people (WS5's `session.deeds.store`) and applies the journey's OPENING preset, so the tie lives in the
  valley too. For example, a sellsword owes Marta Quillfeather twelve crowns, and her first line says so. An
  `OpeningArrivalDirector` on that store can put the tie line first in a valley conversation (WS3). WS5's store is
  rebuilt after a load or a travel return, and the tie is applied again; it is deterministic.
- **The OPENING director's arrival mode works in the real flow.** The sequence is New Journey, then the valley at
  18:00, then the door, then the inn. In the inn, `Opening.apply` runs with the wizard's preset (`local_preset`, WS1),
  and the director runs ARRIVAL mode for that slot. That covers the tie line, Harl's hook, the purse, Mags the next
  evening and Rusk.
- **World hand-offs taken:**
  - "Rest at the Tavern" (the `tavern_w` interact and the HUD prompt) moves onto `tavern_entry["door"]`. The legacy
    `tavern_door` anchor stays where it is, because the wave 7/8 station tests measure from it.
  - The AI furniture fix (below).
- **AI furniture in the hall.** `BelorgardPlaces` keeps a zone's `"furniture"` mark. `ValleyResidents` skips the
  seats and tables of world-furnished zones (`inn_bar`, `inn_tables`), and also the serving board and the casks, so
  the inn furniture is no longer doubled inside World's hall.

### One design: the world hall and the inn scene (Q3)

The Sunken Flagon has one public face in the valley: World's walkable hall. It provides the building, the open
doorway and a taproom that Belorgard's residents use on their schedules; the player sees it through the door. **The
player's Flagon is the inn scene.** Crossing the threshold inward, or pressing the interact key at the door, enters
the inn scene as the interior. The valley hall's taproom is never a second playable interior for the player: the
transition fires in the doorway, before the player is inside. The hall stays walkable because residents, collision
and the view through the door need it.

Known seam (left for a later lane): the valley residents (WS5's valley_cast, for example Marta Quillfeather) and the
inn's regulars (inn_cast, for example Marta) are two PersonStores. The OPENING preset picks the same person by role
on both sides: a sellsword's creditor is the innkeeper Marta, and a pilgrim's mentor is the priest Odile. Deeds done
in the inn stay in the inn's store; the valley's Chronicle and purse cross the door.

### New files

- `game/scenes/valley/flagon_door.gd` (`FlagonDoor`, one node under LivingValley):
  - the door contract: World's `tavern_entry`, else a minimal anchor with the same keys built from the tavern site's
    own door hook;
  - `at_door()` and `walking_in()`;
  - the interact and HUD hooks, `rest_point()`;
  - the hand-off to the launcher;
  - `arrive_from_interior()`, which handles the clock and the forecourt.
- `game/scenes/valley/valley_opening.gd` (`ValleyOpening`): Opening.apply plus the arrival director on Belorgard's
  people.
- Tests:
  - `game/tests/slice_ws2/test_flagon_door.gd`;
  - `test_first_ten_minutes.gd`;
  - `test_world_furnished_inn.gd`.
- `game/tools/visual_audit/ws2_flagon_frames.gd`: renders the frames owed (below) from the real flow.

## Decisions (one line each)

- The inn scene is the interior. The world hall is the exterior and the residents' taproom; the doorway transitions (see above).
- Two triggers at the door: the interact key (reach 1.6 m either side of the door's plane), and walking inward 0.35 m past the plane at 0.5 m/s or more. Coming back out never re-triggers, because the player stands outside, facing out.
- The interior swap reuses realm travel (snapshot and journey) with `via = "door"`. It is not a new transition system, and it records no carriage hop.
- Time inside counts: valley minute out = minute in + inn minutes elapsed. The Chronicle runs hour by hour, so the sky gets the exact minute and the living clock keeps the minutes past the hour (`_pending_minutes`).
- The inn opens at the valley's minute. Its evening cast starts at 18:00, so a visit before 18:00 opens the next day's room at that hour. The real flow arrives at 18:00 (Q4).
- The inn's own people seed stays authored (`0x5EED`, `inn_cast.json`, hand-ripened). "Same seed" means that the journey seed is the same in the inn's session config and after the return.
- Purse across the door: the valley purse (WS7, copper pennies) is kept exactly. The inn still shows the background's coin in crowns in its own store. One purse inside the inn is the WS7 extension (below).
- On a door entry the inn's people, barks and arrival director wait until the room's collision has finished streaming (`InnBubble.people_hold`). The first ten minutes then start when the room is there, and a replay is the same frame for frame. Before this, the load wait (wall time) leaked into the director's timings and the two-run hash differed under load. `--scene inn` and F7 are unchanged.
- The way out is the inn's arrival threshold (`SPAWN_V`), turned to -Z (down the way in), within 2 m. Facing the room keeps the normal prompts.
- "Rest at the Tavern" sits by the door: E in the doorway enters, and E from the forecourt (1.6 to 8 m away) rents the room. The HUD shows the matching prompt.
- AI furniture is skipped per zone mark, not per position. That makes it data-driven, and it is placed so it merges cleanly with overhaul-ai's `_build_furniture` rewrite (checked with `git merge-tree`).
- Test journey: old_empire, seed 11, first settlement (Pellaemund), `market_craft` background, which gives sellsword tied to Marta (the same partner on both sides). The sky clock is held in the tests so the minute at the door is the same on every machine.

## Gates (Linux headless, Godot 4.8-beta5, cloud toolchain)

| Gate | Command | Result |
|---|---|---|
| OPENING scene half from New Journey, plus two-run hash | `godot --headless --path game --script res://tests/slice_ws2/test_first_ten_minutes.gd` | **9/9** in two separate processes after the hold fix, so 4 runs, all with state hash `8d850909a87af198…`. Run A takes 180 s wall |
| Door round trip | `... res://tests/slice_ws2/test_flagon_door.gd` | **12/12** |
| No AI furniture in world-furnished zones | `... res://tests/slice_ws2/test_world_furnished_inn.gd` | **4/4**; control without the change 1/4 (47056 furniture vertices and 2 casks inside the taproom) |
| Sim half | `test_opening`, `test_next_day`, `test_crime_chain` (core list) | see the core list |
| Core list | `bash tools/ci/run_godot_headless_ci.sh --timeout 1500` on `5185469` | **45/46** (5 Python + 41 Godot). The one FAIL was `test_first_ten_minutes` TM09 (8/9: the arrival director's digest differed between the runs). Fixed in the next commit (the people hold below), and the suite was rerun on its own (see the first-ten-minutes row). Every other suite passed, including `test_opening` 55/55, `test_next_day` 9/9, `test_crime_chain` 50/50, `test_journey_continuity` 18/18, `test_release_flow_probe` 12/12, `test_release_readiness` 24/24, `test_ws7_economy` 54/54, `test_tavern_interior` 60/60, `test_flagon_door` 12/12 and `test_world_furnished_inn` 4/4 |
| Data tools | `bash tools/ci/data_tools_ci.sh` | 54/55. The only FAIL is `fork_drift doc check` (FORK_DRIFT.md stale), which is expected under the 04:45 lead decision; not committed |
| Overhaul checks | `bash tools/ci/overhaul_checks_ci.sh` | exit 0, pytest 67/67. `rig_scale` PASS, `road_vignettes` PASS (0/6), 4 NEEDS_PC (gear_clearance, ground_confetti, perf_budget, ui_layout runtime) |

Gate details for `test_first_ten_minutes`, by gate (identical in run A and run B):

| # | Gate | Result |
|---|---|---|
| TM01 | Arrival | Valley at 18:00, 2 days before Harvest Home. Preset sellsword, tie debt_owed with marta_quillfeather in the valley's people |
| TM02 | Door and ARRIVAL mode | The door takes the player in. Inn at 18:00, ARRIVAL mode active, tie partner Marta, hook "You drank on credit here last winter. Marta has not forgotten." |
| TM03 (OPENING 1) | 30 s of sim from the door | **9 bark events, all 9 from quirk notables**, 8 distinct quirk speakers (Brannoc, Harl, Mags, Marta, Odile, Pip, Tobble, Wendel) |
| TM04 (OPENING 2) | The gallows at 2 min | The gibbet and the Gallows Hill vista are in the tree and visible. Line of sight from the door eye to the cage is clear (5.4 m). With the player turned to it, the cage is inside the camera frustum, 10.4 m away, under the 400 m far plane |
| TM05 (OPENING 3) | MatterSim props within 100 m | well 4.1 m (700 liquid cells), thatch 3.0 m (752), hearth 24.8 m (108) |
| TM06 (OPENING 4) | Tie partner, Harl, the purse | Marta: "Hold up, stranger — I know that face. Twelve crowns you still…". Harl: "You! You've a sword. Or at least boots. I need help." Tobble's purse: 1 Theft, 3 witnesses by sight line |
| TM07 (OPENING 4) | Mags, the next evening | Day 121, 18:00: "This very morning I saw you with my own eyes - you've light fingers - Tobble found out the hard way…" |
| TM08 (OPENING 4) | Rusk | The arrest flow opens with `arrest:pay`, `arrest:jail`, `arrest:resist`: "Stranger, pay the fine of 22 crowns, or come with me to the cells." |
| TM09 (OPENING 5) | Two runs | Same state hash `8d850909a87af198…` (4 of 4 runs). The hash covers the valley seed, settlement, background, Chronicle hash, tick and minute, the tie, the bark counts and speakers, the gallows proxy, the props, the talk lines, the deeds, the arrest menu, the director's state digest and the inn tick |

Gate details for `test_flagon_door` (seed 11, World's contract, door at (-23.0, 3.06, -18.81)):

| # | Result |
|---|---|
| FD01 | The valley tie is debt_owed / Marta, and her first line is `personal_tie` |
| FD02 | Door contract source `world`; the prompt "[E] Enter the Sunken Flagon" shows at `outside` |
| FD03 | The interact key enters the inn as an interior; the carriage hop count is unchanged |
| FD04 | Preset sellsword, seed 11; inn at 18:00, valley at 18:00; same tie kind |
| FD05 | The threshold, turned out, gives `flagon_exit`, and the interact key goes back out (1 game minute inside) |
| FD06 | Back in the valley: seed 11, Chronicle hash `0x583e774ccc6b58` at the restore, tick 2875320, the same background, settlement and preset |
| FD07 | Purse 117 cp → 117 cp; grain 1 → 1; item ledger hash equal; all purse readings equal |
| FD08 | In at 18:00, 1 minute inside, out at 18:01 (Chronicle on 18:00, its hourly step) |
| FD09 | On `outside` (0.00 m away), facing out (dot 1.00) |
| FD10 | The valley tie after the trip is still marta_quillfeather |
| FD11 | Rest point = `tavern_entry.door`. 2.4 m out: "[E] Rest at the Tavern". At the door: "[E] Enter the Sunken Flagon". The legacy anchor no longer offers the rest |
| FD12 | Walking inward through the doorway with no key enters the Flagon |

Note on logs: the cloud lanes share one scratchpad directory, and another lane's runner wrote to the same
`core.log` name at the same time. The core numbers above come from this runner's own per-test logs
(`--logs` default dir), not the shared stdout file.

Headless limits of the scene half: the 30 s and 2 min "captures" are counted events and geometry (frustum, far
plane, ray). Whether the barks read on screen and the gibbet reads in the frame is for the PC frames below.

## Frames owed to the PC

All five come from one command through `launcher.tscn` with the real flow. The journey is New Journey, old_empire,
seed 11, the first settlement in the roster, and the `market_craft` background (sellsword, tied to Marta). The
window is 1920x1080, High preset:

    godot --path game --script res://tools/visual_audit/ws2_flagon_frames.gd -- out=<dir>

1. **`ws2_1_door_outside.png`: the tavern door from outside.**
   - Valley at 18:00 (sky held) on the New Journey day.
   - Camera at `tavern_entry.door + out_dir*5.8 + (0, 1.7, 0)` = (-23.0, 4.76, -13.01), looking at the doorway
     (-23.0, 4.51, -18.81), FOV 70.
   - The player stands on `outside` (-23.0, 3.0, -17.66), facing the door.
   - Must show: the Flagon's front, the open doorway with no step, warm light inside, and no doubled AI benches
     through the door. The HUD prompt "[E] Enter the Sunken Flagon" may be off-frame for a still camera.
   - Also judge it against World's `flagon_door` pose: `world_dev_capture.gd -- hour=20 poses="flagon_door:-23,-13,1.7,-23,-18.8,1.5"`.
2. **`ws2_2_first_interior.png`: the first interior frame.**
   - The first frame after the door, once the inn's collision stream is complete.
   - The player's own camera (first person by default) at the inn's arrival spot `InnEvening.vpos(SPAWN_V)`, yaw 0.5.
   - Inn at 18:00.
   - Must show: the room full (dice, bard, sleeper, watchman). The OPENING hook is pinned top-left with the dusk line.
3. **`ws2_3_inn_30s.png`: 30 s from the door.**
   - The player has stepped 2.5 s forward into the doorway.
   - About 18:24 inn time (1 game minute = 1.25 s).
   - Must show: at least 2 quirk barks or tells in the caption log or overhead. Headless counted 9 from 8 speakers.
4. **`ws2_4_inn_2min.png`: 2 min from the door, the gallows.**
   - The player turned toward `InnEvening.gibbet_cage()`: camera yaw `atan2(-to.x, -to.z)`, pitch to the cage,
     10.4 m away.
   - About 19:36 inn time.
   - Must show: the gibbet cage in tunnel C (with `content.gore` as set), and Gallows Hill beyond if it is in frame.
     The headless frustum check found the cage in frame and the hill vista not in the same frame, so the hill needs
     the door-eye view.
5. **`ws2_5_walk_out.png`: the walk back out.**
   - Back at the inn threshold, turned to -Z (prompt "E  Step back out into Pellaemund"), then out.
   - The first valley frame on the forecourt at (-23.0, 3.0, -17.66), facing out of the door (+Z, toward the
     square), at the minute the player went in plus the minutes inside (about 19:40 after the 2-minute stay).
   - Must show: the square at dusk or early night, with no fade glitch. The player is not inside a wall.

Also owed by eye: the walk-in trigger feels right at walking speed (it fires 0.35 m past the door's plane), and the
inn's "E  Step back out into …" prompt reads at the threshold.

## Edits to shared files (function + why)

- `game/scenes/valley/living_valley.gd`:
  - `_ready`: +1 line after WS7's `ValleyEconomyBinding.of(self).after_world_ready()`:
    `FlagonDoor.of(self).after_world_ready()` (the valley OPENING; the return through the door).
  - `action_context_interact`: +2 lines before WS5's `_deeds_presenter().try_interact` (the door hook).
  - `action_context_interact`: `tavern_w` now comes from `FlagonDoor.rest_point(<legacy anchor>)` (World's hand-off).
  - WS5's and WS7's lines are unchanged.
- `game/scenes/valley/valley_hud.gd`, `_resolve_parent_proximity_prompt`:
  - +3 lines at the top (the door prompt);
  - +2 lines in the anchor loop: `tavern_door` uses the rest point.
  - overhaul-polish edits other functions of this file.
- `game/scenes/launcher.gd`:
  - const `FlagonDoorT`, var `active_interior`;
  - `travel_to_realm`: pass-through keys `via, interior, interior_minute, interior_elapsed_min, arrive_at,
    local_place`; no journal hop for `via == "door"`; receipt `via`; a road hop clears `active_interior`;
  - `_begin_journey`: clears `active_interior`;
  - new `enter_interior`, `leave_interior`.
- `game/scenes/inn/inn_evening.gd`:
  - vars `interior_entry`, `_interior_start_tick`, const `INTERIOR_EXIT_REACH_M`;
  - `apply_session_config`: the door keys;
  - `_ready`: +2 lines after `_build_bubble()`: `_sync_interior_clock()` and `bubble.people_hold = is_interior()`;
  - `interaction()`: the `flagon_exit` target;
  - `_unhandled_input`: `flagon_exit`;
  - new `is_interior`, `_sync_interior_clock`, `interior_elapsed_minutes`, `at_interior_exit`,
    `action_leave_interior`.
- `game/scenes/inn/inn_hud.gd`: the `flagon_exit` prompt text.
- `game/scenes/inn/inn_bubble.gd`: new var `people_hold`; `_people_tick` returns early while it holds and the
  collision stream is not complete. The default is off, so only door entries use it.
- `game/ai/belorgard_places.gd`, `setup`: +3 lines (keep the zone's `furniture` mark).
- `game/ai/valley_residents.gd`:
  - new `_world_furnished`;
  - `_build_furniture`: +4 lines (skip world-furnished seats and tables, including the serving board);
  - `_goods_list`: +2 lines (no casks there).
- `docs/SAVES.md`: the new capture tool as `none:tooling`.
- `tools/ci/run_godot_headless_ci.ps1`: three core rows (`test_flagon_door`, `test_first_ten_minutes`,
  `test_world_furnished_inn`).

## Merge notes

- `claude/slice-ws2` contains integration `633f181` and overhaul-world `3d7fea2`. Merging it into integration brings
  the world branch with it; the lead may prefer to merge overhaul-world first.
- `git merge-tree` against the open branches:
  - cloud-ws5b, cloud-ws10, overhaul-polish: clean.
  - overhaul-ai `841585b`: one conflict in `game/ai/valley_residents.gd`, the member-var block: WS6's
    `external_hold` (already in integration) against AI's `_fs`. Keep both. My `_build_furniture` and `_goods_list`
    edits merge cleanly with AI's rewrite of that function.
  - slice-ws9: `game/tools/visual_audit/route_perf.gd` conflicts with overhaul-world's version. That is the World
    and WS9 pair, not WS2 code.
- `docs/FORK_DRIFT.md` is not committed; the lead regenerates it. New scanned scripts: `flagon_door.gd`,
  `valley_opening.gd`.
- **WS7 extension (open):** one purse inside the inn. The inn's player wealth is still the background's coin in
  crowns in its own PersonStore, and an inn purchase or theft does not reach the valley purse. The door already
  carries the valley purse and ledger untouched. The extension is to seed the inn person's wealth from
  `session.purse.coin(slot)`, using the crown/penny rate WS7 settles on, and to hand the delta back through
  `leave_interior` (a new key next to `interior_elapsed_min`).
- The inn's deeds (the purse lifted from Tobble) live in the inn's people, not Belorgard's. Carrying them across the
  door is the same "one people" seam as above.

## What WS3 (valley talk) can rely on

- `ValleyOpening.of(valley)`:
  - `result_for(slot)` returns `{background, name, tie: {kind, partner, situation?, secret?}, hook, person, preset}`;
  - `partner_of(slot)` (a Person id in `session.deeds.store`), `partner_key(slot)` (a valley_cast / resident key);
  - `director` (an `OpeningArrivalDirector` on Belorgard's store);
  - `enrich(slot, response)`: pass a `session.deeds.dialogue.choose(...)` response through it to get the tie line
    first, the same as the inn does.
  - The tie is applied on every boot and again after WS5 rebuilds the store.
- The player's Person in Belorgard's store is `session.deeds.person_of(slot)` (joined with the background's
  character name).
- `FlagonDoor.of(valley)`:
  - `entry()`: World's `tavern_entry`, plus `source`;
  - `at_door(p)`, `walking_in(p, vel)`, `rest_point(legacy)`;
  - `last_enter`, `last_arrival`;
  - `FlagonDoor.launcher_of(node)`.
- `RealmLauncher.enter_interior(id, opts)` / `leave_interior(opts)` and `active_interior`; `via == "door"` in the
  travel receipt.
- In the inn: `is_interior()`, `interior_entry` (`{interior, minute, place}`), `interior_elapsed_minutes()`,
  `action_leave_interior()`.
