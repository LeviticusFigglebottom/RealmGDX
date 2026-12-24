# M2 owner playtest: "One Evening at the Inn" (10 minutes)

**Launch:** double-click `Play_M2.bat` in the repo root. The first load generates the dungeon (about 10 s). Later loads use `user://dungeon_cache.bin` (about 4 s).
**Scene:** `game/scenes/inn/inn_evening.tscn`. Press **F1** in the game for the controls.
**Automated proof of the gates (39 checks):** run
`godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/gate_run.gd`
(results go to `game/scenes/inn/tests/gate_run_result.txt`). This playtest is about feel, which the script cannot judge.

## Controls

| Key | Action |
|---|---|
| WASD, Shift, Space, C | Move, sprint, jump, crouch |
| Mouse | Look |
| V | Switch between first and third person |
| LMB | Attack: tap for light, hold for heavy |
| RMB | Block |
| Alt | Dodge |
| F | Shove |
| Q | Swap blade and axe |
| R or 1/2/3 | Stance |
| Y (hold) | Yield |
| X | Sit |
| E | Talk to the person under the crosshair, or open a door |
| T | Lift that person's purse, or Marta's strongbox takings |
| 4 / 5 / 6 | Select Flame / Tide / Storm |
| G | Cast the selected spell as a bolt |
| H | Cast the selected spell as a touch |
| N | Rest until tomorrow evening |
| Esc | Pause and settings |

In a conversation, use 1–9 to pick a line and Esc to leave.

## The script (about 10 minutes, in this order)

1. **Arrival (0:00–1:00).**
   - You start in the tunnel outside the Sunken Flagon's door, at dusk.
   - The top-left corner shows your **opening hook** in blue: your personal tie to one regular, then the dusk line. It stays pinned for about 45 s. The room's tells and barks scroll underneath it.
   - Turn around (180°). The **gibbet** hangs in the middle of the view down the tunnel, with its cage and bones. This is the dark POI. Its remains follow your gore setting: *off* is an empty cage, *low* is bones, *full* adds rotted rags and stains.
   - Walk in.
   - *Q1: Does the place feel inhabited at once?*
2. **Tell two apart (1:00–1:30).**
   - Stand inside the door and look around for 30 seconds. Do not talk to anyone.
   - Each regular has a visible tell (Brannoc rattles dice, Wendel whittles, Odile glances round, Pip sings) and idle barks over their heads.
   - **Gate question G1:** *Within 30 seconds, could you tell two of them apart and say one thing about each?*
3. **Talk (1:30–3:00).**
   - Press **E** on Marta at the bar, then on your tie partner from the hook.
   - Try two topics each.
   - *Q2: Do they sound like different people? Does the tie feel personal?*
4. **Settings (3:00–3:30).**
   - Press **Esc**.
   - Switch the combat style to *directional* and back.
   - Set gore to *full*. The gibbet's variant changes at once. Gore is your own setting: it shapes blood on hits, the gibbet and your own dialogue, not the other players'.
   - Change the mouse sensitivity.
   - Switch the camera to *third person* and back (V does the same in the game).
   - Resume.
5. **Soak then shock (3:30–4:30).**
   - Press **5** (Tide) and **G** at a seated regular, twice. The log says *"Your water jet soaks Tobble to the skin."* A splash of Tide is not an attack, so they stay seated.
   - Press **6** (Storm) and **G** at the same one. The log says *"Your lightning strikes Tobble. Soaked, the charge runs right through."*
   - Compare with a lightning bolt on a dry one.
     - **What the wet one takes:** about 6 times the *shock* (gate run: 30 vs 4.7).
     - **What the dry one takes:** heat and burn from the bolt instead.
     - **So in hp:** the soaked one loses about 1.5 times as much (gate run: 34 hp against 23). Almost all of it comes from the charge; the soaked one still takes a little heat and burn (gate run: about 1 heat and 3 burn).
   - Lightning is an attack.
     - The one you hit convulses for about 2 s.
     - Then they either come for you (the bold, the hot-headed and the watch) or back away (the timid).
     - Friends of theirs nearby may join in.
   - **Gate question G2:** *Did soak-then-shock work, and did it read on screen?*
6. **Swinging (4:30–6:00).**
   - Fight whoever came for you, or shove Harl. Use light and heavy attacks, block, dodge, and a stance change.
   - Yield (**Y**) if you are losing.
   - **Gate question G5:** *Is swinging fun? List what felt wrong.*
7. **Burn the strongroom door (6:00–7:30).**
   - Go up the stairs to the balcony.
   - Guest room 3 (the brass "3") is Marta's strongroom, with a boarded door.
   - Press **4** (Flame). Stand right at the door, since kindle is a touch spell with about 1.5 m reach from your hand. Press **H** (kindle) on the door, low down, until it catches. That usually takes one to three kindles.
   - **Then step back** along the balcony, 3 m or more. A burning door is hot. Standing in front of it costs about 15 hp each time you go up to it, and your clothes can catch and burn for 3 hp a second. If you stay there you will go down.
   - Watch it smoke and burn through (about 30 s).
   - Once the room has seen the fire for 20 s (`sim.fire_response_delay_s`), Marta raises the alarm.
     - The bold regulars run to the water butt by the bar, up the stair and onto the balcony, and throw buckets on the fire.
     - The timid ones head for the inn door.
   - When the gap is open (the log says so), wait for the flames to die down. Then walk through and press **T** on the strongbox.
   - **Gate question G3:** *Did burning the door open the way? Is burning fun?*
8. **A deed and the next day (7:30–9:30).**
   - In front of witnesses, lift Wendel's purse (**T**).
   - Press **N** to rest until tomorrow evening. The rest runs at `time.rest_compression` (120×), so a full day passes in about 15 s. You cannot move while you rest.
   - Talk to Mags. She brings up what you did, and Wendel will too.
   - Stay until after 21:00. Rusk, the watch, comes in and walks up to you about it: pay, go quietly, or resist.
   - **Gate question G4:** *Did one deed change what someone said the next day?*
9. **Wrap-up (9:30–10:00).**
   - *Q3: What would you change first?*
   - *Q4: Is swinging and burning fun enough to build on (GAME_PLAN M2: 2–3 iterations budgeted)?*

## Things that are known to be rough

- NPCs have no navmesh yet.
  - They walk in straight lines, and they step out to the inn door when they get wedged on benches.
  - Firefighters take the stair by two fixed waypoints, at its foot and its top.
- When you walk into a seated regular, you are kept a step away from them, so the camera never ends up inside their body.
- Nobody stands on another body's head. A body that lands on someone (a seated regular, the other player) slides off and drops to the floor.
- In a conversation the camera frames both of you. It tries over your shoulder first, then the other shoulder, then a reverse shot over the speaker's shoulder, then a side or high view. It keeps 0.9 m from both heads, keeps both in frame, and never looks at the speaker through the back of your head. At the bar and in the corners the old camera was pulled in to 0.3–0.7 m from your own head (capture 06). Since 2026-12-11 it also keeps your own head (hat and hair) under 20% of the frame and hides at most 10% of the speaker's head behind it: the 12-10 capture 06 had your hair over half of Marta's face.
- The inn stair's newel posts have caps at head height (24 voxels over the floor), which is reference content. A body walking straight at the stair near either side used to stop under a cap. Two guide boards of collision now stand in front of the posts at 45°, like a flared bottom step, and slide you in toward the middle. Burn a post and its guide goes with it.
- The Gilded Room's secret wardrobe door at the back of the guest wing cannot be walked through, even when it is open. A voxel bar inside the wardrobe stops the body at head height (y 125, z 659). This is reference content in `world/inn_rooms.gd` and is not fixed. It is not on the playtest route.
- Guest door 1 has a timber post 4 voxels into its 22-wide opening, so 18 voxels are clear. That is still wide enough for the body (9).
- Tobble's seat is set by the world builder, so it was not moved. Turning the arrival view 20° (12-10) still left his back over 36% of the frame's middle at 3.5 m. You now arrive a metre further out in tunnel C (z 344.5) turned 0.5 rad: he sits 23° off the centre, 4% of the frame and 9% of its middle at 4.2 m.
- A fire left alone spreads through the inn's timber. The MatterSim step rises to 15–25 ms per tick at about 500 awake bricks, and the frame rate drops.
- There is no audio for combat hits beyond placeholder thuds.
- Remote players are not wired to a network. The two-slot proof is in the gate run (G5).

## Never falling through (fall-through protection)

Every player slot is protected, not only the window's player:

- **Collision cover.** The inn region gets collision as well as a picture. The chunks round the spawn, the door and every regular are built before the first frame (33 of 56, about 40 ms), and the rest are built nearest first in the background.
- **Hold.** A body whose chunk has no collision yet is held still. It does not tick.
- **Fence.** A body is never let more than 6 voxels into a chunk without collision.
- **Live rebuild.** Burned or broken voxels rebuild their collision from the MatterSim itself every physics frame, not from the camera's remesh queue. A burnt doorway leaves no hole and no phantom wall.
- **Debris falls.** Round a fire, and for 30 s after it, whatever the fire left hanging (the last deck strips, charred studs) drops as debris.
  - Each burnt spot has a box (±16 voxels). Inside it, islands that nothing holds up and single cells left hanging (air under them, glued to a wall by one face) drop; what already hung there before the fire (a hat on a peg) is left alone. An island bigger than 1024 cells counts as held.
  - Since 2026-12-11 this is a deterministic work-unit budgeted queue (`game/matter/settle_queue.gd`, `budget_work = 14000`, ~3.2 ms median per sim tick). Each new box is scanned once, a little at a time, using its shared brick mask (`bmask`) to skip non-solid cells without redundant sim calls. After that only changes are looked at: busy/burning brick queries (`note_bricks`) are staggered away from `hot_spots(64)`, throttled when `bdirty` is already congested, and charged against `step()`'s deterministic work budget; expiring spots (`ticks_left <= 0`) drain ahead of fresh stage-0 scans and ignore active-neighbour re-posts on shared bricks so finished zones retire cleanly with zero forced evictions. A brick with many changes (a burning wall) is handled as a bounded region pass (budget checked every 32 cells and before floods via `FLOOD_RESERVE`). Every 10 s every brick is rescanned anyway.
  - The rules only ever drop more as cells go, so the queue ends where the old full pass ended. `scenes/inn/tests/test_settle_drain.gd` checks this on three scripted fires (the strongroom door, the balcony deck, a third fire across the room): the queue, drained, is byte-identical over the whole region to the old full settle (0 cells differ), in one go and fed in 12 slices with 3 budgeted steps each (gradual worst step 4.9–5.9 ms). Its control `nocascade` (a drop is not re-checked) differs by 6 cells and fails (exit 2). `scenes/inn/tests/test_settle_arson.gd` stresses 8 simultaneous ignition zones (~210 spots, >1,000 bricks): p99 10.3 / worst 15.2 ms, `note_bricks()` max 2.34 ms, 0 forced evictions (control `nofairsched` fails with 67 forced evictions).
  - The old pass (one whole box every 4 ticks) is still there as the control `oldsettle`.
- **CPU priority.** On Windows the game raises itself to "above normal" priority at start (`game/core/process_priority.gd`; control `normalprio`). Since 2026-12-23 it raises its main thread alone: with the whole process raised, its loading workers took every core and other programs stood still for up to 4 s. Beside another busy program, Windows took the main thread away for 15–70 ms at a time: every frame hitched, not only the settle. A 0.2 ms float loop had p99 2.8 ms and worst 72.6 ms beside a 4-thread CPU hog at normal priority, and 0.5 / 0.9 ms above normal.
  - In exported 3-minute fall sweeps beside a 4-process normal-priority CPU hog, the budgeted queue stays well within the 15 / 30 ms gate (solo ~3.2 ms median, ~5.5–7.2 ms p99, <10 ms worst). Note that running a second equal-priority (`AboveNormal`) Godot process concurrently on the same machine can still preempt any thread for one or more 15.6 ms Windows scheduler quantums; the legacy `oldsettle` pass (which previously took 8.9 / 26.5 / 38.9 ms solo and 66–90 ms under contention) remains as a negative control.
- **Safety net.** If a body is below the kill plane (y −4 m), outside the world, inside solid voxels, or has had no floor under it for 6 frames, it goes back to its last good spot. Each catch is printed and logged to `user://fall_log.txt`. In play you see a caption. The net should never fire: the sweep counts every respawn as a failure of the other protections.
  - If a body is caught again within 1.5 s of being put back, the spot it was put on is marked bad and not used again. The next catch uses another remembered spot, or the body's spawn. In the village a body was put back on the same bad spot about 20 times.
  - The village (RigVillage) net now also catches a body inside solid voxels, such as a trunk or a rock face. Before, it only checked for a body 1 m under the terrain top. It also respawns a body only where there is a floor and room for it.
- **Stairs.** The inn stair's treads rise 6 voxels against a 4-voxel step-up, so a hidden ramp lies along the tread noses while the treads stand. Burn the stair, and its ramp goes with it. Newel guides (above) take a body walking in near either side onto the treads.

To check this yourself, run the fall sweep:

- In the editor build: `godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_fall.gd -- minutes=1 seed=4242`
- In the exported build: `REALM_M2.exe --headless --fixed-fps 60 -- --test-sweep minutes=3 seed=777`
- The exported build reads the `data` folder beside `REALM_M2.exe` (`game/core/data_root.gd`). Before 2026-12-11 it read `res://../data`, the folder above the exe, so a zip of the build alone failed to load. `game/tools/release/stage_m2.sh <stage dir> [check]` exports, bundles `REALM_M2.exe`, `REALM_M2.pck`, `realm_voxel.windows.template_debug.x86_64.dll`, `realm_voxel.gdextension`, `data/`, and `M2_PLAYTEST.md`, handles paths with spaces, zips the build, and with `check` unzips into an empty path with a space (`unzip check`), runs the sweep from there, and verifies the missing-data fail-fast gate (`no data check`). Without the data folder the build prints "no data folder beside the game" and exits promptly with code 2 (zero script errors; GUI mode also shows an alert).

Both print `INN FALL SWEEP: PASS|FAIL` with the falls, uncovered surfaces, unreached floors, blocked door crossings, floating debris, hanging stubs, slow settle passes, held and fenced frames, and respawns. The exit code is 0 on a pass. `phases=door,random` runs only those phases (development). Its result goes to `test_fall_result_phases_door_random.txt`, so the full run's file is not overwritten.

What the sweep does and does not cover (M2 verifier, 2026-12-10):

- **Floors.** The reachable area is flooded from the spawn and from the stair's top. The stair rises about 14 voxels per 16 of going, more than a flood step allows, so the old flood never left the ground floor (highest stand y 68, deck y 108). Its "drops onto the balcony and stair" never landed there. The sweep now fails if the flood has no standing spot on the floor, the stair, the balcony or the guest rooms. It also fails if no drop lands on each of them. Up to 24 drops are made per floor.
- **The burnt doorway.** A walker that has not moved for 1/3 s hops, as a player would over the rubble heap. A phantom wall still blocks it. One crossing in the verifier's default run stood on a heap 9 voxels up inside the strongroom, and the sweep's walker never jumped. A blocked crossing now also logs the floor heights ahead of the body.
- **Hanging stubs.** Single cells left hanging round the burnt door count as failures if they are new since before the fire, were still there 10 s earlier, and are not beside a live flame. The search box is ±30 x, −2..+40 y and ±16 z round the doorway.
- **Settle time.** The sweep logs the median, 99th percentile and worst settle call, how many went over 15 ms, and the settle work per second of fire. Since 2026-12-11 it fails if the 99th percentile is over 15 ms or the worst over 30 ms (it was p99 30 ms only).
- **Phase 0** sprints from the spawn before the background collision is done. In the default run the collision is complete at frame 3, so the hold and the fence are exercised only by the controls (`nofence slowbuild`).
- `test_fall_result_nocover.txt` (the `nocover` control) was re-run on 2026-12-11. It fails as it should: 468 surfaces have no collision, a body is held for 36638 frames, and the stair cannot be climbed (0 of 6).

## Gates for the M2 recheck (2026-12-10)

Each gate fails before its fix (or with its control) and passes after it:

| gate | file | before / control | after |
|---|---|---|---|
| M1 stair at every offset (real controller, walk −11..+11, sprint and backwards at the edges) | `scenes/inn/tests/test_m2_fixes.gd` | `noguides`: 27/37 (+8..+11 stopped under the newel cap) | 37/37 |
| M2 dialogue two-shot (up to 128 spots round the regulars; spots behind a wall from the speaker are left out) | same | 8 of 64 under 0.9 m (verifier) | 120/120 to 128/128 |
| M3 nobody stands on a head | same | `noheadslide`: both fail (1.43 m up, 4 of 4 on Brannoc) | pass |
| M4 guest doors walked through across their clear span | same | the nominal-width edge ran into a post | 12/12 |
| M5 `project.godot` keeps CRLF | same | whole-file LF diff | CRLF |
| V1 walk across the densest forest cells | `actors/player/tests/test_village_fixes.gd` | `v1`: 13 of 20 did not get through | 20/20 (v2 world) |
| V2 a body shoved into a trunk is out within 12 frames | same | the verifier saw 900 frames | 5 frames (caught) |
| V3 a bad respawn spot is not reused | same | about 20 repeats (verifier) | the second catch goes to the spawn |
| sweep: floors reached, drops per floor, stubs, settle time, hop over rubble | `scenes/inn/tests/fall_sweep.gd` | flood y ≤ 68; stubs 10–13; settle 92–128 ms | see `test_fall_result.txt` |

## Gates for the M2 recheck (2026-12-11)

The 12-10 recheck said NO-GO (settle timing, the exported build's data path, captures 01 and 06, the house-stair step, the M3 control). Each gate fails before its fix (or with its control) and passes after it:

| gate | file | before / control | after |
|---|---|---|---|
| settle queue drains to the old full settle (strongroom door, balcony deck, a third fire; whole region, material and blame) | `scenes/inn/tests/test_settle_drain.gd` | `nocascade`: 6 cells differ (exit 2) | 0 cells differ, in one go and in 12 slices (gradual worst step 4.9–5.9 ms, 3/3) |
| settle time in the fall sweep (p99 ≤ 15 ms, worst ≤ 30 ms, over the whole run) | `scenes/inn/tests/fall_sweep.gd` | `oldsettle` door phase beside a 4-process CPU hog (exported build): p99 22.0 ms, worst 26.1 ms, 93 over 15 ms (exit 1; editor 4-thread hog: 51.4 / 63.8 ms); unbounded work-unit queue on `seed=777` under 4-process hog: worst 33.0 ms (`events` unit 25.2 ms, `rescan` 15.3 ms) | bounded work-unit queue: editor `test_fall` 1 min `seed=4242` door median 4.5 / p99 6.8 / worst 8.5 ms (whole run p99 7.9 / worst 12.5 ms); exported 3 seeds × 3 min beside a 4-process hog: all PASS, whole-run p99 8.0–8.3 ms, worst 12.1–25.4 ms (table below) |
| the session replays to the same hash (G5) with the queue | `scenes/inn/tests/gate_run.gd` | a wall-clock budget: hash differs (the settle depended on the CPU) | work-unit budget: same hash (`4f6bae27`, 39/39 PASS) |
| the regulars throw water (G3) after the step-up port and vertical fire targeting | same (`matter/fire_response.gd`) | spike step for NPCs or targeting unreachable ceiling fires (`y = 10.5 m`, `dy = 3.7 m > THROW_RISE_M 2.2 m`): 0 throws in 90 s (38/39 FAIL) | players-only `_step_over` + `_throw_target()` prefers fires within `THROW_RISE_M`: 1 throw after 20.0 s (`Marta`), 39/39 PASS |
| a body backing onto a wall behind it does not mantle; house 2005 backwards | `actors/player/tests/test_house_back.gd` | the 12-10 `_step_up`: 4 of 4 mantles; 2005 back ±4: mantles and steer-ins | 0 of 4; 7/7 up and down, 0 mantles |
| the exported build finds its data (including paths with spaces) and fails fast when `data/` is missing | `tools/release/stage_m2.sh <dir> [check]` (`core/data_root.gd`, `scenes/inn/inn_evening.gd`) | `nofailfast` / pre-fix without `data/`: hangs spamming `SCRIPT ERROR` Nil references until killed | staged & unzipped into `m2 spaced check/unzip check/REALM_M2`: sweep PASS (p99 8.1 / worst 12.0 ms); deleting `data/` prints "no data folder beside the game" and exits code 2 in 1.1 s with 0 script errors |
| extreme multi-zone arson settle scaling (8 simultaneous ignition zones, >200 spots, >1,000 bricks) | `scenes/inn/tests/test_settle_arson.gd` | `nofairsched`: 67 busy spots forcibly evicted, `regions_due` 1,711, `pending` 19,575 (exit 1) | 6/6 PASS: med 5.3 / p99 10.3 / worst 15.2 ms, `note_bricks()` max 2.34 ms, 0 forced evictions, 876 stubs dropped |
| F3 pause menu hides world prompts and floating 3D barks | `scenes/inn/tests/test_followups.gd` (`dialogue/ui/bark_label.gd`, `scenes/inn/pause_menu.gd`) | `keepbarks`: F3 fails (exit 1; floating 3D bark stays visible and clips behind pause modal) | 9/9 PASS: both HUD world prompt and floating 3D `BarkLabel`s hide while paused and restore on resume |
| M2 dialogue two-shot: your head under 20% of the frame, ≤ 10% of the speaker's head behind it | `scenes/inn/tests/test_m2_fixes.gd` | `oldshot`: fails `twoshot` (exit 1; up to 58% of the speaker's head behind yours) | 120/120 (your head ≤ 14.1%, the speaker's ≤ 10% hidden) |
| M3 nobody stays on a head: dead-centre drops (standing, walking under, crouched) and a seated regular | same | `noheadslide`: fails `heads` (exit 3; 1.43 m up; 126 of 150 frames on a head; 4 of 4 on Brannoc) | 4/4; also wedged under the tunnel's low ceiling (the frame's only contact was the ceiling: 0 head slides, 1.43 m up) |
| F4 the arrival view: no body within 5 m over 5% of the frame or 15% of its middle | `scenes/inn/tests/test_followups.gd` | `oldspawn`: fails (exit 1; Tobble 5.8% of the frame, 36% of its middle) | Tobble 4.0%, 9% |
| water ripples headless: no error | `rendering/water/tests/test_ripples_headless.gd` | 1 error (null RenderingDevice, line 151) | 0 |

### Exported build fall sweeps beside a 4-process CPU hog (2026-12-12)

All runs below used `REALM_M2.exe --headless --fixed-fps 60 -- --test-sweep` staged with `game/tools/release/stage_m2.sh` (`REALM_M2.exe`, `REALM_M2.pck`, `realm_voxel.windows.template_debug.x86_64.dll`, `realm_voxel.gdextension`, `data/`, `M2_PLAYTEST.md`) while a 4-process Python CPU hog ran continuously alongside (unzipped spaced-path check ran via `stage_m2.sh ... check`):

| run | seed | minutes | door settle (median / p99 / worst ms) | whole-run settle (calls / p99 / worst ms) | falls / uncovered / blocked / floating / stubs / respawns | result |
|---|---|---:|---|---|---|---|
| exported `_out` | 777 | 3.0 | 4.4 / 7.2 / 25.4 (9 over 15 ms) | 7,877 / 8.3 / 25.4 | 0 / 0 / 0 (6/6) / 0 / 0 (1,820 dropped) / 0 | **PASS** (exit 0) |
| exported `_out` | 4242 | 3.0 | 4.3 / 6.8 / 8.2 (0 over 15 ms) | 7,876 / 8.2 / 12.2 | 0 / 0 / 0 (6/6) / 0 / 0 (1,820 dropped) / 0 | **PASS** (exit 0) |
| exported `_out` | 90210 | 3.0 | 4.3 / 6.8 / 7.9 (0 over 15 ms) | 7,876 / 8.0 / 12.1 | 0 / 0 / 0 (6/6) / 0 / 0 (1,820 dropped) / 0 | **PASS** (exit 0) |
| unzipped (`m2 spaced check/unzip check/REALM_M2`) | 4242 | 1.0 | 4.4 / 6.7 / 8.1 (0 over 15 ms) | 4,276 / 8.1 / 12.0 | 0 / 0 / 0 (6/6) / 0 / 0 (1,820 dropped) / 0 | **PASS** (exit 0) |
| missing-data gate (`m2 spaced check/no data check/REALM_M2`) | 777 | — | — | — | prints `"no data folder beside the game"`, 0 script errors | **PASS** (exit 2) |
| control `oldsettle` (`phases=door`) | — | door | 8.7 / 22.0 / 26.1 (93 over 15 ms) | 702 / 21.9 / 26.1 | `SLOW SETTLE` (p99 22.0 > 15 ms) | **FAIL as intended** (exit 1) |

Captures under `captures/` are gitignored (`captures/*` except `captures/showcase/`), so the M2 captures are not committed.
