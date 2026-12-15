# AI track: visual audit

Branch `claude/overhaul-ai`. Every image in `after/` was taken from the real Living Valley scene
(`game/scenes/valley/living_valley.gd`, launched as the game launches it) by
`game/ai/tools/capture_ai.gd`, windowed at 1920x1080, High quality, seed 1, Radeon RX 9070 XT. The
tool sets the hour, moves the camera and saves the frame; it stages no actors. Baselines from Phase 0
are in `before/`. Each image listed here was opened and looked at.

## What changed

| Before (Phase 0) | After |
|---|---|
| Five villagers on looping routes, none with a task; clock stuck at hour 0 | 19 named Belorgard residents on a daily table (`data/ai/belorgard_schedules.json`): they sleep, walk to work, hammer, sell, pray, drill, fetch water, sit on benches, drink at the tavern, keep watch with a lantern |
| Two wagons looping the east road | 12 road groups on four roads (carters with carts, pack mules, pilgrims, patrols, a messenger) that turn round at the ends, stop for the player and avoid the bandit camp and wolf den |
| No wildlife but the stags | Deer, rabbits and birds in herds that go wary, then bolt, at a distance set by the player's gait |
| Enemies swing on sight, all at once; a freed-arrow error every tick | An alert beat before the first attack, one melee attacker at a time, every wind-up at least 0.40 s, bandits retreat and regroup, wolves circle, dart and break off; no errors |
| Captions stack three deep with role ids as speakers | One caption at a time, one line, the speaker's real name |

Code: `game/ai/` (director, clock, residents, poses, crowd rig, road traffic, wildlife, bark gate,
combat brain), `game/scenes/valley/valley_combat_encounters.gd`, data in `data/ai/`.

## Gates

| Gate | Number | Result |
|---|---|---|
| Zero script errors in a 5-minute valley run that includes a fight | `game/ai/tests/test_valley_soak.gd -- real`, windowed, real time: 300 s, 33402 frames, 123 s in combat, 39 enemy wind-ups by 6 enemies, 119 hero swings, 14 blows landed on the hero; 0 script errors, 0 engine errors, 0 orphan nodes; 7/7. Headless at 5x: 8462 frames, 155 s in combat, 7/7 | Pass |
| Schedule test green at 06:00, 12:00, 18:00, 00:00 | 76 of 76 resident cells match `docs/ai-schedules/golden.json`; `test_resident_schedules.gd` 13/13, `test_valley_life.gd` 12/12 | Pass |
| The square at the four hours shows different, sensible scenes | `after/square_0600.png`, `square_1200.png`, `square_1800.png`, `square_0000.png` and the four `town_*_high.png` | Pass, with the limits below |
| Every enemy telegraph at least 0.40 s | 14 attacks in `data/ai/combat_enemies.json`, shortest 0.40 s; shortest played in both soaks 0.40 s; `test_combat_brains.gd` 17/17 | Pass |
| At most one caption at any time | Peak 1 on screen in every frame of the windowed soak (3 shown, 8 refused) and over four minutes of town life | Pass for AI's lines; see "What still fails" |
| Character draw calls at market peak | AI characters cost 32 draw calls seen from the square (frame 278, 246 with them hidden, 101 fps) and 52 seen from inside the stalls (frame 408, 356 with them hidden, 92 fps). Budget 60 | Pass for the character share; the stalls frame is over 350 without any AI character |

Also run: `tools/ci/data_tools_ci.sh`, `tools/ci/overhaul_checks_ci.sh`,
`tools/ci/run_godot_headless_ci.ps1 -Profile core`. Results are at the end.

## The images

| Image | What it shows |
|---|---|
| `square_0600.png`, `town_0600_high.png` | Dawn: the night watch still out, the first risers walking to work, stalls empty |
| `square_1200.png`, `town_1200_high.png` | Midday: vendors in the stalls, customers, people on the well bench, children |
| `square_1800.png`, `town_1800_high.png` | Guard change, with the caption "Watchman Osric Thorn: I have the watch."; people heading for the tavern |
| `square_0000.png`, `town_0000_high.png`, `night_0000_watch_with_lantern.png` | Midnight: the square empty but for the watch and his lantern |
| `forge_0900_smith_at_the_anvil.png` | The smith hammering |
| `market_1000_stalls_open.png`, `market_1000_vendor_calling.png` | Stall keepers inside the stalls, a customer in front |
| `tavern_1900_benches.png`, `tavern_1900_close.png` | Twelve seated on the forecourt benches, Marta serving |
| `shrine_0900_kneeling.png` | Three kneeling at the shrine |
| `well_1200_bench_and_children.png` | The well bench and the children |
| `yard_1200_drilling_recruits.png` | Ser Aldric drilling in the yard |
| `road_1000_cart_and_carter.png`, `road_1000_pilgrim.png` | Road traffic |
| `wildlife_0800_deer_grazing.png`, `wildlife_0800_deer_bolting.png` | A deer herd before and after the player sprints at it |
| `combat_bandits_alert_before_first_attack.png`, `combat_bandit_windup_light_slash.png` | The alert beat, then one bandit winding up while the others hold |
| `combat_wolves_flank_and_lunge_windup.png` | Wolves spread round the hero, one crouched to lunge |
| `caption_one_line_real_name.png` | One caption: "Vela Loom: I'll take two." |
| `perf_market_peak_1200.png` | The frame the stalls draw-call figure was read on |

## What still fails or is weak

- **Stand-in models.** Carts, mules, deer, rabbits, birds, benches, tables, tools, tankards and
  lanterns are flat-colour boxes made by the AI track. They read as shapes, not as finished art.
  The road and wildlife images show this plainly.
- **The deer-bolting image is weak.** The herd is small in the frame and the bolt is hard to read
  in a still.
- **Ser Aldric drills recruits who do not exist.** He practises alone.
- **Wolves are pale** and easy to lose against light ground.
- **The tavern evening is outdoors** because the tavern has no interior.
- **The region banner says "Starlit Night" in daylight** in several images. It is the UI's label,
  and it reads the Chronicle tick, not the sky. The World track has already filed this.
- **The forge image shows a "[E] Descend into Hollowbone Barrow" prompt** that has nothing to do
  with the forge. Not AI's.
- **Captions from other systems** (travellers, the shop, the inn) do not go through the gate's
  rules: they can still carry a role id such as "Traveller:" and run long. The gate limits the
  strip to one at a time, so they do not stack, but their text is not fixed.
- **The frame from inside the stalls is 408 draw calls**, over the 350 budget, and 356 of those
  remain with every AI character hidden.
- Not built: the RigActor port of enemies, swept hits, per-player targets for enemies, roadside
  vignettes, boar and fox, over-head bark labels (spec section 0a.5).

## Old code deleted

The gates passed, so the switches and the code behind them are gone:

- `valley_combat_encounters.gd`: `legacy_brains`, `_tick_humanoid_fighter_legacy`,
  `_tick_wolf_legacy`, and the 16 m / 9 m stag constants (248 lines).
- `valley_world.gd`: `legacy_townsfolk`, the five route-walking villagers, the two looping wagons
  and their builder (146 lines). `villagers` and `caravan_nodes` remain as empty lists because the
  build summary and one test read them.
- Kept: `_compact_voxel_rig_meshes` as the fallback when `CrowdRig` cannot build a rig, and
  `session_config.ai_stack = false` to run the valley with no AI population.

## Checks

- `tools/ci/data_tools_ci.sh`: 46 of 50. The four failures (`save_audit tests`, `save_audit
  mapping`, `input_lint tests`, `mouse_capture_lint check`) all come from files this track does
  not own, and fail the same way on the integration branch: `game/tools/visual_audit/*` has four save entry points not listed in
  `docs/SAVES.md` and two cursor writes flagged by `mouse_capture_lint`.
- `tools/ci/overhaul_checks_ci.sh`: OK (report-only).
- `tools/ci/run_godot_headless_ci.ps1 -Profile core`: 15 of 16; the one failure is the same
  `mouse_capture_lint` finding.
