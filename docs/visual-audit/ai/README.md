# AI track: visual audit (rounds two and three)

Branch `claude/overhaul-ai`. Every image in `after/` was taken from the real Living Valley scene
(`game/scenes/valley/living_valley.gd`, launched as the game launches it) by
`game/ai/tools/capture_ai.gd`, windowed at 1920x1080, High quality, seed 1, Radeon RX 9070 XT, and reduced
to a 256-colour palette PNG as the baseline is. The tool sets the hour, moves the hero and a free camera and
saves the frame; it stages no actors. To keep the subject in view it measures each candidate view in the
frame itself (the subject drawn and then hidden for one frame, only for that measurement), because voxel
trunks and canopies have no collision a ray could test. Baselines are in `before/`. Every image listed here
was opened and looked at.

## Round three (branch head; see "Gates, round three")

The owner took the PC back during this round: the lead stopped every windowed Godot. The PC session left a
"WIP ... unreviewed" commit (`edc2a5a`); on 2026-12-16 the lead handed the headless rest to a cloud lane, which
reviewed the round's code, finished it and ran the gates on Linux (Godot 4.8-beta5 headless, a 4-core runner
shared with up to 7 other agents). Everything below was built and tested headless; **the windowed gates are owed**
(listed at the end of this section).

| Item | What was done |
|---|---|
| 1. AI frame spikes | The spikes were rig builds. A resident's figure is look + rig description (~7 ms of GDScript headless, 20-45 ms in the lead's windowed run) + the bake; residents built one a frame for ~20 frames after load, and road traffic built every group in its 160 m ring in one frame (252 ms). New `game/ai/crowd_rig_factory.gd`: descriptions are made on one `WorkerThreadPool` task (the culture tables, shared palette and armour ramps are filled on the main thread first, so the worker only reads), and at most **one** finished description a frame becomes a `CrowdRig` on the main thread (the part that needs the scene and the RenderingServer), shared by residents and traffic. All 19 residents are queued at setup, nearest first; a road group is queued when it is within 200 m and drawn once all its people are built. `AiDirector.tick` times itself by part (`perf_summary()`: worst tick and what it did, per-part ms, ticks over 8/16/33 ms, notes of slow ticks); `route_perf.gd` writes it for every path (`ai_director`) and since load (`ai_since_load`); `test_valley_soak.gd` gate SOAK-09 fails the real-time soak on any AI tick over 33 ms. `game/ai/tools/bench_rig_build.gd` times the three parts of a build headless. |
| 1b. Route spikes (cloud) | The tick bench (item 8) found the next spike after rig builds: a resident setting out at a schedule change asks `TownNav.find_path`, a visibility-graph A* that tested every corner pair against every box on every route, ~5-10 ms busy a route, and several people set out on the same minute. `game/ai/town_nav.gd` now keeps each corner pair's answer for the run (asked one way, the same test, so every route is identical: R3-PERF-03, 132 of 132) and skips boxes whose bounds a segment does not touch before the exact oriented test. Dawn-walk ticks with a route in them dropped out of the slow-tick list. |
| 2. Wolves fight readability | The fight capture now walks the hero up the Deepwood trail (open sky over the path, no field fence) at 12:30, chooses the camera while two wolves circle him, measured in the frame (subject share 5-40 %, trunks and canopies are not in front), and keeps it for the lunge. The den anchor itself is World's (filed). |
| 3. LIFE-04 | At the 30-minute day the walk from the homes to the wayside shrine is ~100 m, about 55 in-game minutes: Ser Aldric and Rowan Ash, due to kneel at 08:30, were 50 and 65 m short at 09:00. Both now set out at 07:30 (`belorgard_residents.json` override, DAY.md and golden.json regenerated; the four sample hours are unchanged, 76/76). Headless: LIFE-04 passes with awake 15, at their place 15 (was 11 of 12 in World's README). |
| 4. Furniture at the lens | Every seat, table and standing good the AI places gets a box collider (one `StaticBody3D`, layer 1, mask 0: the third-person probe's mask) from the model's own bounds: 36 boxes. Bodies are `CrowdRig`s in the `voxel_rig` group on the rig material, which is what the camera's actor fade looks for. |
| 5. Crickets at noon (ambient caption hour) | The caption came from `game/audio/soundscape/spatial_acoustics_director.gd`: its diurnal layers read the weather sim's snapshot `hour`, which stays at its start value (0) in the Living Valley. New `hour_source` Callable wins over the passed hour and the scene is re-evaluated when the hour turns; `AiDirector` binds it to its clock (which follows the AtmosphereRig) and unbinds on teardown. Gated by R3-CAPTION-01 (no crickets layer or caption at noon with the snapshot stuck at 00:00; they come in at 23:30; unbound, the passed hour still rules) and R3-CAPTION-02 (bound in the live valley, follows `set_hour`, re-evaluates on the hour). |
| 6. Wildlife reactions | Arrow impacts: `ValleyCombatEncounters.projectile_landed(at)` (every player arrow or spell bolt, hit or miss) -> `WildlifeHerds.notify_arrow_impact`: everything within `arrow_impact_flee_m` (8 m) bolts, its herd after it. Carts: deer within `cart_wary_m` (10 m) of a moving cart lift their heads, turn to it and graze again once it has passed. LIFE-17 (unit) and R3-WILD-01 (through the live valley's projectile path and the director's cart feed). |
| 7. Weak frames | Market: World's round-two layout moved the stalls from round the cross to five round the square, so the AI's keepers stood where no stall was. The market anchors now follow `valley_site_plan.gd` stall_a..e (keeper 0.75 m behind the counter, customer 1.4 m in front, two browse spots per stall); the AI's extra crates beside keepers are gone (World's stalls carry stock; LIFE-14's goods floor is 7, the serving board and granary bay). The capture frames the square and the keeper from the customer's side. Boar `_b`: the view picker rejects views where the subject's pixels average under 0.16 luminance. Tavern close-up: measured view at 6.5 m instead of a fixed 5.5 m pose. |
| 8. Tick-cost budgets (cloud) | New `game/ai/tests/test_ai_round_three.gd` (core list) drives the real valley's `AiDirector.tick` at 60 Hz through load and five scenes, the clock at the sky's pace (30-minute day), and prints `AI_TICK_BENCH {json}` (per phase and per part: mean, p50, p95, p99, max). The runner is shared, so the parts are timed on a busy clock (`AiDirector.perf_cpu_clock`, `thread_busy_usec()`: wall time minus the run-queue wait Linux books in `/proc/thread-self/schedstat`); wall time is printed beside it. Numbers in the gate table below. |
| 9. Q10 settled (cloud) | `test_ai_round_three.gd` on the live valley: R3-Q10-01, all three watchtower bandits are built with role `bandit` and `gear_kit` `outlaw` (the rig description's kit, and the one `GearLayers.npc_kit_for` gives that look); R3-Q10-02, 40 s at the camp with the guard up half the time: every enemy blow on the hero is swept (`swept_blows` = events), every one that is not a dodge arrives as the hero's own `RigActor.hit_taken` with him as target and an `EncounterActor` as attacker (21 of 21), his guard answers (blocked, parried), and `living_valley.gd` never calls the old rule path `try_player_block_or_parry`. The AI README was right; Camera :115 and Feel :98 describe the code before round two. |

Review of the WIP (cloud): the code was sound; fixed: a doc comment of `SpatialAcousticsDirector.tick` had been
pushed onto the new `_real_hour`; `WildlifeHerds` counted one animal once per arrow in the same tick (telemetry);
`perf_summary()` now says what the worst tick did (`max_note`), which is how the route spike was found. Left as
is (noted): `CrowdRigFactory.forget` has no caller, so a road group's finished descriptions wait in the factory
until it comes back into range (at most 12 groups x 4 people).

Decisions (cloud): the headless tick gate is on percentiles (p95/p99), not on the single worst tick, because the
shared runner stalls a thread for reasons no clock can subtract (page-cache eviction under memory pressure: one
run booked a 222 ms traffic tick that no other run came near); the 33 ms worst-frame gate stays windowed
(SOAK-09, `route_perf`). `test_ai_round_three` goes in the core list although it boots the valley (~3-4 min),
because RULES puts new logic gates there.

### Gates, round three

Linux headless (cloud, 2026-12-16), before and after merging integration `799aa17` (WS4 clock, WS8 dungeon, WS11).
After the merge: core 28 tests, 26 passed in the full run; `test_release_readiness` was OOM-killed (exit 137, the
runner's memory cgroup, other agents' Godots) and `test_release_flow_probe` crashed once (exit 139); both passed
when rerun alone (299.6 s and 89.2 s): 28/28. `test_ai_round_three` 9/9 (steady p50 1.59, p95 2.18, p99 2.47 ms;
with a build p95 7.65 ms), `test_valley_life` 17/17, `test_valley_soak` x5 9/9 (SOAK-09 counted: worst 32.4 ms),
`data_tools_ci` 54/55 (only `fork_drift doc check`: the lead regenerates FORK_DRIFT.md at merge, not committed
here), `overhaul_checks_ci` OK (report-only, `road_vignettes` FAIL as before). Before the merge:

| Gate | Number | Result |
|---|---|---|
| `test_ai_round_three.gd` (new, core) | 9/9: R3-CAPTION-01/02, R3-PERF-01/02/03, R3-WILD-01, R3-Q10-01/02, R3-99 (0 errors, 0 orphans) | Pass |
| AI tick, busy clock, 21,150 ticks at 60 Hz | Ticks without a rig build: p50 1.75 ms, p95 2.42, p99 2.94 (gate 4 / 8). By part over all ticks: residents p50 0.80 / p95 1.28 / p99 1.62 ms; traffic 0.46 / 0.75 / 0.94; wildlife 0.37 / 0.51 / 0.64; barks 0.05 / 0.09 / 0.13. Busiest scenes: dawn walk 05:30-09:00 (15,750 ticks) p95 2.41, market noon p95 2.77, tavern 19:00 p95 2.55; midnight p95 1.35. Ticks with a rig build (30 in the run, never two in one tick): p50 8.0, p95 10.0 ms (gate 16), the build itself ~6-8 ms here. Plain wall time on the loaded runner: p50 2.0, p95 10.1 ms | Pass |
| Worst single tick (reported, not gated headless) | Busy clock, four sky-paced runs (the first two before the route fix was complete): director worst 33.1, 36.2, 18.3, 225.6 ms; ticks over 33 ms 1, 1, 0, 1 of 21,150. The 18.3 ms run's worst is the first tick after load (2 routes, 1 rig build, the first wildlife pass); the 225.6 ms tick is one traffic tick in one run that no other run came near (runner stall). The 33 ms gate is owed windowed | Owed (PC) |
| Town routes | 33 boxes, 131 open corners; 132 zone-to-zone routes identical cached vs cold; busy ms a route cold p50 3.0 / p95 8.5, cached p50 1.3 / p95 5.8 | Pass |
| `test_valley_life.gd` (headless) | 17/17 (LIFE-04: awake 15, at place 15, peak walking 11, in wall 0; LIFE-17 arrows, carts, 36 colliders; LIFE-11 0 errors, 0 orphans) | Pass |
| `test_resident_schedules.gd` (schedules 76/76) | 13/13 (1728 half-hours match golden.json) | Pass |
| `test_valley_soak.gd` (headless, x5) | 9/9: 300 s, 6473 frames, 132 s in combat, 49 wind-ups by 6 enemies, enemy blows parried 4, blocked 2, guard broken 1, dodged 2, hit 10 (19 swept); peak 1 caption, peak 53 AI meshes; SOAK-09 counted only (x5 ticks): worst 72.5 ms, the first tick after load; 0 errors, 0 orphans | Pass |
| `data_tools_ci.sh` | 55/55 (`ui_art tests` now passes too) | Pass |
| `overhaul_checks_ci.sh` | OK (report-only); rig_scale PASS; `road_vignettes` FAIL (World's, unchanged: 5/6 roads, longest bare stretch 166 m), gear_clearance / ground_confetti / perf_budget / ui_layout NEEDS_PC | Pass for the job |
| `run_godot_headless_ci.sh` (core, Linux twin of `-Profile core`) | 24/24 (6 Python lints, 18 Godot suites incl. `test_ai_round_three` 196 s) | Pass |
| FORK_DRIFT | `fork_drift.py --write-doc docs/FORK_DRIFT.md`: no change | Pass |

**Owed (windowed, stopped by the lead while the owner uses the PC):**

- `route_perf.gd` paths with the new `ai_director` rows: no AI tick over 33 ms, 60 FPS 1% lows
  (`godot --path game --script res://tools/visual_audit/route_perf.gd -- out=<dir> --saves-root=<dir>/saves --prefs-dir=<dir>/prefs route=0 scenes=0`,
  then read `ai_since_load` and each row's `ai_director` in `perf.json`: `max_ms` <= 33, `over_33ms` 0;
  `max_note` says what the worst tick did). Expected from the headless bench: p95 well under 3 ms; the
  worst tick is the first after load or a rig build.
- The bench on the PC for comparison (no Godot else running):
  `godot --headless --path game --script res://ai/tests/test_ai_round_three.gd`, copy the `AI_TICK_BENCH` and
  `AI_NAV_BENCH` lines; the headless worst tick there is the number to hold against 33 ms.
- The 5-minute windowed soak (`test_valley_soak.gd -- real`): 0 errors, 0 orphans, SOAK-08 block/parry/dodge, SOAK-09.
- Captures re-judged (`capture_ai.gd`): `market_1000_stalls_open` and `market_1000_vendor_calling` (new stall
  layout), `combat_wolves_flank_and_lunge_windup`, `wildlife_1200_boar_b`, `tavern_1900_close`; the images in
  `after/` are still round two's and the market ones show the old stall spots.
- The camera sweep (`actors/player/tests/camera_sweep.gd`, windowed) to confirm 0 frames inside `SeatsAndTables`.
- Frames for the new reactions (by eye, `capture_ai.gd` or the live game, 1920x1080 High): a deer herd bolting
  from an arrow that lands short of it (Belorgard terraces, 08:00, hero 25 m off, sneaking, one arrow 3 m in front
  of the nearest hind); a hind with its head up turned to a passing cart on the east highroad (10:00, camera 12 m
  off the verge). The noon square with no "[Crickets chirp...]" caption and the same spot at 23:30 with it.

**Merge notes (cloud):**

- `game/ai/valley_residents.gd`: `claude/cloud-ws6-magic` adds `external_hold` right after `reseats`, where this
  branch adds `_fs`; a textual conflict, keep both. Its `_tick_agent` change does not touch this branch's lines.
- `game/ai/road_traffic.gd`: this branch changed `setup`, `teardown`, `tick`, `_draw_group`, `_build_people` and
  added `_person_role`, `_look_person`, `_request_people`, `vehicle_points`, `frame_note`. `claude/cloud-ws7-economy`
  had not touched the file when checked (its pushed head `3edc17b` and its worktree); if it lands first, merge by
  function.
- `game/tools/visual_audit/route_perf.gd`: this branch changed `_finish`, `_sample`, the head of `_valley_perf`
  and added `_ai_director`; `claude/cloud-ws4-clock` appends `_rollover_perf` after `_valley_perf` and
  `claude/slice-ws9` changes `_initialize`, `_run`, `_valley_route` and adds functions: different functions,
  adjacent hunks possible at `_initialize`/var blocks.
- `game/audio/soundscape/spatial_acoustics_director.gd` (`hour_source`, `_real_hour`, `tick`, `set_environment`),
  `game/scenes/valley/valley_combat_encounters.gd` (signal `projectile_landed`, one emit in
  `register_projectile_hit`), `tools/ci/run_godot_headless_ci.ps1` (one row in the AI block of the core list).
- No edit to `living_valley.gd`, `valley_world.gd`, `world_hud_orchestrator.gd`, `launcher.gd` or `main_menu.gd`.
- The branch merged `origin/claude/cloud-toolchain` (`26e5cfc`, Linux toolchain) as RULES ask.

## What changed (round two)

| Before (Phase 0) | After |
|---|---|
| Five villagers on looping routes, clock stuck at hour 0 | 19 named Belorgard residents on a daily table (`data/ai/belorgard_schedules.json`): they sleep, walk to work, hammer, sell, pray, drill, sit, drink at the tavern, keep watch with a lantern |
| Two wagons looping the east road | 12 road groups on four roads: carts and a four-wheel tilt wagon built from the voxel models (wheels on the hub markers, axle at z = 0), mules, pilgrims, travellers, patrols; groups stop at wayside vignettes (milestone, shrine, campfire, signpost) |
| No wildlife but the stags | Deer, rabbits, songbirds, crows, boar sounders and foxes on walk, peck and alert frames, one MultiMesh per model; they go wary, then bolt, at a distance set by the player's gait |
| Enemies on a hand-made state machine, hits by distance | Bandits, Ser Aldric and the recruits are `RigActor` bodies on `ActionFSM`; swings are swept by `HitSweeper` and land through the hero's own `RigActor.receive_hit`, so his block, parry window and dodge i-frames answer them. Bandits wear the outlaw kit. Lock-on, telegraphs and melee read `get_lock_on_candidates(slot)` |
| Captions stacked three deep with role ids | One caption at a time with the speaker's name; a line from within 6 m is written over the speaker's head instead |
| Stand-in boxes for every prop | 79 voxel models (`data/ai/voxel_props.json`, `tools/ai_props/`): animals, carts, wagon, furniture never stretched, crates, barrels, baskets, held tools; each baked to one mesh, MultiMesh where repeated |

Round three (this handover): foxes are a pair or one alone in 10% of wildlife cells (seed 1 had one fox in
the valley); the rabbit's eyes moved to the sides of the head (it wore a black mask seen from the front);
the capture tool finds a view the subject is actually seen from. The market's stall keepers and customers now
stand at World's three stalls round the market cross (`data/ai/belorgard_places.json`; the AI anchors had
been 20 m east of where World builds the stalls), and a fourth keeper works beside a taken stall instead of
inside its keeper.

## Gates (at `210588c` code; docs only after it)

| Gate | Number | Result |
|---|---|---|
| Zero script errors and zero orphans in a 5-minute windowed valley run with a fight in which the hero blocks, parries and dodges | `test_valley_soak.gd -- real`, windowed, real time: 8/8. 300 s, 37544 frames, 138 s in combat, 44 wind-ups by 6 enemies, 56 hero swings; enemy blows blocked 5, parried 2, dodged 5, hit 24 (36 swept, 5 dodges started); 0 script errors, 0 orphans. Two earlier attempts died at boot (exit 139, before the scene loaded) while another track's Godot was running | Pass |
| Schedules 76/76 at the four hours | `test_resident_schedules.gd` 13/13 (76 of 76 cells match `docs/ai-schedules/golden.json`), `test_valley_life.gd` 16/16 | Pass |
| Every enemy telegraph at least 0.40 s | 14 attacks in `data/ai/combat_enemies.json`, shortest 0.40 s; `data/monsters/archetypes.json` wind-ups all at least 0.40 s (`ai_combat` tests); shortest played in the windowed soak 0.42 s; `test_combat_brains.gd` 17/17 | Pass |
| At most one caption on screen | Peak 1 in every frame of the soak (3 shown, 8 refused); AI drew at most 53 meshes; LIFE-16: a line over a head keeps the strip empty | Pass |
| Character draw calls at market peak inside 60 | 12:00 on a market day (day 727), no other Godot running, mean of 20 frames: AI characters 47 from the square, 55 inside the stalls; combat NPCs 10; whole frame 305 and 280 (under 350) | Pass |
| `ai_props` checker and tests | 79 models, 2 assemblies, 0 errors; 222 tests; export up to date | Pass |
| Live combat | `test_overhaul_p6b_live_combat.gd` 10/10 | Pass |
| `data_tools_ci.sh` | 54 of 55 (`ui_art tests` fails, UI's) | See "What still fails" |
| `overhaul_checks_ci.sh` | OK (report-only); `road_vignettes` FAIL (World's), three checks NEEDS_PC | Pass for the job |
| `run_godot_headless_ci.ps1 -Profile core` | 21 of 21 steps pass (5 Python lints, 16 Godot suites incl. `test_freed_arrow_regression`, `test_resident_schedules`, `test_combat_brains`) | Pass |

## The images

| Image | What it shows | Judged |
|---|---|---|
| `square_0600.png`, `square_1200.png`, `square_1800.png`, `square_0000.png` | The baseline square pose (`before/07_belorgard_square`, `before/x60_square_midnight`) at the four hours: the night watch going off at dawn with the first risers, a quiet noon square (the crowd is at the stalls to the east), the guard change at dusk, the watch's lantern at midnight | Holds. Noon from this pose shows one person; the market itself is in `market_1000_stalls_open` and `town_1200_high` |
| `town_0600_high.png` ... `town_0000_high.png` | The same four hours from above the market cross | Holds; midnight is dark, as it should be |
| `road_1000_wagon_wheels_close.png` | The tilt wagon on the east highroad with its walkers; the wheels on their hubs | Holds |
| `road_1000_traveller.png` | Two travellers (Leofa Garth, Una Hollis) walking the highroad past the farm terraces | Holds |
| `road_1300_travellers_stopped_at_milestone.png` | Two travellers stopped at the highroad milestone | Holds; the milestone is World's model |
| `road_1000_cart_and_carter.png` | A carter's cart and donkey by the west river bend | Holds |
| `wildlife_0800_deer_grazing.png`, `wildlife_0800_deer_bolting.png` | Hinds grazing by the terraces, then one bolting from the sprinting hero | Holds; grazing has a birch trunk in front |
| `wildlife_1200_boar.png`, `_boar_b.png` | A sounder rooting in the pinewood: tusks, bristled ridge | `boar` holds; `_b` is dark under the canopy |
| `wildlife_1200_fox.png`, `_fox_b.png` | A fox trotting on the quarry road verge, close and then far | Holds |
| `wildlife_1200_crow.png`, `_crow_b.png`, `wildlife_1200_rabbit.png`, `_rabbit_b.png` | Crows pecking in the wood edge; a rabbit sitting in the long grass | Holds |
| `wildlife_1200_wolf_pack_at_the_den_a/b/c.png` | The pack at the den in the deepwood: grey, yellow-eyed, one close with the others beyond | Holds; the den is shaded, so they read dark rather than pale now |
| `combat_bandits_alert_before_first_attack.png`, `combat_bandit_windup_light_slash.png` | The alert beat at the watchtower camp, then one bandit's wind-up with the telegraph bar and ring | Holds |
| `combat_bandit_camp_midfight_1.png`, `_2.png` | The hero with his guard up against bandits in the outlaw kit (hide jack, rag sleeves, rusted spaulder, buckler) | `_1` holds; in `_2` the strike-colour telegraph ring covers the bandit's chest (filed, Feel) |
| `combat_wolves_flank_and_lunge_windup.png` | A wolf crouched to lunge with its ring closing, the hero at the fence | Weak framing (the fence is in front); kept as the only lunge frame |
| `yard_1200_drilling_recruits.png` | Ser Aldric with three recruits drilling with wasters, the pells beside them | Holds |
| `market_1000_stalls_open.png` | World's three stalls round the market cross at 10:00, keepers and customers at them | Holds |
| `market_1000_vendor_calling.png` | Maelis Coin at her stall with her basket, from the customer's side | Holds; she stands at the stall's open side, not behind the counter |
| `perf_market_peak_1200.png` | The square pose the perf numbers were taken from, market day noon | Holds |
| `forge_0930_smith_at_the_anvil.png`, `shrine_0900_kneeling.png`, `well_1200_bench_and_children.png`, `tavern_1900_benches.png`, `tavern_1900_close.png`, `caption_one_line_real_name.png` | Town life at work spots; the caption is Goodwife Annis Oatley's greeting at a stall | Hold, with the limits below; `tavern_1900_close` is crowded at the lens |

Dropped in this pass: `road_1000_wagon_and_pair` (no clear line: the camera sat inside a hedge and the frame
is black) and `night_0000_watch_with_lantern` (the watch is not in frame; `square_0000` shows him with his
lantern instead).

## What still fails or is weak

- **`data_tools_ci.sh` 54 of 55.** `fork_drift doc check` passes after the refresh in `dfe95d7`.
  The one left: `ui_art tests` (`menu_gilt/card_selected.png` does not match its generator; the file is
  byte-identical to `claude/overhaul-integration` `c147d69`, UI's).
- **The wind-up pose of a bandit's overhead cut brings his arm and blade across his face**
  (`combat_bandit_camp_midfight_1.png`). The pose is the moveset's (Feel/Gear); filed.
- **The strike-colour telegraph ring** reads as a cream disc round the chest from the side
  (`combat_bandit_camp_midfight_2.png`). Feel's VFX; filed.
- **The tavern evening is outdoors** (no interior); **wolves at the den are dark under the canopy**.
- **Roads have long bare stretches** (`road_vignettes` FAIL, World), so travellers stop rarely.
- **The noon square from the baseline pose is quiet**: the residents are at the stalls and the well, out of
  that frame.
- **Voxel trunks have no collision**, so a camera ray cannot see them; the capture tool measures in the frame
  instead (filed with World).

## Old code deleted

Round one: `legacy_brains`, `_tick_humanoid_fighter_legacy`, `_tick_wolf_legacy`, the stag constants
(248 lines, `valley_combat_encounters.gd`); `legacy_townsfolk`, the five route-walkers, the two looping
wagons (146 lines, `valley_world.gd`). Round two: the box stand-in meshes for animals, carts, furniture and
tools (replaced by the voxel models); in `living_valley.gd` the valley's own enemy-damage, block-stamina and
stagger handling (`RigActor.receive_hit` does it) and `_refresh_camera_probe_exclude` (hit bodies are on
layer 5 only). Kept: `session_config.ai_stack = false` runs the valley with no AI population;
`ai_bark_labels = false` sends every line to the strip.

## Checks

- Headless AI suites (round two): `test_freed_arrow_regression` 9/9, `test_resident_schedules` 13/13,
  `test_combat_brains` 17/17, `test_valley_life` 16/16, `test_overhaul_p6b_live_combat` 10/10,
  `test_valley_soak` (x5) 8/8. Round three (Linux headless): `test_ai_round_three` 9/9, `test_valley_life` 17/17,
  `test_valley_soak` (x5) 9/9, the rest unchanged.
- CI lists (`tools/ci/run_godot_headless_ci.ps1`): the first three and `test_ai_round_three` in `core`,
  `test_valley_life`, `test_overhaul_p6b_live_combat` and `test_valley_soak` in `full`.
