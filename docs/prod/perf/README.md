# P1 perf: loads, the Flagon's door, the loading card, the square

Lane `claude/prod-perf`. It starts from integration `f82d09c` and has merged `900cf90` and `190c29a`. It answers the
owner's playtest note: "it lagged really long on world load/entering tavern, which caused more ui issues and was a
little crowded (waypost in the middle too?)".

Every number here comes from the real game, windowed at 1920x1080 on the High preset, on an AMD Radeon RX 9070 XT,
using `tools/visual_audit/door_perf.gd` and `route_perf.gd`. Other lanes were running headless jobs on the same PC at
the same time, so treat the fps figures as lower bounds.

## What changed

1. **The valley is parked, not rebuilt, behind the Flagon's door** (`scenes/world_parking.gd`, `RealmLauncher`
   `park_valley_at_door`).
   - When the player walks in, the valley stays in the tree, made inert:
     - process DISABLED, so its bodies leave the physics space;
     - hidden;
     - its WorldEnvironment detached;
     - its cameras and listeners un-current;
     - its navigation disabled;
     - its nodes taken out of their groups.
   - Walking back out unparks the same valley. FlagonDoor then moves its clock on by the minutes spent inside and
     stands the player on the forecourt, as a rebuilt valley does.
   - No travel snapshot is written on the way in. That write took 3.1 s.
2. **The inn is kept warm.**
   - After the first visit the Sunken Flagon is parked too. Each later entry calls `InnEvening.reenter_interior`,
     which brings the clock, spawn and camera up to date and re-seeds the journey's purse (ws7b).
   - `prewarm_inn` builds the inn behind the New Journey / Continue loading card, so even the first door-in needs no
     build.
3. **Freeing a valley no longer costs 2.5 s.** `VoxelOverworld` frees its FloraCollision shapes from the last index
   down, so the cost is linear instead of O(N²). The valley's teardown went from 2.55 s to 106 ms.
4. **A loading card** (`ui/loading_veil.gd`):
   - **When it shows:** before every player-facing swap: New Journey, Continue/Load, the door both ways, and carriage
     travel. Each of these takes more than 1 s, so the player sees the card instead of a frozen frame.
   - **Look:** the menu_gilt palette on a dark ground with a warm vignette. The title (IM Fell English SC) sits
     between gilt rules, with the place line, an italic line or one of 8 tips, and a gilt progress rule.
   - **Input:** while the card is up, it swallows input. When it lowers, it flushes buffered events and releases held
     actions, so nothing opens twice from keys pressed during a hitch.
   - Headless runs stay synchronous and never see the card.
5. **Declutter:**
   - The Realm Travel waypost has moved from the crossroads centre, at world (-1.5, 1.5), to the north verge of the
     East Caravan Highroad at the square's east edge, (23.5, -7.75). That is where the road leaves the village.
   - There is no waypost inside the Sunken Flagon any more. Its placement returns `travel_by_door`; F7 still opens
     the routes.
   - Four pieces of filler have left the square: `handcart_n`, `crates_square`, `crates_stall_e` and `bunting_64`.
     This opens the line from the Flagon's door to the fountain and the north half of the square. The stalls,
     vendors, fountain and the other bunting stay. The removed props are still planned and are dropped at the end of
     `ValleySitePlan.compute()`, so every other seed and clearance is as before.
6. **Measuring:**
   - `living_valley.ready_timings`, `valley_world.build_timings` (now including `ow_terrain/water/dressing/flora_ms`)
     and `launcher.last_swap_timings`.
   - `door_perf.gd` takes these options: `walk=`, `doors=`, `cont=`, `shots=`, `freeprobe=1` and `square=1`.
   - `route_perf.gd` has a new `long=<s>` option: the square for that many seconds, then the highroad and Deepwood for
     as long again.

## Before and after, per transition

Time to the first frame of the new place, in ms.

- Before: `perf_prod/before_doors1` and `before_doors2`, both cold shader caches.
- After: `after4` is the cold run, the first in the lane's own APPDATA. `after5` is warm, and its numbers are the ones
  to quote.

| Transition | Before (frozen game frame) | After, warm (behind the card) | Target |
|---|---|---|---|
| New Journey → valley | 18 235–19 030 | 29 377 (22 175 valley + 6 395 inn prewarm) | ≤30 000 cold |
| Valley → Flagon door → inn, first time | 11 515–17 384 | **552** (swap 25) | ≤1 500 |
| Inn → door → valley | 16 731–16 756 | **462** (swap 83, unpark 17) | ≤1 500 |
| Valley → inn, second time | 10 141–10 418 | **390** (swap 22) | ≤1 500 |
| Inn → valley, second time | 16 951–17 047 | **533** | ≤1 500 |
| Title → Continue → valley | 19 484 | 25 337 (18 014 valley + 4 880 inn prewarm) | ≤12 000 warm (**not met**) |

- **Cold run** (`after4`): New Journey 30 813, door in 734, out 501, in 390–505, out 676, Continue 30 926.
- **Where the time went, before:**
  - The door-in was the inn build (10.6 s cold / 4.7 s warm), plus freeing the valley (about 5.4 s, 2.5 s of it
    flora collision), plus the snapshot write (3.1 s).
  - The door-out was a full valley rebuild.
- **Valley build now** (warm, `after5` New Journey), 16.4 s in all:
  - prepare_field 1 454
  - terrain_collision 525
  - overworld_and_nav_boxes 9 325 (dressing 4 038, terrain 2 107, flora 2 120, water 410)
  - environment_lighting_dungeon 3 748
  - Outside world_build: session_boot_and_load 1 616, hud_and_pause 1 456, economy_binding 288.
  - These are the costs left for a ≤12 s warm load (see "Not finished").
- **The inn build** (behind the card now): 4.8–6.0 s. Of that, world_mesh is 2.0–2.2 s and people 1.3–1.4 s.

## Frames after loads (10 s walk samples, warm `after5`)

- **Valley after each load:**
  - 1% low 20.9–37.2 fps
  - max frame 31–90 ms
  - 0 frames >100 ms
  - 190–197 draw calls
- **Inn:**
  - 1% low 13–14 fps
  - about 905 draw calls
  - 1 frame >100 ms after each entry: 106 ms at 4.0 s on the first entry, 132 ms on the first frame of the second.
    Both show `pipelines 4/0/74`, which points to shader pipelines still compiling, not to the build.
- **Cold run:** 7 frames over 100 ms in the first 5 s of the first door-in, 112 ms at the New Journey's first frame.
  All of them were pipeline compiles.

## Five-minute walks (`perf_prod/long1`, route_perf `long=300`, 1920x1080 High)

| Walk | Seconds | fps avg | 1% low | p95 ms | Worst ms | >33 ms | Draw calls p50 / max |
|---|---|---|---|---|---|---|---|
| Belorgard square (circle, camera orbiting) | 300 | 86.4 | 36.5 | 16.2 | 57.4 | 48 | **237 / 331** |
| East highroad at 8 m/s | 150 | 104.5 | 31.9 | 13.1 | 97.7 | 46 | 156 / 262 |
| Deepwood trail | 150 | 81.7 | 30.6 | 19.7 | 133.9 | 31 | 183 / 220 |

- The worst frames read as "since last proc: post 31–46, phys 34–55". The time goes between the end of drawing and
  the next physics step. GPU time is only 8–10 ms and process time is 15–22 ms.
- The 1% lows of 30–37 fps miss the 60 fps target.

## Frames

- `after_card_new_journey.png`, `after_card_door_in.png`: the loading card.
- `after_door_in_first_frame.png`, `after_door_out_first_frame.png`: the card fading out over the new place.
- `before_town_map_waypost_centre.png`: the town map before; the red dot is the waypost at the crossroads.
- `after_waypost_by_the_road.png`: the waypost on the highroad's verge at the square's east edge.
- `after_square_from_flagon.png`, `after_square_from_east.png`: the square after the declutter.

## Determinism

- **Unchanged:** the Chronicle, people and travel goldens.
  - test_world_grammar 49/49 (the golden plan)
  - test_wave9_realm_travel 36/36
  - test_flagon_door 12/12
  - test_valley_ground 16/16
  - test_landmarks_dry 55/55
  - test_tavern_interior 60/60
- **Changed on purpose:** the town's craft and dressing. Four props have left the square, so the town chunk's mesh, and
  with it any digest of the dressing, differs from `f82d09c`. This is the owner's declutter. The site plan's seeds and
  clearances for everything else are unchanged.
- **The waypost** is not part of any landscape digest.
- **Census budgets:**
  - The inn census no longer expects a waypost: `min_baked_parts` is now 200 (the waypost's 70 parts are gone), and
    the waypost's focus keys are dropped.
  - The valley census passes, 17/17.

## Gates

Each gate lists its numbers; see the lead report for the last run.

## Not finished

- **Warm load ≤12 s (Continue): not met. It is 25.3 s.**
  - The obvious next step is an in-process cache of the VoxelOverworld and the landscape builder across a return to
    the title, keyed by seed and biome. That would save about 9–10 s. It carries a mutation risk from CraftCellPatch
    (the burnt granary).
  - Next would be the 3.7 s of environment and lighting, and hud_and_pause at 1.2–1.5 s.
- **The inn prewarm adds 4.9–6.4 s to New Journey and Continue.** It keeps New Journey under 30 s (29.4 s warm) but
  only just (30.8 s on the cold run).
- **The card is static during the blocking build.** The main thread is busy, so the progress rule does not move. It is
  a styled card, not a frozen game frame, but it is not animated.
- **1% lows ≥60 fps at 1080p High: not met.**
  - Valley: 30–37 fps over 5 minutes.
  - Inn: 13–27 fps, at about 905 draw calls.
  - The gap between draw end and the next physics step needs a profiler pass.
- **Frames >100 ms right after a load** are pipeline compiles (see above). The second door-in still compiles 74
  surface pipelines. A pipeline prewarm behind the card has not been done.
- **Rig and resident builds** are not yet spread across frames. With the inn kept warm they no longer sit on the door.
