# Vertical slice WS1: journey continuity

Branch `claude/slice-ws1`, cut from integration `528b684`. Scope: slice plan WS1 (title → New Journey → valley →
realm travel and back; dev tools gated; start hour).

## What changed

- **The valley is the world the wizard made.** `ValleySession.boot` adopts the wizard's live Chronicle (`chronicle`
  in the New Journey config) when its state hash matches, instead of building a second world and running 2 years.
  The valley spawns in the chosen settlement (`settlement_id`; no more `settlements[0]`), joins with the adopted
  person, and keeps the background in `session.journey` (saved in TRVL as `journey`, written only when present, so
  older saves are byte-identical). If the wizard world cannot be adopted, it replays `create_world` with the
  journey's seed, preset and overrides, then joins the same settlement when it exists.
- **Start time (lead decision Q4).** A new journey (`mode == "new_game"`) starts at 18:00 on the OPENING start
  date: `start.near_holiday_days` (default 2) days before the start culture's next core, season-anchored holiday
  (`data/cultures/<culture>.json`). With 0 days, or no core holiday, it is the next 18:00. WS1 sets the date, WS4's
  living clock sets the hour from `session_config["start_hour"]` (see below). Code: `game/scenes/valley/journey_start.gd`.
- **OPENING tie in the valley.** The background family maps to an OPENING preset
  (`people/data/backgrounds.json`): history → pilgrim (mentor), market → sellsword (debt_owed), kin → hedge_witch
  (kin), calling → smuggler (rival), adopted notable → nobody (heirloom). The partner is the wizard's named tie
  person if they live in the start settlement, else a resident in a role the preset prefers, else the lowest-id
  resident. Pure function of the Chronicle state; no RNG. The result is in `session.journey.opening`, with the hook
  sentence.
- **Realm travel carries the journey both ways.** The launcher keeps `active_journey` (seed, preset, overrides,
  settlement, background, adopted person, OPENING preset). Leaving a world reads `journey_state()` from it. Leaving
  the valley also writes a travel snapshot (`<saves>/.travel/valley_slot<N>.rlmsav`; the Load list skips dot-folders).
  Coming back to the valley loads that snapshot when the seed and theme match, so the Chronicle hash, deeds and clock
  are the ones the player left. The inn now gets the OPENING preset as `local_preset`; it used to get the *world*
  preset id, so its Opening fell back to "nobody". The hamlet gets seed and preset but not the start settlement (it
  stays the second settlement, Q3).
- **Dev tools only in debug builds (Q8).** `game/core/dev_gate.gd`: true only when `OS.is_debug_build()`, with a test
  override. A release build never constructs the Realm Tools window or its corner button,
  `set_realm_tools_open(true)` refuses, the orchestrator's `allow_dev_console` is false and `set_dev_console_open`
  refuses, and `--dev-shortcuts` is ignored.

`ui/realm_travel_signpost.gd` was not changed: its `travel_requested` payload goes through
`RealmLauncher.travel_to_realm`, which now fills in the journey, so the signpost needs no state of its own.

## Start hour and WS4 (living clock, merged via integration 799aa17)

- Split of ownership: **WS1 sets the OPENING date, WS4 sets the hour.** The wizard (`launch_new_world`) puts
  `start_hour = 18.0` (`JourneyStart.START_HOUR`, decision Q4) in the New Journey session config.
  `LivingValley._journey_boot_opts` passes `start_hour_by_clock = true`, so `ValleySession.boot` runs the
  Chronicle only to minute 0 of the OPENING day (`JourneyStart.opening_start`: `start.near_holiday_days`, default 2,
  before the start culture's next core holiday). WS4's `ValleyClockHooks.mount` -> `LivingClock.begin_journey`
  then moves that fresh day to `session_config["start_hour"]`, before the sky's first snapshot. Exactly one of the
  two sets the hour; `journey.start.hour_set_by` records which ("living_clock" normally).
- Fallback: if the OPENING day is today and minute 0 is already past (only with `near_holiday_days = 0` or no core
  holiday), the session runs to the hour itself, and the clock (which only moves a Chronicle sitting on minute 0)
  leaves it alone. A bare `ValleySession.boot` without `start_hour_by_clock` also sets the full start tick.
- Quick launches (no wizard) get their 18:00 from WS4 alone; loaded saves and realm-travel returns (snapshot) keep
  their saved minute in both lanes.
- Result is unchanged from the pre-WS4 run: tick 2875320 (18:00), Chronicle hash 0x583e774ccc6b58 (JC08, JC15, JC18).
- Merge point: `living_valley.gd` const block (WS1 `_DevGate`, `_JourneyStart` + WS4 `_ValleyClockHooks`; all
  kept, resolved in merge `8c6867f`). WS4 also gates `debug_worldline` with `OS.is_debug_build()`; WS1's
  `_dev_shortcuts` is already DevGate-gated, both kept.

## Gates (Linux headless, Godot 4.8-beta5, this branch after merging integration `799aa17`)

| Gate | Command | Result |
|---|---|---|
| Two wizard runs with different preset / settlement / background give different spawn settlement ids and different OPENING ties (JC01-JC07) | `bash tools/ci/run_godot_headless_ci.sh --skip-python --only test_journey_continuity` | PASS. Run A old_empire seed 11 roster 0 `history_forged`: spawn sid 216172782113783817, tie mentor / Yvain of Keliford (pilgrim). Run B frontier_colonies seed 23 roster 2 `market_craft`: spawn sid 216172782113783822, tie debt_owed / Emeric of Draifell (sellsword). Both on the wizard's own Chronicle (adopted) |
| New journey at 18:00 on the OPENING date (JC08-JC10, Q4) | same | PASS: minute-of-day 1080 (tick 2875320), 2 days before Harvest Home (day of year 197), sky rig hour 18.004 |
| Start hour travels as the shared `start_hour` key (JC17, new) | same | PASS: wizard cfg start_hour 18.00; opening_start(.., 06:30) -> tick 390; default -> tick 1080 |
| valley -> F7 inn -> F7 valley keeps seed and Chronicle hash (JC11-JC16) | same | PASS: seed 11 -> 11, hash 0x583e774ccc6b58 -> 0x583e774ccc6b58 (identical to the PC run), sid and background kept; inn `local_preset = pilgrim` (world preset old_empire) |
| The OPENING date comes from the journey, the hour from WS4's living clock (JC18, new) | same | PASS: `hour_set_by = living_clock`, minute-of-day 1080 |
| test_journey_continuity total | same | **18/18** (274.0 s in the core run under shared-machine load; boots 59 s / 81 s under load vs ~8 s on the PC) |
| Release build has no Realm Tools node and no console on `` ` `` (DG01-DG10, Q8) | `... --only test_release_dev_gate` | **10/10**. Method: real launcher, title and valley with `DevGate.force_for_tests(FORCE_OFF)` (= `OS.is_debug_build() == false`); 0 of the 8 Realm Tools node names in the tree; the `dev_console` action's own InputMap event opens nothing; debug control DG01-DG02 sees all 8 nodes and the console |
| Core headless list | `bash tools/ci/run_godot_headless_ci.sh` | **29/29 PASS** (1268.8 s) on `6bd5076`: incl. test_release_readiness 24/24, test_release_flow_probe 12/12 (title -> New Journey -> valley -> save -> Continue, with the WS1 start), test_living_clock 21/21, test_living_clock_valley 11/11, test_journey_continuity 18/18, test_release_dev_gate 10/10, all 5 Python lints |
| Data tools | `bash tools/ci/data_tools_ci.sh` | 54/55: the only failure is `fork_drift doc check` (FORK_DRIFT.md stale: +2 scripts, `core/dev_gate.gd`, `scenes/valley/journey_start.gd`); expected under the 04:45 lead decision, the lead regenerates it. 55/55 before that decision (with the refresh) |
| Overhaul checks | `bash tools/ci/overhaul_checks_ci.sh` | exit 0 (report-only): rig_scale PASS; road_vignettes FAIL (5/6 roads, world terrain; WS1 changes no road, vignette or terrain file, so not this lane); 4 NEEDS_PC |

Known flake (not WS1 code): one of four Linux runs of test_journey_continuity crashed with signal 11 in a
WorkerThreadPool task (`voxel_craft_job.gd:139 _cache_read` -> `M4BiomeData.profile` -> "caller thread can't call
propagate_notification() on /root"), and one was OOM-killed (exit 137) while 6 other agents ran Godot; the other
two passed 17/17. The thread error is in the world-grammar craft cache, which WS1 does not touch; it looks like a
thread-safety bug in `M4BiomeData.profile`'s cache path and belongs to the world lane.

## Frames owed to the PC

1. **Shot 01** (title diorama, `capture_contact_sheet.gd` shot 01 through `launcher.tscn`, release-like run): the
   title shows no "Realm Tools" button or corner; at most 5 buttons. Also once with a `--export-release` build
   (or `template_release`): press `` ` `` in the valley, no console opens.
2. **First frame after New Journey at 18:00**: `launcher.tscn` -> New Journey -> old_empire, seed 11, first
   settlement in the roster, the `history_forged` background -> Begin. The first valley frame after the fade, at
   the spawn in that settlement (Pellaemund), default player camera. Expect the clock/HUD at 18:00, low warm dusk sun
   and the calendar 2 days before Harvest Home. (Same journey as JC08-JC10.)

## Known limits

- Background coin, kit and skills are stored in `journey.background` but not applied. The wizard's coin is in
  crowns and the valley ledger is in copper pennies, so this belongs to the economy work (WS7).
- The OPENING `Opening.apply` itself still runs only in the inn's people store (WS2). The valley records the tie on
  the Chronicle side.
- A realm-travel hop that changes the theme starts the valley fresh from the journey instead of the snapshot.

## What WS2 (and later lanes) can rely on

- **Session state** `ValleySession.journey` (Dictionary, saved in TRVL as `journey`, empty for quick launches and old
  saves): `mode`, `adopted_wizard_chronicle`, `wizard_state_hash`, `adopt_person`, `person_id` (the player's
  Chronicle person), `background` (the wizard background record: `id, title, archetype, character_name,
  settlement_id, settlement_name, culture, summary, history_hook, starting_coin, starting_gear, skills, social_ties,
  adopt_person, signature`), `opening` (below) and `start` (`tick, day, hour, holiday_id, holiday_name,
  days_before, date`). `ValleySession.active_settlement_id` is the wizard's start settlement.
- **Opening tie**: `journey.opening` = `{preset, kind, partner_id, partner_name, partner_role, source, hook,
  background_id, background_title, character_name}`; `ValleySession.opening_preset_id()` returns `preset` (the
  OPENING preset id for `Opening.apply`, people/data/backgrounds.json). Pure helpers in
  `game/scenes/valley/journey_start.gd`: `opening_preset_for_background(bg)`, `resolve_opening_tie(chronicle, sid,
  person_id, bg)`, `settlement_residents(...)`, `core_holidays(culture)`, `opening_start(...)`,
  `start_hour_from_config(cfg)`; constants `START_HOUR`, `START_HOUR_KEY`, `FAMILY_TO_PRESET`. No RNG.
- **Launcher**: `RealmLauncher.active_journey` (`JOURNEY_KEYS`: seed, preset, overrides, settlement_id,
  settlement_name, background, adopt_person, opening_preset; plus `valley_snapshot`), filled on every non-travel
  start and refreshed from the world being left (`journey_state()`); every realm-travel config gets these keys, the
  inn gets `local_preset = opening_preset` and `local_name` from the background. `travel_snapshot_path(slot)`.
- **Valley**: `LivingValley.journey_state()` and `export_travel_snapshot(path)` (any world scene may implement
  `journey_state()` to hand its journey back to the launcher).
- **New Journey config keys** the valley consumes: `mode = "new_game"`, `settlement_id`, `background`,
  `adopt_person`, `chronicle` + `state_hash` (adopted when the hash matches), `start_hour`, `history_years`.
- **Dev gate**: `game/core/dev_gate.gd` `dev_tools_enabled()` (= `OS.is_debug_build()`), `force_for_tests(mode)`.
- Not done here, for WS2: `Opening.apply` still runs only in the inn's people store; the valley only records the
  tie (no greeting/scene from it yet). Background coin, kit and skills are recorded, not applied (coin is crowns in
  the wizard and copper pennies in the valley ledger: WS7).

## Edits to shared files (function + why)

- `game/scenes/launcher.gd`: new consts `JourneyStartT`, `JOURNEY_KEYS`, `TRAVEL_SNAPSHOT_DIR`, var
  `active_journey`; `start_world_from_config` (one line: `_begin_journey` on non-travel starts); `travel_to_realm`
  (two lines: capture the journey from the world being left, apply it to the travel config);
  `_configure_world_before_tree` (inn `local_preset` = OPENING preset, not world preset); new helpers
  `_begin_journey`, `travel_snapshot_path`, `_clear_travel_snapshot`, `_capture_journey_from_world`,
  `_apply_journey_to_travel_cfg`.
- `game/scenes/menu/main_menu.gd`: `set_realm_tools_open` (refuses without DevGate), `_build_root_layout` and
  `_build_title_view` (Realm Tools built only in debug builds), `_collect_rlmsav_files` (skips dot-folders, the
  travel snapshot), `launch_new_world` (adds `start_hour`).
- `game/scenes/valley/living_valley.gd`: `_ready` (boot options go through `_journey_boot_opts`),
  `_ensure_valley_actions` (`--dev-shortcuts` needs DevGate); new `_journey_boot_opts`, `journey_state`,
  `export_travel_snapshot`.
- `game/scenes/valley/valley_session.gd`: `boot` (adopt wizard Chronicle, start settlement, opening start, journey
  record), `join_slot` (+`adopt_person`), TRVL adapter (`journey`), new `_adopt_wizard_chronicle`,
  `_settlement_exists`, `_journey_background_record`, `opening_preset_id`.
- `game/ui/world_hud_orchestrator.gd`: `allow_dev_console` default, `bind_world`, `set_dev_console_open` (DevGate).
- `tools/ci/run_godot_headless_ci.ps1`: two core rows.

## Merge notes vs other lanes (2026-12-16)

- Integration `799aa17` (WS11 docs + flow probe, WS4 living clock, WS8 dungeon) is merged into this branch
  (merges `98276b9`, `8c6867f`); conflicts: launcher preloads, CI rows, `living_valley.gd` const block, and
  `docs/FORK_DRIFT.md` (taken from integration; per the 04:45 lead decision this lane no longer commits FORK_DRIFT;
  it adds 2 scanned scripts, `core/dev_gate.gd` and `scenes/valley/journey_start.gd`, so the lead's regeneration
  will change the file count).
- This branch's FORK_DRIFT.md is byte-identical to integration's, so merging `claude/slice-ws1` into integration
  `799aa17` is conflict-free (the lead regenerates FORK_DRIFT as usual).
- Other open lanes touching the same files (checked with `git merge-tree` before the last integration merge):
  `cloud-ws7-economy` (`living_valley.gd`, `valley_session.gd`), `overhaul-polish` (`living_valley.gd`): only
  FORK_DRIFT conflicted; `cloud-ws5-deeds`: clean.
