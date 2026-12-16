# WS4: a living clock (lane ws4-clock)

Branch `claude/cloud-ws4-clock`, built on `claude/overhaul-integration` at `528b684` (plus the `claude/cloud-toolchain` merge).
Scope: VERTICAL_SLICE_PLAN requirement R9, part of R19, workstream WS4 and lead decision Q4.

## What was built

1. **`game/world/clock/living_clock.gd` (`LivingClock`, a Node).** The Chronicle now follows the sky clock.
   - It reads `AtmosphereRig.get_run_minutes()`. This counts the game minutes the sky clock has actually run.
     Snapshot jumps and authored hours do not count.
   - It moves the Chronicle by the same number of ticks (1 tick = 1 game minute). It moves in steps of one Chronicle
     hour, which is the sim's own step. So the Chronicle and the sky stay on the same minute and roll over midnight together.
   - Each step queues refresh jobs. They run **one per frame**:
     - `ingest`: new Chronicle events become NoticeFeed items. Where you stand, that is an on-screen notice. Anywhere else,
       it goes into that place's **arrival digest** and notice board. Up to 2 also become rumours in your quest log.
     - On a day rollover, `prices` (market multipliers and stock from the price board), then `quests` (QuestDirector.sync:
       quests, clocks and moot/resolved), then `map`. Together these are `ValleySession.sync_all()`, split so that each one
       lands in its own frame.
     - `scene`, on a rollover or every 3 game hours: the valley's `apply_live_weather_to_scene` (weather sim, sky, calendar,
       soundscape, almanac).
   - **API for WS5 and later lanes:**
     - signals `chronicle_advanced(from_tick, to_tick, days_crossed)` and `day_rolled(day_start_tick, days_crossed)`;
     - `advance_minutes(n)` moves the Chronicle through the clock, so the same refresh runs and the same signals fire.
       Use it for sleep, waiting, or "days later";
     - `flush_jobs()`;
     - `perf_report()`.

     Moves made by anyone else (a deed's `advance_days`, the dev console) are detected and left alone.
   - It finds the valley's `SpatialAcousticsDirector` and builds the 5 weather soundscape loops on `WorkerThreadPool`
     (`soundscape_prewarm.gd`). It then installs them in the synth's cache under the director's own key. Without this, the first
     rain the clock brings made the director synthesize the loop on the main thread, which took 195–370 ms headless.
2. **New journeys start at 18:00 on the start day (Q4).**
   - `LivingClock.begin_journey(start_hour = 18.0)` moves a fresh Chronicle from minute 0 of its day to 18:00. It does this
     before the AtmosphereRig's first snapshot, and the rig then starts its clock at the snapshot's own time (Amber Dusk).
   - A loaded save keeps its minute. `bind_rig` sets the sky to the Chronicle's minute, so a Continue shows the saved time of day.
3. **AtmosphereRig** (`world/weather/atmosphere_rig.gd`) adds `get_run_minutes()` and `acknowledge_tick(tick)`. After the
   clock moves the Chronicle, the next weather snapshot does not move the sky a second time. Existing behaviour is unchanged:
   `test_day_clock` passes.
4. **Chronicle Book key.** New action `open_chronicle_book` (F11; group `ui`, context `world`, remappable, so Settings → Controls
   lists it with the other screens). It opens and closes ValleyHUD's ChronicleBook, which until now had no caller.
5. **Worldline as a player surface.**
   - New action `open_worldline` (F8; ui, world, remappable).
   - New `ui/worldline_ledger.gd` (`WorldlineLedger`): a parchment page in a `manuscript` window titled "Your Worldline". It shows
     your deeds, then every recent event that the live Chronicle traces back to them (`view().worldline`), newest first, each
     with its "because …" chain. It reads only the live Chronicle (the newest ≤ 3000 events): 1.5 ms after a deed, headless.
   - The two-world divergence viewer (`WorldlineView.run_scenario`) stays a developer tool. It is reached by `debug_worldline`
     (also F8), and only with `--dev-shortcuts` **and** `OS.is_debug_build()` (lead decision e).
6. **`game/world/clock/valley_clock_hooks.gd`**: two one-line hooks keep the clock's wiring out of `living_valley.gd`.
   - `mount` runs before the world build and decides the start hour.
   - `bind_rig` runs after the rig mounts. It applies `time.day_length_min` from the validated world overrides to the sky clock,
     which until now ignored that knob, and wires the scene refresh, toast poll and soundscape prewarm.
7. **`route_perf.gd`** gains a day-rollover row, which `rollover=0` skips. On the square, the Chronicle goes to 23:00 and the sky
   runs at 1 game hour per 3 s, so midnight falls inside a 12 s sample. The row carries the clock's `perf_report()` as `living_clock`.

## Decisions (one line each)

- Step size is 60 game minutes, the Chronicle's own hourly step. The Chronicle and the sky share the minute, and the date flips at the sky's midnight.
- The clock follows the sky's **run** minutes, never its absolute hour. Authored hours (capture tools) and snapshot jumps never move the Chronicle.
- I did not use a worker thread for the Chronicle step. It costs 0.04–0.09 ms (hour or day, 4 sim threads), and the Chronicle is read from the main thread everywhere.
- The expensive part was `QuestDirector.sync`'s moot pass, which rebuilds every closed situation on every sync (250–350 ms on a 2-year world). I added an opt-in flag `skip_settled_closed` (default false, so nobody else's behaviour or golden digests change). The clock's `quests` job sets it: 7–12 ms.
- Deeds, travel and the console keep surfacing their own news. The clock ingests only Chronicle events from its own steps, so news is never doubled.
- News threshold: importance ≥ 0.3, at most 24 items and 2 rumours per step. Only settlement-placed events, and `Deed` events are skipped.
- Start hour: 18:00 lives in clock code (`LivingClock.DEFAULT_JOURNEY_START_HOUR`). The **start date** (the OPENING `start_bias`) is WS1's.
- Keys: every letter is taken in the `world` context. F11 (Chronicle Book) and F8 (Worldline; already the Worldline key for developers) were free there. Both are remappable.
- The Worldline page is a new control (`worldline_ledger.gd`). `worldline_view.gd` stays the developer viewer, untouched, so the dev tool and the player page never share layout code.
- The weather soundscape prewarm lives here because the clock is what makes weather change mid-walk. The real fix belongs in audio: synthesize lazily off the main thread. Flagged below.

## Edits to shared files (for the PC lead's merge)

`game/scenes/valley/living_valley.gd`:

- Consts: one line, `const _ValleyClockHooks = preload(...)`.
- Vars: one line, `var living_clock: Node`.
- `_ready()`: `living_clock = _ValleyClockHooks.mount(self)` just before `world = ValleyWorld.new()`, and
  `_ValleyClockHooks.bind_rig(self, living_clock)` just after `_mount_atmosphere_rig()`.
- `_unhandled_input()`, in the block right after `if hud_orchestrator != null and hud_orchestrator.is_any_modal_open(): return`:
  - the `debug_worldline` check now also requires `OS.is_debug_build()`;
  - new `open_worldline` → `action_toggle_worldline_ledger()`;
  - new `open_chronicle_book` → `action_toggle_book()`.
- New function `action_toggle_worldline_ledger()`, next to `action_toggle_worldline()`.

`game/scenes/launcher.gd`:

- `run_boot_check()`: `input_ok` expects 124 actions instead of 122, for the two new actions.

Other files outside `world/clock`:

- `game/scenes/valley/valley_hud.gd`:
  - `_ledger_modal` and `_ledger_ctrl`;
  - the "Your Worldline" window in `_ensure_windows()`;
  - `toggle_worldline_ledger()`;
  - `is_any_overlay_open()` and `close_all_overlays()` include it.
- `game/quests/quest_director.gd`: the opt-in `skip_settled_closed` flag, as var + 2 lines in `sync()` loop 2 (WS5 area; default off).
- `data/input/actions.json`: the two actions.
- `game/polish/accessibility_verifier.gd`: gamepad routes for both actions (via `open_inventory`).
- The action count 122→124 in:
  - `actors/player/player_controller.gd` (comment);
  - `actors/player/tests/test_input_and_prefs_wiring.gd`;
  - `scenes/menu/tests/test_m6_integrated.gd`;
  - `scenes/tests/test_launcher.gd`;
  - `tests/release_smoke/test_release_readiness.gd`.

  The docs that say 122 (RELEASE_BUILD etc.) are WS11's per Q7.
- `scenes/valley/tests/test_valley_polish.gd`: F8 is now the player Worldline (opens/closes), and the dev viewer only with `--dev-shortcuts`.
- `tools/visual_audit/ui_owed_shots.gd`: the worldline shot uses `open_worldline`, or `debug_worldline` in dev runs.
- `tools/visual_audit/route_perf.gd`: the rollover row.
- `tools/ci/run_godot_headless_ci.ps1`: two core suites.
- `docs/FORK_DRIFT.md`: the file-count line, regenerated.

**The one-line WS1 hook for Q4:**
- The valley reads `session_config["start_hour"]` (float hours, default 18.0) for a new journey.
- When WS1 puts the wizard's OPENING start date into the session, it can pass the hour in the same dictionary
  (`launcher.gd` `next_cfg["start_hour"] = …`, or main_menu's `launch_new_world` config).
- No launcher or main_menu change is needed for 18:00 itself.

## Gates (Linux headless, Godot 4.8-beta5, this branch)

| Gate | Command | Result |
|---|---|---|
| 2 in-game days of walking advance the Chronicle by 2 days | `godot --headless --path game --script res://tests/world/test_living_clock.gd` | **PASS**: 216,120 frames at 1/60 s (3,602 s) moved tick 1039320 → 1042200 (**+2880 = 2 days**): 48 hourly steps, 2 `day_rolled`, sky and Chronicle both at 18:00 |
| A price on the board changes | same | **PASS**: 8 of 8 goods moved (grain 0.251 → 0.259, meat_fish 5.916 → 6.098, timber 4.947 → 4.711). The market multipliers follow the new board |
| Determinism | same | **PASS**: 60 fps and 30 fps walks give the same tick and `state_hash` 0xebe3e82840afc1. One `run_to_tick` to the same tick gives the same hash and price board. `ValleySession.boot()` is unchanged (two boots hash 0xa586b0f87a0064) |
| Whole session suite | same | **21 passed, 0 failed**. The digest is stable across runs: `038802b1…` |
| Valley scene: 18:00 start, keys, in-scene rollover | `… --script res://tests/world/test_living_clock_valley.gd` | **11 passed, 0 failed**. Chronicle 18:00 and sky 18.004 "Amber Dusk" on the first frames. `open_chronicle_book` and `open_worldline` open and close their windows. Midnight crossed, and the price board and quests read the new day |
| Core headless list | `bash tools/ci/run_godot_headless_ci.sh` | 24/25 in one batch. `test_release_readiness` was **killed by the OOM killer** (exit 137, the machine is shared by 7 agents). Run alone it is **24/24 PASS** (input=124/124) |
| Data tools | `bash tools/ci/data_tools_ci.sh` | 54/55. The one fail was the `docs/FORK_DRIFT.md` file count (4 new .gd files), regenerated with `fork_drift.py --write-doc`; `--check` now reports fresh |
| Lints | input_lint `--strict-raw`, raw_rng_lint, shortcut_clash_lint, mouse_capture_lint | 124 actions, 0 errors; 0/0; 0; 0 |
| Overhaul checks | `bash tools/ci/overhaul_checks_ci.sh` | exit 0. Details in the next table |

### Main-thread cost of the rollover (headless, shared 4-core CPU: indicative only)

| Where | Chronicle step | ingest | prices | quests | map | scene | worst clock frame |
|---|---|---|---|---|---|---|---|
| Session, 2 days | 0.06 ms (hour or day) | 0.18 ms | 0.30 ms | 7.25 ms | 2.80 ms | n/a | **8.1 ms** |
| Real valley, midnight | 0.04 ms | 0.01 ms | 0.19 ms | 11.4 ms | 1.9 ms | 17.9 ms | **17.9 ms** (worst whole headless frame 32.9 ms) |
| Before the split (for reference) | one `sync_all`: 250–335 ms | | | | | first rain: +195–370 ms | |

`begin_journey` (the 18-hour move at load) costs under 0.1 ms. The 33 ms gate on a rendered frame is owed (below).

### Affected tests outside the core list (each run on its own, after the changes)

| Test | Result |
|---|---|
| `scenes/menu/tests/test_m6_integrated.gd` (124 actions) | PASSED=17376 FAILED=0 |
| `scenes/tests/test_launcher.gd` (check-boot 124/124) | 32/32 PASS. A first attempt in a batch was OOM-killed (exit 137) |
| `actors/player/tests/test_input_and_prefs_wiring.gd` | 28/28 PASS (registered=124/124) |
| `world/weather/tests/test_weather_climate_integrated.gd` (AtmosphereRig) | 1120 passed, 0 failed |
| `quests/tests/test_quests_integrated.gd` (QuestDirector flag, default off) | 64/64 PASS |
| `scenes/valley/tests/test_valley_polish.gd` (F8 routing updated) | 21/21 PASS (`VALLEY_POLISH_SUITE ALL_PASS`). The **first** attempt crashed (signal 11) inside the valley's world-grammar worker (`voxel_craft_job.gd:139` → `m4_biome_data.gd:229 profile`) during section 1's boot, before any WS4 code ran a step. The rerun passed. This looks like the pre-existing valley segfault (plan R10, "one segfault (exit 139)"), a race in the voxel craft cache. It prints the same "1 ObjectDB instance was leaked at exit" warning at quit |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0 (report-only): 65 pytest passed; rig_scale PASS; road_vignettes FAIL (5/6 roads, pre-existing, static-only per the plan); the other 4 NEEDS_PC |

Repeat runs: the `test_living_clock` digest is `038802b1…` and the `test_living_clock_valley` digest is `a7fa8b25…`, identical in the
standalone and core-list runs. In the core-list run the worst clock frames were 14.0 ms (session) and 11.7 ms (valley rollover; worst
whole headless frame 20.3 ms).

## Known gaps and notes

- **Gamepad:** both new actions route through `open_inventory`, as `open_chronicle` and the other screen keys do. A pad player reaches
  the Chronicle through the hub's Chronicle tab, but there is no pad path to the valley's Chronicle Book or the Worldline page yet.
- With seed 1 and a 2-year world, news is sparse: about 1 Chronicle event in two days, 311 events in all. The ingest path is exercised, but
  most days push 0 notices. Prices, quests and the calendar move every day.
- `QuestDirector.sync` without the new flag is still 250–350 ms, and every `perform_deed`, travel and load runs it through `sync_all()`.
  That is a frame spike WS5 should know about. The flag is safe for them to turn on everywhere: a closed quest's why chain, closed
  tick and resolver never change; only its progress numbers stop being recomputed.
- The soundscape prewarm takes about 2.6 s of worker time once per valley load (5 layers). Audio's own lazy main-thread synthesis
  still hits any non-weather layer the first time it is heard. That belongs to WS9 / audio.
- The `get_date()` string has no day ("y 2 m01"). The tests compare day indices from the tick.

## Frames owed (PC lead)

1. **Day-rollover frame time in route_perf** (gate: no frame over 33 ms).
   - Command: `godot --path game --script res://tools/visual_audit/route_perf.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> route=0 scenes=0`.
   - Read the row "Day rollover on the square (living clock: …)" in `perf.json`, 1920×1080, High: `frames_over_33ms` must be 0.
   - `living_clock.max_frame_usec` and `job_max_usec` give the clock's own share.
2. **ChronicleBook open in the valley.** Belorgard square, third person, the default spawn camera; press F11 (`open_chronicle_book`) at
   any hour. Must show the leather-and-parchment book centred in its window, chapter "I. Valley Annals", upright text, nothing clipped,
   at 1920×1080 and 2560×1080. Press F11 again: it closes and mouse look returns.
3. **Worldline view in the valley.** Same spot, two shots.
   - (a) A fresh journey, F8 (`open_worldline`), no `--dev-shortcuts`: the "Your Worldline" manuscript window with the line
     "Nothing you have done has reached beyond its moment yet…".
   - (b) Players have no live deed path until WS5, so set it up from a capture script on the valley node: call
     `action_perform_deed("burn_granary")`, then `action_toggle_worldline_ledger()`.
   - (b) must show "Your deeds", with "You put the granary to the torch, at <town>. <date>", and under "What followed" the traced
     events as cards: date and place in red ink, the event text, and "because …" lines in dark ink on parchment.
   - Upright text, nothing clipped at 1920×1080 and 2560×1080, scrolling inside the frame if long.
   - The developer divergence viewer must not open.
4. **First frame of a new journey at 18:00.** Title → New Journey (any preset) → the first valley frame (route_perf's
   `x70_new_journey_first_frame`). The sky must be at dusk (`hour 18`, label "Amber Dusk", low warm sun, about 13° up), and the calendar must
   show the start day. route_perf's "New journey: time of day" step should report hour 18.
