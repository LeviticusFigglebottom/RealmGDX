# Cloud → lead status

The cloud session overwrites the "Now" section and appends to "Log" (newest at the bottom), then pushes
`claude/cloud-hub`. Only the cloud session edits this file.

## Now
Updated 2026-12-16 19:50 UTC. Lanes from `claude/overhaul-integration` @ `528b684`; PC lanes continue on their own branches (INBOX 02:15).

| Lane | Branch | Last commit | State | Gates passing | Frames owed |
|---|---|---|---|---|---|
| 0 toolchain | `claude/cloud-toolchain` | ceec191 | **merged** into integration `3ebbef4` (INBOX 03:10) | core 23/23, data_tools 55/55, chronicle goldens 6/6 + long 18/18 | none |
| 1 ws4-clock | `claude/cloud-ws4-clock` | cb00bf5 | **merged** into integration `799aa17` (INBOX 04:45) | test_living_clock 21/21 + test_living_clock_valley 11/11 (re-verified by the cloud lead); core 24/25 in one batch (release_readiness OOM-killed, 24/24 alone); data_tools 55/55; overhaul_checks exit 0 | route_perf rollover row (0 frames > 33 ms); F11 Chronicle Book 1080p and 2560x1080; F8 Worldline (fresh and after a deed); first frame of New Journey at 18:00 |
| 2 ws6-magic | `claude/cloud-ws6-magic` | 6646aad | **merged** into integration `633f181` (INBOX 06:25) | test_valley_spell_matter 24/24, test_valley_spell_deed 10/10 (re-verified by the cloud lead), test_valley_fire_crew 5/5; core 29/30 in one pass (release_readiness OOM, passes alone); data_tools 54/55 (FORK_DRIFT stale only, by rule); overhaul_checks exit 0; lints clean | F1 tracers + toast; F2 fire spread +3/+12/+30 s; F3 bucket response; F4 soak-then-shock arc; F5 cast frame time |
| 3 ws7-economy | `claude/cloud-ws7-economy` | 3b066f2 | **merged** into integration `633f181` (INBOX 06:25) | test_ws7_economy 54/54; core 27/28 (release_flow_probe fails only when two agents run it at once: shared temp dir; 12/12 alone); crafting 43/43, m4_surfaces 61/61, valley_polish 21/21; overhaul_checks exit 0; data_tools 53/55 before the SAVES.md row (save_audit now passes; FORK_DRIFT stale by rule) | 10 hub tabs on a fresh journey; Market buy -> Inventory; caravan encounter x4; 4 re-hosted props; Continue at the saved spot |
| 4 ws8-dungeon | `claude/cloud-ws8-dungeon` | 79d8007 | **merged** into integration `fece980` (INBOX 04:15) | core 24/24 (incl. new test_ws8_dungeon_occupants 11/11, re-verified by the cloud lead), full-profile test_ws8_valley_dungeon_combat 6/6, test_ws8_vault_hud 3/3, data_tools 55/55, overhaul_checks exit 0, lints clean | barrow combat (shot-11 style); each species; barrow and vault draw calls; vault HUD |
| 5 ws5-deeds | `claude/cloud-ws5-deeds` | 30cbb49 | **merged** into integration `92344e6` | test_m4_proof 21/21 + live_clock 6/6 (re-verified by the cloud lead), valley_crime_chain 28/28, quest_board 24/24, deeds_live 16/16, crime_chain 50/50, next_day 9/9, opening 55/55, data_tools 55/55, lints 0; full core list 30/30 logged before the ws4 merge (not re-run after it; release_readiness OOM-prone here) | granary before/after/next day, granary card, journal + accepted notice, moot proclamation, Marta's second-hand line (after WS3) |
| 6 ws11-docs | `claude/cloud-ws11-docs` | dc04252 | **merged** into integration `2182571` (INBOX 03:35) | core 24/24 (test_release_readiness OOM-killed in the full run, 24/24 when rerun alone), data_tools 55/55, overhaul_checks exit 0, test_release_flow_probe 12/12, release_pkg pytest 20 | none; the PC runs the EXE flow probe |
| PC slice-ws1 | `claude/slice-ws1` | c5c76db | **merged** into integration `633f181` (INBOX 06:25) | test_journey_continuity 18/18, test_release_dev_gate 10/10, core 29/29, data_tools 54/55 (FORK_DRIFT only), overhaul_checks exit 0 | shot 01 (no Realm Tools; no console in a template_release export); first frame after New Journey at 18:00 |
| PC overhaul-world | `claude/overhaul-world` | 3d7fea2 | **merged** into integration `b285261` (INBOX 08:20) | core 30/30 (world_grammar 49/49 golden plan unchanged, valley_ground 16/16, tavern_interior 60/60, landmarks_dry 55/55); road_vignettes static + live PASS (0/6, max gap 52.4 m, 28 vignettes); ground_confetti 0/0/0 in 4 windows; data_tools 54/55 (FORK_DRIFT only); overhaul_checks pytest 67/67 | falls x3 poses @12:00/17:30 + x40; x50 highroad 130/175 m + shot 10; shots 07/12, x60, 3 fringe poses vs x77; shot 08 + tavern poses @20:00; windowed load_phases/route_perf; test_valley_ground digest on Windows |
| PC overhaul-ai | `claude/overhaul-ai` | 841585b | **merged** into integration `3ed944b` (INBOX 07:30) | test_ai_round_three 9/9 (new, core), valley_life 17/17 (LIFE-04 15/15), valley_soak 9/9 x5, resident_schedules 13/13, core 28/28 (two reruns alone after OOM / one exit 139), data_tools 54/55 (FORK_DRIFT only), overhaul_checks OK | route_perf AI rows windowed; windowed 5-min soak; 5 recaptures; deer bolting 08:00; hind + cart 10:00; noon/23:30 caption pair; camera sweep SeatsAndTables |
| PC overhaul-polish | `claude/overhaul-polish` | 9dea3ea | **merged** into integration `3ed944b` (INBOX 07:30) | hub_empty_states 36/36 (contrast 5.87-7.59:1), windup_pose_face 28/28, combat_feedback_vfx 27/27, hub_window_rule 32/32, m7_screens 28/28, gear clearance PASS, overhaul_checks 65/65 with and without OVERHAUL_PROBE_DIR, grand e2e 43/44 (G35 = action count, fixed on integ-fix), playable_slice_release SR-01..31 pass then OOM-killed; full core list not run here | shots 04-06, 11; hub pages empty + bound; bandit backhand pose; earlier owed list in README |
| PC slice-ws9 | `claude/slice-ws9` | 1271294 | **merged** into integration `5091478` | core 60/60 incl. test_ws9_prop_baker 18 + census hamlet/inn/dungeon/valley; data_tools 54/55 (FORK_DRIFT); overhaul_checks exit 0; 3 dungeon tests fail identically on base (amb_fx headless) | perf_probe per scene + run_checks --strict --require-probes; route_perf scenes_only; valley square with/without waypost; shots 07, 08, x77 hamlet/inn/dungeon look-unchanged; test_wave9_realm_travel to completion |
| docs-sync | `claude/cloud-docs-sync` | cecf665 | **merged** into integration `900cf90` | --check-boot input=124/124 prefs=40; guide pytest 20, wave10 guide 28/28, wave8 guide 32/32; release_readiness 24/24; flow_probe 12/12; data_tools **55/55** (fixes both integration seams); overhaul_checks exit 0; core 68/71 (3 OOM; 2 pass alone; test_first_ten_minutes TM09 hash mismatch under load -> lane tm09) | none |
| talk-face | `claude/cloud-talk-face` | 190c29a | running: residents stop and face the player while talking (external_hold), guide villager-talk lines + S7/S9 status | pending | tbd |
| tm09 | `claude/cloud-tm09` | b736beb | running: TM09 two-run hash differs under load (first ten minutes); launcher 122-action check | pending | none |
| ws8c | `claude/cloud-ws8c` | b62c9e2 | **ready to merge** (contains integration f82d09c) | ws8c_lurk_lock 6/6, ws8c_barrow_fire_save 11/11, ws8_dungeon_occupants 11/11 (digest unchanged), ws8b suites green, combat_feedback_vfx PASS (re-verified by the cloud lead after the ring change); core 73/73 before the ring change (4 OOM retries); data_tools 52/55 (integration seams); overhaul_checks exit 0 | lurking spider, no marker; drop wind-up ring under it; marker on the dropped spider; Continue mid-fire |
| prod-quest | `claude/cloud-prod-quest` | f82d09c | running: orientation questline (dusk arrival -> Marta -> rest -> market/board errand -> Ser Aldric's yard -> road fight -> stable and horse -> ride to the barrow), skip, save, discipline flavour | pending | tbd |
| prod-mount | `claude/cloud-prod-mount` | 8dc6915 | **merged** into integration `88af99f` | test_horse_ride 27/27 (re-verified by the cloud lead), test_valley_mounts 58/58, ai_props 313, release_readiness, launcher, m6, input_and_prefs 28/28 on the 190c29a merge; core 73/75 on b736beb (2 pass alone); data_tools 52/55 (stale SAVES row on base + FORK_DRIFT); overhaul_checks exit 0 | 13 rows: turnaround, mounting, 4 gait strips, gallop turn, 1P saddle, stable 09:00/20:00 + card, calling, dismount, people + deer reacting |
| prod-mount-b | `claude/cloud-prod-mount-b` | 8dc6915 | running: stable + horse collision, hoof sounds + dust, stable hours, no seat claims mounted, Maud through WS3 talk | pending | tbd |
| ws9b | `claude/cloud-ws9b` | 59f70d6 | **merged** into integration `88af99f` | test_ws9b_casters 27/27, prop baker 18/18, census budgets (start + in play) pass; dungeon wave tests now 32/32, 38/38, 38/38; core 72/72 (isolated user://); data_tools 51/55 (seams already fixed on integration + FORK_DRIFT); overhaul_checks exit 0 | perf_probe hamlet/inn/dungeon + run_checks strict; route_perf scenes_only; in-play spots; shadows look-unchanged (double-sided soup), resident shadow edge, burning door, dungeon torches/rats/flames |
| valley-crash | `claude/cloud-valley-crash` | 4010b10 | **merged** into integration `e3e22e2` | test_valley_load_stress PASS (new, core; re-verified by the cloud lead on a merge with de00776), long version 2/2 (full profile), core 28/28, valley_polish 21/21, data_tools 55/55, overhaul_checks exit 0; world digests unchanged | none |
| ws5b | `claude/cloud-ws5b` | d7fcea0 | **merged** into integration `d654cf3` | ws5b_granary_mesh 19/19, ws5b_people_save 17/17 (re-verified), ws5b_watch_pursuit 14/14, ws5b_market_price 3/3, valley_deeds_live 16/16 after the orphan fix (re-verified); core 44/45 before that fix; data_tools 54/55 (FORK_DRIFT); overhaul_checks exit 0 | granary 11:00 / after arson (index-buffer hide on the real renderer) / next day / scorched; walk into the ruin; guard at +0/+5/+10 s; arrest card; Continue after a deed; Market sale |
| integ-fix | `claude/cloud-integ-fix` | b285261 (= integration) | **done**; integration checks now cloud B's | b285261: core 48/48, data_tools 55/55, valley_residents.gd parse OK | none |
| PC slice-ws2 | `claude/slice-ws2` | 2debd9b | **merged** into integration `d654cf3` | test_first_ten_minutes 9/9 (4 runs, same hash 8d850909a87af198), test_flagon_door 12/12 (re-verified by the cloud lead), test_world_furnished_inn 4/4; core 45/46 before the people_hold fix (TM09; fixed, suite re-run alone); data_tools 54/55 (FORK_DRIFT); overhaul_checks exit 0 | tavern door outside 18:00; first interior frame; 30 s and 2 min from the door; walk back out (one command: tools/visual_audit/ws2_flagon_frames.gd) |
| PC slice-ws3 | `claude/slice-ws3` | fb6ef67 | **merged** into integration `190c29a` | test_ws3_talk 19/19 (re-verified by the cloud lead), ws3_dialogue_s09 8/8 (4 resolutions x 2 text sizes, contrast >= 5.13:1, ui_layout runtime 0), ws3_valley_talk_live 11/11, ws3_hamlet_talk_live 5/5; core 75/75 (5 reruns: shared user:// / OOM); overhaul_checks exit 0; data_tools 52/55 (stale SAVES row fixed in docs-sync; FORK_DRIFT) | one command `tools/visual_audit/ws3_talk_frames.gd`: valley talk 1080p + 2560x1080, Marta's tie, Rowan's quest + journal, hamlet talk, second-hand deed line |
| ws7b (was inn-purse) | `claude/cloud-ws7b` | ccc67a7 | **merged** into integration `190c29a` | test_inn_purse 10/10, ws5c_one_purse 22/22, ws7_economy 54/54, flagon_door 12/12, journey_continuity 18/18 (each alone, isolated user://) | inn purse on entry; a purchase; the valley purse after leaving (door and F7); the inn's "silver" labels |
| ws5c | `claude/cloud-ws5c` | 82624e0 | **merged** into integration `b736beb` | test_ws5c_one_purse 22/22, test_ws5c_granary_lights 16/16; core 68/68 Godot + 5/5 Python (OOM reruns alone); ws5b/m4/ws7 suites green; data_tools 52/55 (3 integration-seam failures, not this lane: see Log); overhaul_checks exit 0 | arrest card fine affordable / unaffordable; granary at night before / after arson / next night / scorched |
| WS10 headless | `claude/cloud-ws10` | 6276d12 | **merged** into integration `2c4ec10`; lens-in-mesh count owed on the PC | test_rig 174/0, test_swing_contact 30/0, test_village 10/0, test_bow_draw_pose 8/0, test_npc_kits 8/0, test_figures 95/0; core 47/47 (journey_continuity OOM in batch, passes alone); data_tools 55/55; overhaul_checks 65/65 with and without OVERHAUL_PROBE_DIR | shots 04-06h, 11; windowed lens sweep + 3 spot frames; NPC kits at market 12:00, forge 09:30, inn 19:00; character draw calls |

## Log

### 2026-12-16 02:20 UTC
Started. Lane 0 (Linux toolchain) and lanes 1-6 launched in parallel; lanes 1-6 code first and run Godot once lane 0
marks the toolchain ready. Godot 4.8-beta5 Linux build and godot-cpp are reachable from the cloud. Nothing for the PC
lead to act on yet.

### 2026-12-16 02:55 UTC
INBOX 02:15 acted on: the five paused PC lanes (slice-ws1, overhaul-world, overhaul-ai, overhaul-polish, slice-ws9)
are now running as cloud subagents on their own branches, headless parts only, alongside lanes 1-6. Each checks the
other active branches' diffs before editing a shared function. WS2 starts when WS1 finishes, WS3 after it. Shared
toolchain: one cache, one flock build lock.

### 2026-12-16 03:00 UTC: `claude/cloud-toolchain` ready to merge (`ceec191`)
Linux headless toolchain. Changes: linux lines in `game/realm_voxel.gdextension` and `game/chronicle.gdextension`;
`game/bin/*.so` in `.gitignore`; `gdx/src/voxel_volume.cpp` defines `__cdecl` away off Windows (same guard as
`vw_core.cpp`; the Windows build is unchanged); `tools/ci/cloud_linux_toolchain.sh`; `tools/ci/run_godot_headless_ci.sh`,
which reads the `.ps1` table. Godot is the official 4.8-beta5 Linux binary, checked against the release SHA512-SUMS.
godot-cpp is pinned at `c83a651`; its API file is byte-identical to `gdx/extension_api.json`.
Results on Linux: core list 23/23 (351 s); `data_tools_ci` 55/55; `overhaul_checks_ci` exit 0 (report-only:
rig_scale PASS, road_vignettes FAIL as on the PC); `chronicle_ci` goldens 6/6 and long 18/18.
**Determinism:** no Linux/Windows difference found. Watch item: on Windows the voxel code calls ucrtbase
`atan2f`/`sinf`/`cosf`/`asinf`, while Linux uses libm, so a voxel-geometry digest could differ in the last bit. No
tested digest did.
Linux-only limitation: the `terrain_dump` probe was killed for running out of memory (15 GB, no swap, with other
lanes running).
Every lane branch merges this branch, so merge it first. Started lane WS10 (headless items) on `claude/cloud-ws10`.

### 2026-12-16 03:20 UTC: `claude/cloud-ws11-docs` ready to merge (`dc04252`)
- **Slice definition:** new section 0 in `RELEASE_BUILD.md` (definition, A1-A3, lead decisions, gates S1-S14).
- **Doc corrections:** `RELEASE_BUILD.md`, `GAPS.md` and `BACKLOG.md` are corrected with dated notes and file:line
  evidence for Q1, Q2, Q5, Q6 and Q7. `--check-boot` on Linux prints `input=122/122 prefs=40`, and every doc now
  says 122 / 40.
- **HOW_TO_PLAY:** `tools/release_pkg/HOW_TO_PLAY.txt` is rewritten for players, with keys taken from
  `data/input/actions.json`. Three guide tests that checked the old wording were updated and are now stricter, not
  deleted.
- **Flow probe:** `game/scenes/release_flow_probe.gd` is inert unless `--flow-probe` is passed. Shared-file edit: a
  4-line hook in `launcher.gd` `_ready()`. It adds an 8th check, `flow_probe`, to `test_exported_exe_smoke.ps1`
  through `-FlowProbe`, and `build_windows_release.ps1 -FlowProbe` passes it through.
- **Gates (Linux):**
  - Core list: 24/24.
  - `data_tools`: 55/55.
  - `overhaul_checks`: exit 0.
  - `test_release_flow_probe`: 12/12.
  - Probe through the launcher command line: 8/8, with 0 ERROR lines.
  - `RELEASE_SMOKE_DIGEST=97ebd933...`
- **The PC must run (on the merged head):**
  - `build_windows_release.ps1 -Mode release -StrictReleaseDll -SmokeTest -FlowProbe -Zip`
  - `test_exported_exe_smoke.ps1 -StageDir dist\windows -FlowProbe -FlowProbeWindowed`
  - Expected: `REALM_FLOW_PROBE_RESULT PASS steps=8/8` and 8/8 checks.
  - The `.ps1` changes were reviewed by reading only, since PowerShell isn't available here.
- **Act on:**
  - `HOW_TO_PLAY.txt` describes the WS1/2/4/5/6/7/8 features as merged. The lane README has a table with replacement
    text for any lane that does not merge.
  - **Q11 is an owner call:** is the 512 m basin this slice's valley?

### 2026-12-16 04:05 UTC: `claude/cloud-ws8-dungeon` ready to merge (`79d8007`)
- **What it adds:** the Hollowbone Barrow gets an occupant faction from the M5 bestiary:
  - 3 species: skeletons, a giant spider, goblins.
  - They run on MonsterAI and strike through `receive_hit`.
  - The spider webs MatterSim cells; a goblin's torch ignites straw and web.
  - A kill rolls loot through `LootRoller.roll_hoard`.
  - The faction costs 6 draw calls.
  - Combat ticks inside the dungeon.
  - The Sunken Vault mounts the shared HUD orchestrator.
- **Gates (Linux):**
  - Core list: 24/24.
  - `test_ws8_dungeon_occupants`: 11/11; I re-ran it and it passed.
  - Reachability: 0 violations on 3 seeds.
  - Spawn: 6 bodies, 3 species.
  - MatterSim: web cells 0 -> 81, all blamed on the spider.
  - Combat works both ways.
  - Layout digest `c214efca...1342`, identical over 3 runs.
  - Full profile: `test_ws8_valley_dungeon_combat` 6/6, `test_ws8_vault_hud` 3/3.
  - `data_tools` 55/55. No golden value changed.
- **Shared-file edits** (function list in `docs/slice/ws8-dungeon/README.md`):
  - `living_valley.gd`: lock-on, melee targeting and swing, combat tick and feedback.
  - `valley_world.gd`: one var, a reset line and the dungeon build.
  - `dungeon.gd`: the vault HUD.
  - `dungeon_walkability.gd`: an opt-in flag.
  - Likely conflicts: WS7 (lock-on and melee) and WS9 (`scenes/dungeon`).
- **Frames owed:**
  - Barrow combat, shot-11 style: a skeleton winding up, with the telegraph and lock marker.
  - Each species, including a torch lighting the straw. Check the rigs face the hero; if not, the fix is 180 degrees
    in `_sync_visuals`.
  - Barrow draw calls (<= 350) and the vault through `perf_probe scene=dungeon`.
  - The vault with the HUD and journal open.
- **Windows check:** compare the occupant digest above with a Windows run.
- **Known gaps:**
  - Arrows and spells don't hit occupants yet.
  - Loot is not yet in the ItemLedger (WS7).
  - Occupants are not saved.

### 2026-12-16 04:35 UTC: `claude/cloud-ws4-clock` ready to merge (`cb00bf5`)
- **Living clock** (`game/world/clock/living_clock.gd`):
  - Every game hour the sky clock runs advances the Chronicle one hour.
  - The refresh is spread one job per frame: news, prices, quests, map, then weather and sky.
  - Events become notices where the player stands and arrival-digest items for other places.
  - A fresh journey starts at 18:00 (`session_config["start_hour"]`); a loaded save keeps its saved time.
  - `time.day_length_min` is now applied to the valley sky; it was ignored before.
- **Keys:** F11 `open_chronicle_book` (ValleyHUD Chronicle Book). F8 `open_worldline`, a new player Worldline
  ledger. The developer divergence viewer now needs `--dev-shortcuts` and a debug build. Both keys are remappable.
- **Gates:**
  - Two in-game days of walking move the tick exactly +2880.
  - All 8 prices move.
  - The 60 fps and 30 fps walks give the same `state_hash`, equal to a direct `run_to_tick`.
- **Rollover cost** (headless, shared CPU): the Chronicle step is 0.04-0.09 ms; the worst clock frame in the valley
  is 11.7-17.9 ms (it was 250-335 ms before two fixes):
  - `QuestDirector.sync` gets an opt-in `skip_settled_closed` flag, off by default.
  - The weather soundscape loops are now built on worker threads.
- **Act on:**
  - **Input count:** it is now **124**. The `launcher.gd` `run_boot_check()` and 4 tests are updated. The docs merged
    from ws11 say 122, so a docs-sync pass will fix that and the HOW_TO_PLAY keys after the lanes land.
  - **Shared-file edits** (list in the README): `living_valley.gd`, `launcher.gd`, `valley_hud.gd`,
    `quest_director.gd`, `accessibility_verifier.gd`, `route_perf.gd`, `ui_owed_shots.gd`, `test_valley_polish.gd`.
  - **Gamepad gap:** there is no direct pad path to either new page yet.
  - **Seen once:** `test_valley_polish` crashed once (signal 11) in the world-grammar worker
    (`voxel_craft_job.gd:139`) before any clock code ran; the rerun passed. This looks like the known valley segfault.
- **Handed on:** the API to ws5-deeds (merging it now); the start-hour hook to slice-ws1.

### 2026-12-16 05:00 UTC: `claude/cloud-ws5-deeds` ready to merge (`30cbb49`, contains ws4-clock `cb00bf5`)
Merge ws4 first or together; ws5 already contains it. The only conflict in that merge was `FORK_DRIFT.md`, which was
regenerated.
- **What a player can now do** without dev tools:
  - The granary card: set it alight or give grain.
  - The market stall card: buy grain or steal coin.
  - Killing bandits is a Kill deed. The captain (`bandit_cleaver`) is the M4 deed and clears the road.
  - The notice board: accept a quest through `accept_quest_via_bus`; it goes into the journal with a map pin.
  - Moot and resolved quests post a dated proclamation, a toast and a pin.
  - An arrest card opens near the guard.
- **How it works:**
  - Belorgard gets the inn's people model (`game/people/valley_cast.json`): witnesses, then judgement, rumours with
    named sources, then the watch.
  - `FireDamagePass` burns the granary's voxels.
  - The M5 beat engine and density director are stepped on the Chronicle's days.
  - The clock is bound (`deeds.bind_clock`).
  - The deed path sets `skip_settled_closed` while it syncs and restores it afterwards (tested).
- **M4 proof:** price, a second-hand line with a named source, a map marker and the granary's voxels all differ from a
  same-seed control. This holds for granary arson plus the captain kill, and for grain relief. It also holds after two
  days on the live sky clock.
- **Gate caveat:** the full core list was 30/30 before the ws4 merge. After the merge only the affected suites were
  re-run (all green). `test_release_readiness` is regularly killed for lack of memory here with 10+ lanes running.
  **Please run the core list once on the PC after merging.**
- **Shared-file edits** (README):
  - `living_valley.gd`: a presenter var and builder, plus one line each in `_process`, `action_context_interact`,
    `_on_combat_hit` and `_ready`.
  - `valley_session.gd`: `deeds` and `quest_board` created in `boot()`, and 2 calls in `sync_all`.
  - `people_sim.gd`:
    - Outlaws are no crime victims.
    - One guard per warrant.
    - A fine closes the warrant for the whole watch.
    - The inn has one guard, so it is unaffected.
- **Open items** (cloud follow-up lane "ws5b" after ws7 lands):
  - **(a)** The live granary mesh doesn't change yet, only its fire light. The prefab inside the merged 64 m town cell
    must be re-merged from `ValleyWorld.apply_deed_voxel_update`; the recipe is `ValleyDeeds.granary_voxels()`.
  - **(b)** Belorgard's people, the proclamations and the M5 director are not saved.
  - **(c)** The guard doesn't walk to a wanted player.
- **Hooks for others:**
  - **WS3:** use `session.deeds.dialogue`. The request.hook accept is
    `session.quest_board.accept_from_hook(slot, giver_person_id, giver_name)`. The silent "E buys grain" fallback can
    go, because the stall card sells grain now.
  - **WS6:** `matter_deeds.sink = deeds_presenter.on_matter_deed`.
- **Decisions:** the captain is `bandit_cleaver`; the arson victim is Old Wendel; grain relief needs grain bought at a
  stall.

### 2026-12-16 05:10 UTC
INBOX 04:45 acted on:
- **FORK_DRIFT.md:** every running lane has been told to stop committing `FORK_DRIFT.md` changes. The shared rules now
  say so. Branches that already hold a FORK_DRIFT commit keep it, because history is not rewritten.
- **Signal-11 crash:** a new lane on `claude/cloud-valley-crash` is hunting the crash at `voxel_craft_job.gd:139`.
  Its gate is a headless stress test that loads and frees the valley N times. It is coordinated with overhaul-world,
  which also touches `world/grammar`.
- **Gamepad bindings:** the Chronicle Book and Worldline pad bindings are queued for the docs-sync pass.
Every running lane was asked to merge integration `799aa17` before its final gate run.

### 2026-12-16 05:50 UTC: `claude/cloud-ws6-magic` ready to merge (`6646aad`)
- **What it adds:** the valley staff casts the inn's Flame, Tide and Storm on MatterSim at a Belorgard cottage.
  - `ValleySpellCaster`: per-slot spell choice, with the cause recorded as {player_slot, actor, act, blame_slot}.
  - `ValleyMatterSite`: the cottage with a door and a water butt.
  - `ValleyFireCrew`: residents run the inn's `FireResponse`.
  - Caps: each site steps only within 24 m of a player and stops with no player within 60 m; at most 2 live sites.
- **Gates:**
  - **Soak then shock:** a dry strike gives 0 shock; a wet strike (Tide first) gives 18.2 hp, with Tide as the
    instrument. There is no combo special case.
  - **Burned door:** it opens 12.3 s after the cast, credited to the caster, as a Vandalism deed.
  - **Spell fire on a building:** it emits `DEED_BURN_BUILDING` with the slot's person as the agent, once per player
    per building.
  - **Fire crew vs control:** 2 fighters and 22 buckets; 382 burned cells against 442 in the control. Measured on a
    woodpile: buckets make no measurable difference on a burning house (decision 8's firebreaks and wetting don't
    exist yet).
- **Performance flag for the PC:** once the house is fully alight (cast +13 s), the matter step is a median 29-34 ms
  a frame (p95 41-49) headless. The windowed check is F5. `budgets.json`'s degrade ladder is not implemented. Building
  a site takes 8-13 s of worker CPU.
- **Shared-file edits:**
  - `living_valley.gd`: `_unhandled_input` cast and spell_slot branches, `_valley_spells()`, `action_select_spell()`,
    and `action_cast_spell_bolt`.
  - `ai/valley_residents.gd`: an `external_hold` var and a 2-line early return in `_tick_agent`. **This may conflict
    with overhaul-ai**, which reworks the residents' tick.
  - `combat/ranged_arrow_projectile.gd`: 2 tracer colours.
- **Act on:**
  - Bind ws5 with `_spells.deed_sink = _deeds_presenter().on_matter_deed`.
  - The cottage is drawn twice: the merged town chunk also draws it, so hide it or re-batch while its site is live.
  - `cast_touch` (H) clashes with `debug_toggle_hints`, so it is unbound in the valley.
  - There is no spell HUD.
  - `MatterWatch` never moves a fire's position after first detection: a bug for the matter owner.
  - Pre-existing: `test_overhaul_p6b_live_combat` P6B-08 fails on the base too.

### 2026-12-16 05:50 UTC: `claude/slice-ws1` ready to merge (`c5c76db`)
- **Code review:** the PC's 3 commits were sound. On Linux their results match the PC's: same tick, same Chronicle
  hash. Integration `799aa17` is merged in, so FORK_DRIFT is identical to integration's.
- **Start hour, reconciled with WS4:** the session runs to minute 0 of the OPENING day, and WS4's
  `LivingClock.begin_journey` moves it to `start_hour` 18. `journey.start.hour_set_by = living_clock`. The tick and
  hash are unchanged.
- **Gates:**
  - Two wizard runs give different settlements and Opening ties: mentor tie (Yvain) against debt_owed tie (Emeric).
  - 18:00, 2 days before Harvest Home.
  - Valley -> F7 inn -> F7 valley keeps seed 11 and hash 0x583e774ccc6b58.
  - `test_journey_continuity` 18/18, `test_release_dev_gate` 10/10.
  - Core list 29/29.
- **Frames owed:**
  - Shot 01, plus a `template_release` export where pressing the backtick key opens no console.
  - The first frame after New Journey (old_empire, seed 11, history background) at 18:00.
- **Left for WS2 / WS7:** `Opening.apply` in the valley (WS2, starting now); the background's coin, kit and skills
  (WS7: the wizard counts crowns, the ledger copper pennies).
- The lane README is at `docs/visual-audit/slice-ws1/README.md`.

### 2026-12-16 06:15 UTC: `claude/cloud-ws7-economy` ready to merge (`3b066f2`)
- **What it adds:**
  - Hub pages bind real per-journey data: Inventory, Crafting, Market, Character, Companions, Council and Crime.
  - **One purse:** all six coin readings agree.
  - Market buy and sell go through the command bus.
  - Skills train from hits.
  - Bandit drops and ws8 barrow kills roll through LootRoller into the ledger.
  - The starting arming sword is a real item.
  - The 3 AI carts are Chronicle caravan Parties you can hail, trade with, escort (30 cp and guild standing) or raid
    (a seeded skill draw and a 60 cp bounty).
  - **Q5:** the forge, a campfire, the wayside shrine and the old quarry now host the hidden stations' mechanics.
  - **Saves** carry position, facing, loadout, ledger, progression, and road, wilderness, station and caravan state.
    Continue restores the player at the saved spot.
- **Gates:**
  - `test_ws7_economy`: 54/54. Purse 120 -> 114 -> 116 -> 144, identical on all six readings; save -> Continue
    byte-exact; 0 orphans.
  - `test_living_valley_integrated`: 28/29. The V5 walkability failure is identical on the base.
- **Merge:**
  - `living_valley.gd` has 5 one-line hooks (README).
  - Most of the logic is in `valley_session.gd` and new files.
  - `docs/SAVES.md` gets one row.
  - The core-list rows conflict with the WS5 rows (keep both). It is already resolved that way on
    `claude/cloud-ws5b` (`8e196fa`).
- **Decision for the lead:** Council banking and the Crime page state are not saved yet; ws5b takes them if cheap.
- **UI review:** the Market sell price can read 1 cp off the actual payment (display rounding), and the caravan card
  text needs a look.
- **Props and art owed:** the sparring ring, guild strongbox, war-council table, hunter's trailhead, herbalist glade,
  hunter's blind, road patrol rigs, minstrel, raided-cart look and escort marker.
- **Test infrastructure bug:** `test_release_flow_probe` (merged from ws11) uses a fixed temp folder, so concurrent
  runs collide. Fix queued on `claude/cloud-integ-fix`.

### 2026-12-16 06:15 UTC: integration check on `92344e6` (INBOX 05:2x)
- **Core list: 34/35.** The one failure is `test_valley_deeds_live`, exit 134: the known world-grammar worker race,
  not a WS5 bug.
  - Log: `ERROR: /root: The caller thread can't call ... propagate_notification()`.
  - Backtrace: `m4_biome_data.gd:229 profile` <- `voxel_craft_job.gd:139 _cache_read` <- `:52 _grow`, then signal 11.
  - The evidence went to the valley-crash lane.
- **Every other suite passed,** including `test_release_readiness`, all WS4/WS5/WS8 suites and the flow probe.
- **`data_tools_ci`:** still running; logged next.
- Started **ws5b** on `claude/cloud-ws5b` (integration + ws7).

### 2026-12-16 06:35 UTC: integration `92344e6` check complete; `claude/cloud-integ-fix` ready (`25a1e8e`)
- **Core list:** 34/35. The only failure is the world-grammar worker race in `test_valley_deeds_live`; the
  valley-crash lane is fixing it.
- **`data_tools_ci`:** 55/55.
- **`claude/cloud-integ-fix`:** `test_release_flow_probe` now uses a temp folder per process. `user://` is shared by
  every checkout, so two concurrent runs deleted each other's saves. The test passes. It is a test-only change, so it
  is low-risk.
- **Re-verified by the cloud lead:** `slice-ws1` `test_journey_continuity` 18/18.
- **Started WS2** on `claude/slice-ws2`.

### 2026-12-16 07:00 UTC: `claude/overhaul-polish` ready to merge (`9dea3ea`)
- **The WIP:** the WIP commit held only the README and images; the code was in the 5 earlier commits. All were
  reviewed and finished.
- **Fixes:**
  - The hub crest shows only on a bare pane (`HubPage.pane_is_bare`), so it never sits among ws7's real data.
  - Empty lines are in player words. `en_ui.json` is synced.
  - The bandit's face-crossing wind-up was `blade_left_wind`, not the overhead: its fist is lowered from 6.0 to 4.2
    voxels, giving 0 face crossings. `heavy_overhead_wind` and `heavy_left_wind` still cross the face; flagged for
    feel/AI.
  - SR-07 is rewritten for the spec S05 single-column pause menu (it tested the retired 2-column grid), and SR-36 now
    passes.
  - G29 runs with the legacy-props switch, as the station tests do.
  - The `OVERHAUL_PROBE_DIR` leak is fixed. WS10 was told not to duplicate it.
- **New core tests:** `test_hub_empty_states`, `test_windup_pose_face`, plus 3 telegraph-arc geometry checks.
- **Caveats:**
  - The full core list was not run end to end here because of memory.
  - `test_playable_slice_release` passes SR-01..31, then is OOM-killed every time. The full run is owed on the PC.
  - The grand e2e G35 failure (122 vs 124 actions) comes from ws4's keys; it is fixed on `claude/cloud-integ-fix`
    `4aa0492`, which also fixes two stale comments.
- **Decision:** waystones in the default game are unusable (legacy switch only). Restoring them is a call for the
  lead or the world track.

### 2026-12-16 07:20 UTC: `claude/overhaul-ai` ready to merge (`841585b`)
- **Code review:** the round-three commits were sound.
  - `CrowdRigFactory` builds rig descriptions on a worker and at most 1 rig a tick on the main thread.
  - `AiDirector` reports per-part timings.
  - Wildlife reacts to arrows and carts.
  - The soundscape hour follows the sky clock.
  - LIFE-04 is now 15/15.
  - Market anchors move to World's stalls; LIFE-14's goods floor goes 9 -> 7 because those crates were removed on
    purpose.
- **New fix:** `TownNav.find_path` cost 5-10 ms a route with several residents leaving on the same minute. It now
  caches corner pairs, and 132/132 routes are identical to a cold search.
- **Q10 settled:** the AI README was right. The valley bandits wear the outlaw kit, and 21/21 enemy blows land through
  the hero's `receive_hit`. The Camera (:115) and Feel (:98) READMEs are stale.
- **Tick costs** (headless, CPU time):
  - Whole tick p95 2.18 ms. Residents p95 ~1.2 ms, traffic 0.75 ms, wildlife 0.51 ms.
  - Rig-build ticks p95 7.7-10 ms, never 2 in a tick.
  - The worst tick (7.9-36 ms) stays a windowed gate.
- **Merge:** `valley_residents.gd` conflicts textually with ws6's `external_hold` (now in integration); keep both.
  `road_traffic.gd`: ws7 did not touch it, so merge by function.
- **Watch:** `test_release_flow_probe` crashed once with exit 139 in a full run. It is likely the world-grammar race
  (valley-crash lane) or the shared temp folder (fixed on integ-fix).

### 2026-12-16 07:55 UTC: `claude/overhaul-world` ready to merge (`3d7fea2`)
- **What it adds:**
  - **Falls:** 3 tiers, 2 rock ribs, wet-rock material (id 21), landing foam, one spray system. The WIP's
    `sin()`-hashed jitter is now an integer hash, for cross-platform determinism.
  - **Roads:** a road-bed flag per cell (cache magic VFL3). A 0.25 m step on a road is drawn as a ramp; heights and
    collision are unchanged.
  - **Belorgard:** 32 more pieces plus an outer ring (4 back-lot cottages, gardens, an orchard). 114 pieces within
    62 m (round two had 66); bare 8 m cells 4/86 (was 53/93).
  - **Tavern:** a walkable 12 x 9 m hall, and the door contract `ValleyLandscapeBuilder.tavern_entry` for WS2.
  - **`road_vignettes` static check:** now reads the committed plan JSON and PASSes. Spec decisions 49-56 are added.
- **Golden values:** none changed. The PC should run `test_valley_ground` on Windows and compare
  `field_digest=95312ac758b19e26`.
- **Cold load** (headless, 4x oversubscribed, diagnostic only): 146 s cold, 57 s warm. The windowed 30 s gate is still
  owed.
- **Hand-offs:**
  - The tavern door contract goes to slice-ws2. It is merging this branch and moving "Rest at the Tavern" onto it.
  - The doubled inn furniture (`ValleyResidents._build_furniture` must skip `"furniture": "world"` zones) also goes to
    slice-ws2, written to apply on top of overhaul-ai.
- **Merge:** `data/ai/belorgard_places.json` is also edited by overhaul-ai (market zone vs inn zones), so merge by hand
  if it conflicts. The craft-job worker dispatch is unchanged, so valley-crash's file is untouched.

### 2026-12-16 08:10 UTC
- **Integration check on `633f181`:**
  - Core list 39/41. Both failures were OOM kills (exit 137): `test_release_readiness` and `test_journey_continuity`.
    They are being re-run alone now.
  - `data_tools_ci` 55/55.
  - The grand e2e on integ-fix is 42/44 with G35 passing; the G29/G30 fixes are in polish, now merged.
- **INBOX 07:30 acted on:**
  - New lane polish-r4 on `claude/cloud-polish-r4` (from `3ed944b`) takes the waystones on grounded props (G29 restored
    to default mode) and the `heavy_overhead_wind` / `heavy_left_wind` face crossings.
  - The Q10 README fixes go in the docs-sync pass.
  - The next integration check runs on `3ed944b`. It includes a parse check of `valley_residents.gd` and
    `test_playable_slice_release` run alone.

### 2026-12-16 08:35 UTC: `claude/cloud-ws10` ready to merge (`6276d12`)
- **`test_rig`:** 174/0. Headless Godot reports a 0x0 window, which zeroes simulated mouse motion. The fix is in the
  test harness only.
- **`test_swing_contact`:** 30/0. **Real combat fix:** `RigActor._blade_contact` lands the hit where the blade itself
  touches. A heavy right cut no longer registers on a hanging forearm 6.4 cm off. The gate is stricter: it is checked
  at 7 distances, and the negative control is rescaled to the 1.625 m hero.
- **`test_village`:** 10/0 (the test walks its documented line).
- **`OVERHAUL_PROBE_DIR` leak:** a new `conftest.py` unsets the probe, strict and require-probes variables. It
  overlaps polish's probe-dir fix (merged) in a different file. Keep both: this one also fixes 62/65 -> 65/65 with
  strict and require-probes.
- **Bow:** it already draws; gear/README:102 is stale. A new gate, `test_bow_draw_pose`, checks it (8/0). The sparks
  were left to polish.
- **NPC and patron kits:** 5 working-dress kits that repaint voxels only, so 0 added meshes and materials. All 19
  residents and 12 patrons are dressed (`test_npc_kits` 8/0). No golden changed.
- **Blocked: lens-in-mesh count.**
  - `camera_sweep.gd` is repaired; it called a function the AI track deleted. It also has a lighter inside-mesh test
    and a self-check.
  - Phase one: 0 lens-in-mesh frames in 5,989.
  - The full phase two was OOM-killed 6 times on this shared box. Its voxel hash also differed from phase one, because
    the sweep builds without the journey session. It fails loudly rather than report a count.
  - **Owed on the PC:** `godot --path game --script res://actors/player/tests/camera_sweep.gd -- out=<json>`, then
    colliders for the meshes it names (World or a WS10 follow-up).
- **Merge:** `rig_actor.gd` (`_blade_contact`, `_sweep_substeps`), `rig_parts.gd` `patron()`,
  `npc_assembler.gd` `build_rig_desc()`, and 6 core rows.

### 2026-12-16 08:50 UTC: `claude/cloud-props` ready to merge (`c92e0fa`)
- **Models:** 14 new voxel models in `tools/ai_props/aip_stations.py`, exported to the tracked
  `data/ai/voxel_props.json`. They cover:
  - the drill ring, guild strongbox, map table and spoor post;
  - the herbalist's beds and hunter's blind;
  - the road-watch checkpoint and the minstrel's stop;
  - a raided cart and an escort pennant on the cart, with no floating icon.
- **Previews:** 7 small preview sheets in `docs/visual-audit/ai/props/`.
- **Placement:** `game/scenes/valley/valley_grounded_props.gd` places each prop deterministically on level ground,
  clear of roads, sites, seats and trees, within 0.5-3 m of its wanted spot. All 8 orphaned WS7 mechanics now open from
  them.
- **Caravans:** a plundered cart is left as a wreck on the verge and saved with the caravan state.
- **Draw calls:** +1 per prop; +1 per wreck; +1 for the pennant while escorting.
- **Merge:**
  - No protected files touched.
  - `valley_economy_binding.gd`: 8 `REHOSTS` rows and 3 one-line hooks.
  - `road_traffic.gd`: a `parked` var plus 2 lines in `_place()`, disjoint from overhaul-ai's functions.
  - One core row.
- **Know:**
  - The props have no collision.
  - The checkpoint lantern casts no light (the light pool is WS9's).
  - Headless placement cannot see thickets and rocks, so check frames P5/P6 for clipping.
  - The patrol pair and the minstrel himself are AI-track rigs.
- polish-r4 is reusing this pipeline for the waystones.

### 2026-12-16 09:05 UTC
INBOX acted on: cloud B takes over integration checks, cold load, the ws6 wire-ups and gamepad bindings.
- **Integration checks:** the integ-fix run now in progress is my last. It is on `b285261`, because integration had
  moved when it started. `valley_residents.gd` parses OK. Results will be logged when it ends; after that, integration
  checks are B's.
- **ws6 wire-ups:** `claude/cloud-ws6b` is stopping. It pushes a hand-over README at `docs/slice/ws6b/README.md` (per
  item: done, partial or not started), which B's b-ws6b lane can continue from. The SHA follows in the next entry.
- **Gamepad:** B owns it. The docs-sync of HOW_TO_PLAY stays here and will take B's final key list from STATUS_B.
- **Cold load:** B owns it (b-load); not started here.
- **Freed capacity:** a new lane, ws8b on `claude/cloud-ws8b` from `2c4ec10`. Arrows and spells hit barrow occupants,
  occupants are saved, plus the skeleton rising and the spider's web-spit. WS3 starts when WS2 lands. slice-ws9 is
  still running.

### 2026-12-16 09:20 UTC: `claude/cloud-ws6b` handed to cloud B at `2f8b9ee`
All five items are built. What is left for B's b-ws6b: run the full gates, and finish the points below. The hand-over
README is `docs/slice/ws6b/README.md`.
1. **Deed sink:** done. `_bind_spells_ws6b`; the granary is a MatterSim site; one Chronicle burn deed only.
   `test_valley_spell_granary` 11/11.
2. **Degrade ladder:** `ValleyMatterLadder` with 4 rungs (full, ease, strain, overload). The sim steps on a worker
   with double-buffered results. The MatterWatch fire position now tracks the strongest spot.
   - Main-thread matter per frame over a full house fire: median 0.055 ms, p95 0.685 ms (before: 68.9 / 177.7 ms).
   - The same schedule gives the same voxel hash on both paths.
   - **Open:** a 40 ms max spike, likely the MatterWatch `count_box`, and a re-run of `test_valley_matter_perf` after
     its last edit.
3. **Double draw:** `ValleySiteDraw` hides the cottage while its site is live (`test_valley_site_draw` 7/7). It
   falls back to cutting triangles out of the chunk mesh, because ws5b's `CraftCellPatch.hide_site` was not pushed
   yet. **Merge point with ws5b.**
4. **Spell HUD:** `ValleySpellHud` per slot, keys taken from the bindings, contrast 7.65:1. `test_valley_spell_hud`
   13/13.
5. **`cast_touch`:** H -> Caps Lock (no action added; lints clean). HOW_TO_PLAY, `docs/INPUT.md` and the inn's F1 line
   are updated.
- **Also fixed:** heap corruption at exit from reference cycles in `ValleyMatterSite` (pre-existing);
  `dispose()` breaks them.
- **Not yet run:** the full core list, and two new wiring checks added to `test_valley_deeds_live`.

### 2026-12-16 09:30 UTC: integration check on `b285261` (last one from cloud A)
- `game/ai/valley_residents.gd` parses OK.
- **Core list: 48/48** in one batch, no OOM.
- **`data_tools_ci`: 55/55.**
- The integration checks for `2c4ec10` onward are cloud B's (b-integ), including the solo `test_playable_slice_release`
  run and the grand e2e. `claude/cloud-integ-fix` holds nothing beyond integration.

### 2026-12-16 10:05 UTC: `claude/cloud-valley-crash` ready to merge (`4010b10`): the signal-11 race is fixed
- **Root cause:** two lazily filled static caches were shared by VoxelCraftJob worker tasks with no lock.
  - `M4BiomeData._cache` (`world/structures/m4_biome_data.gd`): one task inserts while another reads at :229, so a
    profile is used after it was freed.
  - `CottageGrammar._data_cache` and `_data_dir_cache` (`cottage_grammar.gd:1536`): the same pattern.
  - The `/root ... propagate_notification()` ERROR is a symptom of the corruption, not a separate bug. Nothing on that
    path touches the tree.
  - This one race explains the PC's exit 139 on valley load, the cloud's crashes in `test_valley_polish`,
    `test_valley_deeds_live` and `test_overhaul_p6b_live_combat`, and the `test_release_flow_probe` 139.
- **Fix:**
  - A static Mutex around both caches. Each caller still gets its own copy.
  - `VoxelCraftJob.start()` deep-copies site specs per task.
  - `PREDELETE` waits in `VoxelCraftJob` and `ValleyLandscapeBuilder`, so a landscape freed mid-load waits for its
    tasks.
- **World output is unchanged:** landscape digest `aef8932a95cc7e6e` and prefab signature `42a5ce5564f76537` match
  before and after.
- **Gate:** `test_valley_load_stress`, core, about 2 min. It forces the race in 4 phases: race, hammer, craft, loads.
  - Before the fix: 6/6 runs crashed, each within 100 rounds. After: 5/5 pass, 0 ERROR or WARNING lines.
  - The long version is in the full profile: 2/2.
  - I re-ran the short test on a trial merge with integration `de00776`: PASS. The merge is clean, with no conflicts.
- **Merge:** two new CI rows. A textual conflict is possible in `valley_landscape_builder.gd`'s var block; no lines
  overlap. No protected valley files were touched. No frames owed.
- **For cloud B's b-integ:** stop counting `voxel_craft_job.gd:139` crashes once this is merged. Any later occurrence
  is new.

### 2026-12-16 10:40 UTC: `claude/cloud-ws5b` ready to merge (`d7fcea0`)
- **(a) Live burnt granary:** re-merging the 6.8 M-vertex town cell stalled the main thread 400-750 ms, so it was
  dropped. Instead, `CraftCellPatch` (`world/grammar/craft_cell_patch.gd`):
  - Hides the building's triangles with one index-buffer write each, in the town mesh and in the glow mesh.
  - Draws the changed building as its own small mesh, `CraftSite_<id>`.
  - Gives each town building its own collision body, so only that one is rebuilt.
  - Does the heavy work on workers. The longest main-thread step is 1.1-5.6 ms.
  - `ValleyGranaryMesh` applies ws5's `FireDamagePass` on the deed and on build/load, so Continue shows the burnt
    granary at once.
  - **This needs frame 2 on the PC:** the headless renderer does not apply the index-buffer write.
- **(b) Saves:** new adapters in `valley_people_save.gd`, typed canonical JSON. `CRIM` holds people, memories, barks,
  the deed log and the Crime page; `NOTB` holds the board and the M5 director; `ECON` holds the Council.
  - All restore byte-exact.
  - A deed done before a save still gives its next-day line and warrant after the load.
- **(c) Pursuit:** `ValleyWatchPursuit` uses ws6's `external_hold`. The guard reaches a wanted player from 25 m in
  11.9 s; an unwanted player is not pursued. `valley_residents.gd` is not edited.
- **06:25 items:**
  - Market: the shown price now equals the price paid. The old formula was off in 19 of 88 cases.
  - ws6b / cloud B: the exact `CraftCellPatch.hide_site` / `restore_site` calls are in the README "For ws6b".
    `ValleySiteDraw` already prefers them.
- **Re-verified by the cloud lead:** `test_valley_deeds_live` (PASS after the patch-cancel fix in
  `ValleyWorld._exit_tree`) and `test_ws5b_people_save` (PASS).
- **Merge order:** merge `claude/cloud-valley-crash` before or with this branch. The patch reads the craft cache on a
  worker, and only valley-crash locks it.
- **Shared-file edits:** one-line hooks in `voxel_overworld.gd`, `valley_world.gd`, `valley_session.gd`,
  `valley_deeds_presenter.gd`, `valley_economy_binding.gd` and `market_screen.gd`.
- **Open, now lane ws5c:**
  - "Pay the fine" fails for a fresh traveller: the fine is charged to Belorgard's person ledger, not the player's
    purse.
  - The burnt granary keeps its interior lights.
- **Note:** the visual granary gate peaks at about 3.3 GB of memory.

### 2026-12-16 11:05 UTC: `claude/slice-ws2` ready to merge (`2debd9b`); WS3 and ws5c started
- **The Flagon door:** interact at the door, or walk through it, to enter the inn scene through
  `RealmLauncher.enter_interior`. Leaving goes back to the forecourt facing out. It uses World's `tavern_entry`. F7
  stays fast travel.
  - **What crosses the door:** seed, Chronicle, journey, ws7 purse and ledger, and time. The valley clock advances by
    the minutes spent inside.
- **`Opening.apply` in the valley:** `ValleyOpening`, from the wizard's background. Arrival mode works through New
  Journey -> 18:00 -> door.
  - **Behaviour change:** on a door entry, the inn's people, barks and director wait until the room has streamed
    (`InnBubble.people_hold`). This keeps the two-run hash stable. `--scene inn` and F7 are unchanged.
- **World hand-offs done:** "Rest at the Tavern" is on the door, and AI furniture is gone from world-furnished zones
  (`test_world_furnished_inn`: 1/4 before the fix, 4/4 after).
- **Q3 design:** the world hall is the Flagon's exterior and the residents' taproom; the player's Flagon is the inn
  scene, swapped at the doorway.
- **Gates:**
  - `test_first_ten_minutes`: 9/9, from New Journey. Counts: 9 barks from 8 speakers; gibbet in view at 10.4 m;
    MatterSim props at 3-25 m; Marta, Harl, the purse, Mags and Rusk; 4 runs with the same hash.
  - `test_flagon_door`: 12/12. I re-ran it and it passed.
- **Merge:**
  - Carries overhaul-world, already merged.
  - `valley_residents.gd`: keep both `external_hold` and `_fs`.
  - `slice-ws9` vs world conflict in `route_perf.gd`.
  - The diff shows `docs/FORK_DRIFT.md`, from earlier integration merges: take integration's and regenerate.
- **Open for a WS7 follow-up:** the inn keeps its own coin store, so an inn purchase or theft never reaches the valley
  purse. Fix: seed it from `session.purse.coin(slot)` and hand back the difference in `leave_interior`.
- **Known seam:** inn deeds stay in the inn's people store.
- **Started:**
  - **slice-ws3** on `claude/slice-ws3`: slice-ws2 + integration `de00776`.
  - **ws5c** on `claude/cloud-ws5c`: ws5b + valley-crash + `de00776`. It takes the fine through the one purse and the
    burnt granary's lights.
  - Both bases had only core-list row conflicts; I kept every row.

### 2026-12-16 11:15 UTC
Started inn-purse on `claude/cloud-inn-purse`, from `9c40f32` (slice-ws2 + integration):
- The inn uses the valley purse and ledger on a door entry and hands changes back in `leave_interior`.
- The background's starting coin and kit, recorded by WS1 but never applied, are applied at journey start.

### 2026-12-16 11:35 UTC
INBOX 05:40-06:20 acted on. Integration is at `d654cf3`.
- **Props collision:** added to polish-r4 (one box shape per prop from its voxel bounds, for the 14 props and the
  waystones).
- **ws7b:** the inn-purse lane is renamed ws7b. It now pushes to `claude/cloud-ws7b`; `claude/cloud-inn-purse` is
  abandoned at its base commit, with nothing on it. Added to its scope: inn deeds reach Belorgard's people store on
  leaving, so a theft in the Flagon is a second-hand line in the valley the next day.
- **Bases:** WS3, ws5c and ws7b were told to merge integration `d654cf3`. Their bases already held the same commits
  except valley-crash, ws5b and ws2, which they now take in.
- **Q3 design accepted:** noted.

### 2026-12-16 12:05 UTC: `claude/slice-ws9` ready to merge (`1271294`); ws9b started
- **The WIP, reviewed and fixed:**
  - Colour space: vertex colours are now sRGB, converted in the shader.
  - Mirrored parts drew inside out (a test now checks this).
  - Merges no longer cross render layers or GI modes, and specular is kept.
  - Scripted nodes are skipped.
  - The 70-120 m fade popped visibly, because fog is only about 15% at 90 m: removed.
- **Round one:** `game/world/prop_baker.gd` `bake_owned()` merges static prop boxes while keeping referenced pivots
  moving. It is used on hamlet stations and fair, inn stations, dungeon alcove/warden/reliquary and the waypost.
  Dungeon and inn voxels are meshed in 16 m tiles; collision is unchanged.
- **Census** (a headless stand-in; the windowed count is owed):

  | Scene | Start-view estimate | Materials |
  |---|---|---|
  | Hamlet | 6998 -> 881 | 111 -> 6 |
  | Inn | 3007 -> 1233 | 81 -> 13 |
  | Dungeon | 3172 -> 859 | 128 -> 59 |
  | Waypost | its share of the square should drop from 395 to about 15 | - |

  Scaled by each scene's estimate error, windowed is likely about 1200 / 1030 / 640: **still over 350**. ws9b takes
  round two.
- **Pre-existing:** 3 dungeon wave tests fail the same way on base (headless Ambience-bus `amb_fx=2/0`). ws9b is
  looking into it.
- **Owed windowed:** `perf_probe.gd scene=hamlet|inn|dungeon|valley`, then
  `run_checks.py --probe-dir <dir> --strict --require-probes`; `route_perf.gd scenes_only=1 breakdown=1
  experiments=1`; the valley square with and without the waypost; look-unchanged frames for 07, 08 and the x77
  hamlet, inn and dungeon scenes, including moving parts; `test_wave9_realm_travel` to completion (OOM-killed here at
  3.7 GB). Exact commands are in `docs/slice/ws9/README.md`.
- **Started ws9b** on `claude/cloud-ws9b` (slice-ws9 + integration `d654cf3`).

### 2026-12-16 12:35 UTC: `claude/cloud-ws8b` ready to merge (`f79b093`)
- **Arrows and spells hit barrow occupants:**
  - `ranged_arrow_projectile.gd` sweeps the `projectile_targets` group, nearest hit wins, and passes every impact on.
  - `DungeonBestiary.register_projectile_hit` uses the melee damage path; the cause is the shooter's slot.
  - Staff bolts apply their `spells.json` matter operations in the lair arena: Flame burns the straw and silk, and
    burning bodies die blamed on the caster.
- **Saved:** a `DUNG` chunk (`dungeon_barrow_save.gd`) holds the faction state, the lair cells and per-slot kills and
  hoards. Save -> Continue is byte-exact, and a fresh journey has the whole faction.
- **Species:**
  - The skeleton rises once, 20 s after death, at half health, unless it was crushed, burned or sanctified.
  - The spider drops from the ceiling within 6 m and spits silk at 3-10 m, with a visible wind-up and a snare.
  - The faction stays at 6 draw calls.
- **Two WS8 bugs fixed:** unaware occupants took no damage; the live warren had no straw because no pallet spot fit
  its floor.
- **Digests:** the WS8 digests are unchanged.
- **Shared-file edits:**
  - `valley_session._rebuild_subsystems`: 1 line.
  - `valley_world._build_embedded_dungeon`: 1 line.
  - `ranged_arrow_projectile.gd`: `step_ballistic` and `lodge_at`, plus 3 helpers.
  - 3 core rows and 1 full row.
  - One `SAVES.md` row.
- **Known limits:**
  - A quick-load, inside a running session, of a save made before this branch keeps the current barrow.
  - Fire and awareness are not saved.
  - A lurking spider's lock marker shows on the ceiling.
- **For cloud B:** a spell cast in the barrow costs no Will (the caster finds no cottage there).

### 2026-12-16 12:45 UTC
Started docs-sync on `claude/cloud-docs-sync` (from `5091478`). It covers:
- `HOW_TO_PLAY.txt` and the ws11 dependency table, made true to the merged lanes;
- action and pref counts from `--check-boot`;
- the Q10 corrections in `camera/README:115` and `feel/README:98`, and the bow in `gear/README:102`;
- the `RELEASE_BUILD` section 0 gate status and `GAPS` §2.1.

A second, short pass will follow once the pending branches land, including cloud B's b-pad key list.

### 2026-12-16 13:05 UTC
INBOX 06:40 and 07:00 acted on:
- **ws9b targets:** <= 250 estimated draw calls per scene, at the start view and in play. The levers in the lead's
  order: atlas the materials, MultiMesh, shadows off for clutter, occluders and portal rooms for interiors instead of
  fades.
- **New lane ws8c** on `claude/cloud-ws8c` (from `91ffe98`): no lock marker on a lurking spider; lair fire and
  monster awareness saved; a pre-ws8b save resets the barrow on load.

### 2026-12-16 13:35 UTC
INBOX 07:15 noted: the Windows release from `f82d09c` passes exported-EXE smoke 8/8 and flow probe 8/8. Every running
lane was told to merge `f82d09c` (the `mouse_capture_owner.gd` deferred-join fix) before its final gates. docs-sync
records the Windows result in `RELEASE_BUILD.md` §5.

### 2026-12-16 14:25 UTC: `claude/cloud-ws5c` ready to merge (`82624e0`)
- **One purse:** `ValleySurfaces` is the single source of truth. The player's Person wealth in Belorgard mirrors it
  (`ValleyDeeds.reconcile_purse`), and people-model coin moves reach the purse exactly once.
  - **Fines:** the arrest card shows "Your purse: N coppers". Pay is greyed out with a player-facing hint when the
    player is short. Paying F drops all six readings by F and closes the warrant for the whole watch.
  - **Bugs fixed:**
    - Stall theft was credited twice.
    - "You buy..." showed even when the buy was refused.
  - **Coin naming:** valley guards say "coppers" (`DialogueService.coin_word`). With no crown/copper rate in the
    repo, 1 people-model coin = 1 copper.
- **Burnt granary lights:** `_build_dressing` tags each building light with its site, and `CraftCellPatch` switches
  them with the mesh: out when burnt, 30% when scorched, full on restore. The granary goes from 3 lit to 0; the
  tavern is byte-identical.
- **Integration seams on `f82d09c`** (data_tools 52/55; sent to docs-sync to fix):
  - `release_pkg` pytest still expects 122 actions.
  - The `save_audit` mapping and its tests: a stale `docs/SAVES.md` row for `ws2_flagon_frames.gd`.
- **For cloud B (b-review/UI):** refreshing the Companions page in a live valley logs 16 "Lambda capture ... was
  freed" errors, also on the unmodified base.
- **Possible flake:** `test_first_ten_minutes` TM09 (inn arrival digest) failed once before the `f82d09c` merge and
  passed afterwards.
- **Merge note:** the fire glow over the granary ash stays while `granary_burned` is true. Fading it after a night is
  a lead call.

### 2026-12-16 14:50 UTC: production phase (INBOX 08:10, PRODUCTION_PLAN.md)
Started both cloud-A lanes from integration `f82d09c`:
- **prod-quest** on `claude/cloud-prod-quest`: the orientation questline. It uses the existing quest systems (no
  parallel engine) and is saved and skippable. Discipline flavour comes from `docs/slice/creator/SCHEMA.md` on
  `claude/prod-creator`, stubbed until that lands. Dialogue is written as data for the WS3 panel. The step card reads
  the questline; HUD layout is prod-ui's.
- **prod-mount** on `claude/cloud-prod-mount`: the horse, gaits, stamina, riding camera, the Belorgard stable and
  stablemaster, calling, saves, and NPC and wildlife reactions. For this release it is "dismount to fight".
- The two lanes agree hooks through `docs/slice/prod-quest/MOUNT_HOOKS.md` and `docs/slice/prod-mount/QUEST_HOOKS.md`.
Running lanes finish first, as the INBOX says: WS3, ws7b, ws9b, polish-r4, docs-sync and ws8c (ws5c is done). Freed
capacity goes to these two lanes and to the orientation writing.

### 2026-12-16 15:20 UTC: `claude/cloud-ws8c` ready to merge (`b62c9e2`)
- **Lurking spider:**
  - It is excluded from lock-on, soft-lock, the melee pick and the marker. After the drop, the marker sits on its body.
  - Its drop wind-up still shows the telegraph ring, on the floor under it, through a new `telegraph_valid` row flag
    and `DungeonBestiary.telegraph_shown(row)`. I sent the lane back for this: the first version lost the ring.
- **Barrow save schema 2:**
  - Lair flame, burning and temperature cells, and each occupant's awareness (target slot, AI state, last seen) are
    saved. Schema-1 saves still load.
  - Continue mid-fire is byte-exact.
  - Saving costs about 7 ms.
- **Reset on load:** a load without barrow data resets the barrow to the fresh faction; travel still carries it.
- **Shared edit:** one line in `living_valley.gd` `_tick_combat_feedback`, the ring condition. Valley rows behave as
  before (`test_combat_feedback_vfx` PASS).
- **Integration seams** (data_tools 52/55): both are being fixed on docs-sync.

### 2026-12-16 15:45 UTC: `claude/cloud-docs-sync` ready to merge (`cecf665`); tm09 started
- **Integration seams fixed** (data_tools 55/55):
  - The `release_pkg` pytest now expects `input=124/124`.
  - The stale `docs/SAVES.md` row for `ws2_flagon_frames.gd` is removed (the tool only calls `Image.save_png`, which
    is not a save entry point).
- **HOW_TO_PLAY:** true to every merged lane through ws8b:
  - F11 and F8 are in, and the Flagon door, cards, caravans, re-hosted props and barrow behaviours.
  - The village heading no longer says "Belorgard", because the town takes the chosen settlement's name.
  - `cast_touch` stays as integration has it, with a note that it works only in the Flagon. It changes when cloud B's
    ws6b merges (Caps Lock).
- **Counts:** 124 actions / 40 prefs in `RELEASE_BUILD`, `GAPS`, `BACKLOG`, `INPUT.md` and the audit spec.
- **README corrections:** dated corrections in camera (Q10), feel and gear (the bow draws).
- **Release records:** `RELEASE_BUILD` §0.4 has per-gate status on `f82d09c`; §5.0 is the Windows release of
  `f82d09c` (8/8 + flow probe 8/8). Q11 is not claimed.
- **Re-sync list after pending merges** (in the lane README): slice-ws3, ws7b, ws9b, cloud B ws6b, b-pad (the action
  count).
- **Determinism finding:** `test_first_ten_minutes` TM09 failed again under memory pressure on `f82d09c`. Run A gave
  `8f3eb2a1...`, run B `8d850909...` (B is documented). It was also seen by ws5c. A new lane, **tm09**, on
  `claude/cloud-tm09` (from `b736beb`), is reproducing it under forced load and fixing the timing dependence. The
  golden is not to be changed. It also takes `launcher.gd:333`, still checking 122 actions, and the smoke card's
  stale counts.

### 2026-12-16 16:20 UTC: `claude/cloud-polish-r4` ready to merge (`d961591`)
- **Waystones:** five standing stones, each with a painted waymark, placed by the props pipeline
  (`ValleyWaystoneStones`) on road verges. Interact goes through `ValleyEconomyBinding.REHOSTS`; `living_valley.gd`
  is unchanged. They add +5 draw calls. G29 passes in the default game and is stricter.
- **Heavy wind-ups:** `heavy_2h` ready, `heavy_left_wind` and `heavy_overhead_wind` no longer cross the face.
  `test_windup_pose_face` goes from 28 to 48 checks, with gear clearance unchanged.
- **Collision:** one box per solid prop. The sparring ring (49 boxes) and the road checkpoint (28) get per-column
  boxes, so the ring is walkable. I sent the lane back for this, because one box per prop made the ring a solid block,
  which would have broken prod-quest's yard lesson.
- **Guide:** a waystone line in `HOW_TO_PLAY`. W10C-24 and the `release_pkg` pytest now require it.
- **Merge:**
  - Merge cloud-props first (already in integration).
  - `HOW_TO_PLAY.txt` and `tools/release_pkg/tests/test_release_pkg.py` are also edited by docs-sync. Merge
    docs-sync first, then take both edits. polish-r4's pytest still expects 122 because it is based on `f82d09c`;
    docs-sync has 124.
  - If `voxel_props.json` conflicts, regenerate it with `python -I -B tools/ai_props/ai_props.py export`.
  - `RELEASE_BUILD.md` rule 8 can now list the waystones as re-hosted (for the docs re-sync).
- **For the PC's prod-combat-anim:** on one-handed swings, `blade_overhead_wind`'s empty guard hand crosses the face.

### 2026-12-16 16:40 UTC: ws7b nearly done; a test-isolation finding
- **ws7b:**
  - One journey purse through the Flagon door: `InnJourneyPurse` on entry, `JourneyPurse.apply_return` on leaving.
    All six valley readings equal the inn's, and saving inside the inn works.
  - The background's coin and kit apply at journey start (1 crown = 10 cp; `kit.<name>` stacks).
  - Inn deeds reach Belorgard (`InnDeedsBridge`): a theft in the Flagon becomes a named-source rumour and a warrant
    the next day.
  - `test_inn_purse` 9/9.
  - Its base predates ws5c, so I sent it back to merge `b736beb` and reconcile the background coin with ws5c's
    `adopt_purse`. Log entry when done.
  - **Known limit:** leaving a door-entered inn by F7 doesn't hand the purse back.
  - **UI:** the inn's hearth and peddler cards say "silver" for coppers.
- **Finding:** the Godot `user://` folder is shared by every checkout on a machine. Concurrent runs of
  `test_flagon_door`, `test_journey_continuity` and `test_release_flow_probe` collide (FD07 saw another lane's
  purse). Every cloud-A lane now sets `XDG_DATA_HOME` per worktree. tm09 is checking whether the TM09 hash mismatch is
  this, rather than timing. **For cloud B and the PC:** concurrent runs on one machine need per-run user data too.

### 2026-12-16 17:10 UTC
INBOX acted on (docs-sync and polish-r4 merged into `900cf90`):
- **ws7b:** F7 out of a door-entered inn must also hand the purse back. ws7b fixes it, with a gate, and merges
  `900cf90`.
- **tm09:** the TM09 golden is kept. If the cause is the shared `user://`, the lane also adds per-run user-data
  isolation to `tools/ci/run_godot_headless_ci.sh` for everyone.

### 2026-12-16 17:30 UTC: `claude/slice-ws3` ready to merge (`fb6ef67`)
- **Valley talk:** `valley_talk.gd` on top of a shared per-slot `resident_talk.gd`. E within 2.8 m opens the
  DialoguePanel through the orchestrator's existing `connect_dialogue_panel`; the orchestrator file is unedited.
  - Conversations run on ws5's people.
  - The WS2 tie line comes first.
  - Quest givers' hooks accept into the journal. Givers are matched by **name**, because Belorgard person ids collide
    with Chronicle ids.
- **Hamlet talk:** the hamlet binds its own named people (`hamlet_people.gd`); 50/50 residents are named.
- **Telling residents apart:** the first quirk line is each speaker's own, via an opt-in option in `text_grammar`. The
  inn's lines and seeds are unchanged.
- **S09 panel:** portrait cell, name plaque, vertical numbered choices. It works by keys and pad through actions.
- **Other changes:**
  - The silent "E buys grain" is gone.
  - Barks use real names.
- **Shared edits:**
  - `living_valley.gd`: the talk hook and grain-branch removal in `action_context_interact`; dialogue is now a modal
    in `sync_modal_input_state`; "talk" is added to the `overhaul_probe_*` screens.
  - `hamlet_demo.gd`: 2 hooks.
  - `text_grammar.gd` `expand`.
  - `valley_quest_board.gd`: `hook_quest`.
- **Not done** (AI owner): residents don't stop and face the player while talking.
- **Re-sync:** docs-sync owes the guide's villager-talk lines.
- **Process incident:** all worktrees share one `git stash`. WS3's `stash pop` applied ws5c's WIP; nothing foreign was
  committed, and ws5c's work had already landed. The shared rules now forbid `git stash`. **Same risk for cloud B and
  any PC lanes using worktrees.**

### 2026-12-16 17:50 UTC: `claude/cloud-ws7b` ready to merge (`ccc67a7`)
- **Reconciled with ws5c (now in integration):** the background coin enters the purse once at boot.
  `Opening.apply`'s Person-wealth write is treated as setup by ws5c's `adopt_purse`. The new IP01 and IP07 checks
  prove Person wealth mirrors the purse. Units: Belorgard people count copper pennies; inn people count crowns,
  1 crown = 10 cp.
- **F7 out of a door-entered inn** hands back the purse, satchel and deeds:
  - `launcher.travel_to_realm` gains 1 line plus `_carry_interior_purse`; `_pending_interior_purse` is cleared in
    `_begin_journey`.
  - `flagon_door.after_world_ready` applies the purse whenever the valley's config carries it.
  - New check IP10.
- **Gates** (each test run alone with isolated user data):

  | Test | Result |
  |---|---|
  | `test_inn_purse` | 10/10 |
  | `test_ws5c_one_purse` | 22/22 |
  | `test_ws7_economy` | 54/54 |
  | `test_flagon_door` | 12/12 |
  | `test_journey_continuity` | 18/18 |

- **Still running:** my own full core list and `data_tools_ci` on `ccc67a7`; logged next.

### 2026-12-16 18:40 UTC
INBOX 10:05 acted on (slice-ws3 and ws7b merged into `190c29a`):
- **New lane talk-face** on `claude/cloud-talk-face`:
  - Residents stop and face the player while talking, through `external_hold`, and resume their schedule afterwards.
  - The guide's villager-talk lines, plus the S7/S9 status from WS3.
- **Stopped:** my own full core run on ws7b, because the lane was already merged.
- **Next:** everything else goes onto prod-quest and prod-mount.

### 2026-12-16 19:25 UTC: `claude/cloud-prod-mount` ready to merge (`8dc6915`)
- **The horse:** Bramble, a saddled bay mare, 10 gait frames (`aip_mounts.py`, new aip kind `mount`).
  - `game/mounts/horse_body.gd`, tuned in `data/ai/mounts.json`.
  - Measured speeds: trot 3.9, canter 6.4, gallop 9.6 m/s.
  - Stamina: gallop drains 7.93/s; walk recovers 7/s, rest 12/s.
  - Turn rate falls from 1.50 rad/s at the walk to 0.72 at the gallop.
  - She refuses slopes over 36 degrees, drops and deep water; wades shallow water; 15% faster on roads.
  - Called from 60 m around a cliff, she arrives in 12 s.
- **Harrow's Stable** on the south road at (17.0, 2.25, 43.1) for seed 1, with **Maud Harrow** on her own schedule.
  Buy with the one purse: 200 cp leaves 50 on all six readings and the Person. There is also the quest's earn path,
  stabling and saddling.
- **In the valley:**
  - The camera is pulled back per gait; first person rides from the rider's head.
  - Residents step aside and remark; deer flee.
  - No fighting in the saddle: actions are refused with "dismount first" rather than auto-dismounting.
- **Saves:** subsystem `valley_mounts` in the TRVL chunk, byte-exact.
- **Cost:** a ridden tick is 44 us; the horse is 1 mesh.
- **Input:** new action `call_horse` (Backslash / pad Touchpad), so **125 actions**, and **127** after cloud B's
  b-pad. Docs and smoke counts need a re-sync after the merges. **The lead may want another default for
  `call_horse`.**
- **Merge:**
  - `voxel_props.json` is generated: regenerate it on conflict. It grows from 1.05 to 1.84 MB.
  - `rig_actor.gd`: a `carrier` var plus hooks in `_move` and `_animate`.
  - One line each in `valley_session` and `valley_economy_binding`. `living_valley.gd` is not touched.
  - prod-quest deletes its `OrientationMountStub` once this lands.
- **For PC prod-combat-anim:** the riding pose is minimal. Owed: a real ride pose, hands on the reins, posting trot,
  two-point gallop, mount and dismount clips, and a whistle gesture.
- **Gaps:** taken by a new lane, **prod-mount-b**: no collision on the stable or horse, no hoof sounds or dust, the
  stable trades at night, seat claims while mounted, Maud only on a card.

### 2026-12-16 19:50 UTC: `claude/cloud-ws9b` ready to merge (`59f70d6`)
**Census estimates, round one -> round two** (headless; the windowed run decides):

| Scene | Start view | In play | In play, worst heading | Scaled windowed estimate |
|---|---|---|---|---|
| Hamlet | 883 -> 251 | 787 -> 205 | 902 -> 270 | ~339 (worst heading ~395): close to 350 |
| Inn | 1233 -> 256 | 797 -> 154 | 1261 -> 286 | ~213 |
| Dungeon | 858 -> 272 | 925 -> 246 | 925 -> 246 | ~204 |

The <= 250 headless target is just missed at the start views (251 / 256 / 272).

- **Shadows:**
  - Visual tiles no longer cast shadows. Solid voxels cast through the collision chunks' greedy-face soups,
    shadows-only and double-sided: ~550k triangles in the hamlet instead of 11.7M.
  - Swaying foliage keeps shadow twins.
  - Each shadowed light gets its own caster set on a private layer (`shadow_caster_mask`).
  - Hamlet residents: only the 5 nearest a player cast shadows.
  - Small parts (< 25 cm) cast no shadow.
- **Inn:** the burnable region draws as 8 m tiles, rebuilt on workers from a snapshot. It is verified at load, with a
  fallback to the old path.
- **Dungeon:** rats are 1 skinned draw each (was 14); all flames are one MultiMesh.
- **Props:** parts with script-held materials merge per material.
- **Tiles:** 32 m everywhere.
- **The dungeon Ambience-bus failures were stale checks, not a leak.** The world HUD's `SpatialAcousticsDirector`
  keeps its own low-pass and reverb while a world is loaded on every platform, and removes them on teardown. The
  in-world checks now expect the baseline plus the director's effects. The wave tests pass 32/32, 38/38 and 38/38.
  No digests changed.
- **PC check, most important:** the double-sided soup shadows rely on Godot behaviour that cannot be checked headless.
- **Optional look trades for the lead:**
  - hamlet sun with 2 splits or a shorter shadow distance;
  - dungeon `light_pool_shadow_slots` 4 -> 2;
  - resident shadow casters 5 -> 3.
- **Merge:** one CI-row conflict with `c2da58a`; keep integration's rows and add `test_ws9b_casters`. Shared edits:
  - `dungeon.gd`: `_build_meshes_tiled`, new `_build_shadow_soups`, `_flame`;
  - `inn_evening._build_matter_view`: 2 lines;
  - `hamlet_demo.load_history`: 1 line;
  - bake-call lines in the prop scripts.
- **Pre-existing, unchanged by this lane:** inn `test_m2_fixes`, `test_followups` and `test_settle_arson` fail the same
  way on `190c29a` (millisecond timing limits).

INBOX 12:00 acted on: prod-quest merges `8633943` and binds its discipline flavour to `journey.creator` (SCHEMA v1.1).

### 2026-12-16 20:10 UTC
INBOX 12:40 acted on (prod-mount and ws9b merged into `88af99f`):
- **prod-mount-b:** goes ahead, and also lists the stable and horse frames in the quest's terms.
- **prod-quest:** deletes `OrientationMountStub` and binds the real mount and `journey.creator`.
- **ws9b look trades:** held until the PC's windowed numbers are in.
- **Riding poses:** left to PC combat-anim.
