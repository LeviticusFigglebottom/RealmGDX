# Backlog: verifier findings carried forward (2026-12-10; audited & closed 2026-12-13)

> **Audit status (2026-12-13, `HEAD` `e59f8cf` + 27-gate CI; prior closure pass `4bb75ba`):** All M2–M14 engineering, integration, audio, localisation-readiness, onboarding, release-packaging, core gameplay pillars, and **Waves 6–10 playable 4-realm integration & certification** items are **DONE / CLOSED** with deterministic verification suites (`7/7` exported-EXE smoke PASS on `e59f8cf`, `GOLD_60FPS` 4-realm Forward+ Vulkan certification, `916`-entry World Codex, `79`-subsystem DevConsole). Only explicitly marked minor legacy spike/capture nits and post-M14 shipping/distribution items remain open (summarized at the bottom under **Genuinely Remaining Future Work**).

> **2026-12-16 correction (WS11 docs lane; evidence in `docs/slice/ws11-docs/README.md`).** "DONE / CLOSED" here
> means **a headless suite exists**, not **a player can do it**: the live 12-shot audit on the same code passed 0 of 12
> (`docs/visual-audit/BASELINE.md:55`). The `GOLD_60FPS` certification is superseded by the windowed numbers (hamlet
> 5 FPS and 9,438 draw calls, `BASELINE.md:116`); the valley's stations, road encounters and wilderness sites are
> hidden and not playable (`game/scenes/valley/living_valley.gd:56`, `:2091`); the counts are `122` actions and `40`
> prefs, not `79` and `35` (`game/scenes/launcher.gd:425`, `:428`); and the release-template DLLs are built (`91ebd51`).
> What the release must still pass is the vertical slice definition and its gates in `docs/RELEASE_BUILD.md` §0.
>
> **Update (2026-12-16, lane docs-sync, integration `f82d09c`).** The counts are now `124` actions and `40` prefs
> (`--check-boot` prints `input=124/124 prefs=40`; WS4 added `open_chronicle_book` and `open_worldline`;
> `game/scenes/launcher.gd:438`, `:441`). 12 of the 18 hidden valley landmarks are reachable again on grounded props
> (WS7 + props lane); the 5 waystones stay hidden. Gate status per slice gate: `docs/RELEASE_BUILD.md` §0.4; what a
> player reaches: `docs/GAPS.md` §2.1; evidence: `docs/slice/docs-sync/README.md`.

## Rig (merged into `game/` at M2)
- **DONE (`a510a4a`, expanded `5a78e4b`):** Overhead and axe-heavy swing arcs sub-stepped and hitstop frozen at actual contact pose (`a510a4a`), later expanded into the Tactile Combat Feel & 146-SFX Choreography pillar (`5a78e4b`, `49/49` PASS).
- *Open (minor legacy spike nit):* The `spikes/rig` pose sheet still has village NPCs in frame. Capture the poses in an empty yard if `spikes/rig` sheets are regenerated.

## Content
- *Open (minor legacy spike nit):* The region fern classifier accepts up to about 300 stray floating fern voxels, and its distance rule rejected a genuine oracle run (`603 > 564`). Tighten it with a floating-voxel check and recalibrate the distance bound across all oracle pairs if `spikes/` oracle runs are resumed.
- **DONE (`d065ee8`):** Dungeon scene sun, chapel light lean, and `FY`/`GALLERY_Y` constants lifted into `DungeonSceneConfig` and integrated with `ProceduralDungeonHost`, `DungeonMechanics`, and Format-3 `DUNG` (`23/23` PASS bit-identical + visual audit).
- *Open (minor legacy spike nit):* The back-view cottage sheet camera (about 57°) is steeper than the roof pitch; use elevation ≤ 0.3 if regenerating back sheets.
- **DONE (`f0f1377`, `e2e381c`):** Procedural Room-Slot Interior Furnishing Kits & Personality-Driven Clutter (`16` ops, `8` archetypes, `6` biomes, `3` wealth tiers, `6` traits; `58/58` PASS) wired live into M4 cottages and the Unified `132/132` Structure Registry (`e2e381c`, `17/17` PASS).
- **DONE (`d065ee8`):** `game/scenes/dungeon/dungeon.gd` `backface_collision = true` verified in-game alongside `FallNet` (`0` falls, `23/23` PASS).

## Fall-through (DONE across all integrated `game/` scenes; swimming ported)

In proto-0.1 (`spikes/rig` `rig_village.tscn`) the player fell through the map. `game/` carries the reworked port (`game/actors/player/fall_net.gd`, `collision_stream.gd`, `rig_village.gd`, and `game/scenes/inn/tests/{fall_sweep,test_fall}.gd`). **Closed (`52c357e`, `ede699a`, `c721deb`, `d065ee8`):** `FallNet` + fall sweeps are wired across Inn, Hamlet (`52c357e`, `61/61` PASS, `0` falls), Living Valley (`c721deb`), and Sunken Vault Dungeon (`d065ee8`, `0` falls), and `SwimController` + `NeedsSim` (`wet_cold`) are ported into `game/` (`ede699a`). Original diagnosis kept for reference:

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
8. **Swimming closed (`ede699a`); minor balance note open:** `SwimController` + `wet_cold` are integrated in `game/`. Reviewing the `15 m/s` terminal speed alongside fall-damage curves remains a minor tuning pass.

## POI builders (data added in PR #5 — DONE `2d5afb8`)
All five biome POI builders are implemented in `game/` and verified (`37/37` PASS bit-identical + visual audit, `2d5afb8`), including off/low/full gore variants for dark POIs:
- **DONE (`2d5afb8`):** `woodcutters_camp` (`mixed_forest`): felling clearing, log stacks, saw-pit, lean-to.
- **DONE (`2d5afb8`):** `charcoal_burners_clearing` (`mixed_forest`): earth-covered clamps with MatterSim smoulder/flare hook, turf hut, ladders.
- **DONE (`2d5afb8`):** `hunting_lodge` (`mixed_forest`, lightly dark): timber lodge, antler racks, kennel, and gore-gated gibbet.
- **DONE (`2d5afb8`):** `sand_swallowed_caravan` (`desert_dunes`, dark): half-buried wagons & remains hooked into `migrating_dunes` and Chronicle cargo tables.
- **DONE (`2d5afb8`):** `mirage_shrine` (`desert_dunes`, whimsy): tiled shrine with bell, dawn/dusk visibility window, heat-haze fx, and `water_bowl` lost-item interaction.

## MatterSim materials named by data but not defined (datalint R104, PR #8 — DONE `38f69ea`)
**DONE (`38f69ea` / `edf8858`):** `verdigris`, `tarnish`, `milk`, `tallow`, and `char` are defined in `matter_sim` and `game/matter/matter_registry.gd` with burn/corrosion links -> `0` datalint warnings.

## M2 follow-ups (from the M2 recheck, 2026-12-10)
- **DONE (`aef4838`, `51605ea`, `1836636`):** Runtime config overrides (`magic.fire_spread_rate`, `sim.fire_response`, `magic.will_regen`, `time.day_length_min`, and all `275` world knobs + `35` client prefs) are validated before `_make_region()` and at reload via `ConfigOverrideValidator` with Rule 10 non-host protection (`28/28` PASS, wired live in `LivingValley` `1836636`).
- *Open (minor M2 visual nit):* Tobble's seat puts his back in the centre of the Inn spawn view (capture 01); adjust seat/spawn facing in a future Inn layout polish pass.
- **DONE (`aef4838`, finalized `16f0d85`):** Capture 06 Marta dialogue camera fixed — clean front-facing eye-level two-shot at `2.30 m` (`TWO_SHOT_PORTRAIT_MIN=1.35 m`, `TWO_SHOT_PORTRAIT_IDEAL=2.10 m`, `TWO_SHOT_PORTRAIT_MAX=2.40 m`; `121/121` twoshot PASS).
- *Open (minor M2 visual nit):* Captures 10/12: confirm whether small dark cubes near the burnt door are char marks or floating debris.
- *Open (minor M2 visual nit):* Capture 13: adjust gibbet/leavings sightline so the `"full"` gore variant reads clearly beyond `"low"`.
- **DONE (`aef4838`, hardened `16f0d85`):** Pause menu & modals strictly hide world interaction prompts (`"Lift Marta's purse"`), crosshair, barks, and Arrival Horizon (`28/28` G-32 + `256` regression assertions PASS).
- **DONE (`4ab2968`):** Chronicle S11 C++ sim performance target (`<= 4.0 s` for 400 settlements × 100 years @ 6T) **MET**: `11,414 ms` -> **`3,832 ms` median / `3,797 ms` best** (`2.98×` speedup, `37/37` bit-identical hashes across 1T/4T/6T/8T/save-load, all `13` C++ test suites PASS).
- *Open (minor RNG tooling nit):* PractRand script: report `"unusual"` lines in `run.log` and add doubling checkpoints (`-tlmin` < `-tlmax`).

## Game grammar fixes (`game/dialogue/text_grammar.gd` — DONE `a510a4a`, `3610a17`)
**DONE (`a510a4a`, `7b6b1a8`, `3610a17`):** All 9 game grammar & deed-retelling fixes (ellipsis/exclaim tidy, `_lower_first` name/sentence-end preservation, `slur` double-hit fix, `_sentence_case` leading-dot pin, `quirk_interject` casing, neutral `deeds.what._generic` fallback, and helpful-deed `target_id == npc` first-person rewrite) landed with **`248/248` textgen parity** (`a510a4a`) plus `JOB-022` fragment-selection parity (`3610a17`).

## Rebuild the Chronicle DLL into `game/` (debug DLL DONE `990574a`; release-template DLLs DONE `91ebd51`)

**2026-12-16:** the release-template DLLs for both extensions are in `game/bin/` (`91ebd51`, 2026-12-13) and current with
`gdx/` and `chronicle/src`. The "open" in the original heading below no longer holds.

**DONE for debug/editor DLL (`990574a` / `d42a602`):** Live v0.4 `chronicle.windows.template_debug.x86_64.dll` is integrated in `game/bin/` and verified by `verify_release_readiness.py --strict` and `test_release_readiness.gd` (`24/24` PASS). Building pure `target=template_release` C++ DLLs for `realm_voxel` (and `chronicle`) via `scons` remains under **Genuinely Remaining Future Work** below.

## Integration & platform gaps (slated 2026-12-13 — CLOSED in `game/` 2026-12-13)
Tracked from the PR #25–#29 audit and completed across Integration Steps 0–6 plus Post-Integration Waves inside `game/` (all **27/27 CI gates** green in `tools/ci/data_tools_ci.sh`, `0` player singletons, `0` raw-key hits across `game/`, `358/358` save entry points mapped, and `game/project.godot` pointed at `res://scenes/launcher.tscn`):

1. **Integrated game (Integration Steps 0–6 — DONE):**
   - Step 0 (`d42a602`): Shared core (`DataRoot`, `RealmRng`, Format-3 `SaveGame`, `NoticeFeed`, `GameSession`, live v0.4 `Chronicle` DLL in `game/bin/`).
   - Step 0b/0c (`99fd08a`, `df93a1d`): `UiSkin` + `UiMaterials` + 19 SIL OFL 1.1 fonts (`CREDITS.md`, G-42) + 13 live `JOB-036` skins + reskinned `DialoguePanel`, `PauseMenu`, `InnHUD`, and `NoticeToastBar`.
   - Step 1 (`aef4838`, `ede699a`, `52c357e`): M2 UX & runtime config overrides, `SwimController` + `NeedsSim` (`wet_cold`), and Belorgard M3 Hamlet (`game/scenes/hamlet/hamlet_demo.tscn`, `0` falls).
   - Step 2 (`7eb5990`, `c50a248`, `c721deb`): M4 13 structures, `DungeonGrammar`/`Walkability`, `ValleySurfaces` (canonical `CommandOps`), `MaterialAudio`, M4/M5 Quests/Beats/Density (`PLYR`/`QDIR`), `ChronicleBook`, `WorldlineView`, and the 2×2 km playable Living Valley (`game/scenes/valley/living_valley.tscn`, single-file Format-3 `.rlmsav`).
   - Step 3 (`9c42694`, `232be7f`): M5 Crafting (`LDGR`), Bestiary (`LAIR`/`BUBL`), Stealth & Gathering (`GATH`/`VOXD`/`BUBL`), Mission Dungeons (`DUNG`), and 15 M5 dark/defence structures + 18 ops.
   - Step 4 (`c299a4d`, `6412445`, `23b9c3f`, `24e01d0`, `6d5c85b`, `4ff3d22`, `c8fa39c`, `c439cf8`): Playable `MainMenu` (`New Game` → Theme/Preset/275 Knobs/Watch/Spawn, `Continue`, `Load`, `Settings`, `Credits`, `Quit`), `RealmLauncher` (`game/scenes/launcher.tscn`), Notables v2 (`NOTB`), all 10 Player Screens (`PlayerScreensHost`), `WorldHudOrchestrator`, `OnboardingOverlay` (G-32), `InputBinder` (79 actions), `ClientPrefsStore` (35 prefs), and `SoundBank` + `ProceduralFoley` + `WorldAudioBridge` + `CaptionStrip`.
   - Step 5 (`c97f2c5`, `d215f2a`): M7 Progression (`PROG`), Craft Sessions & Crime (`CRIM`/`LDGR`), plus Character, Companions/Property, Banking/Council, and Crime screens.
   - Step 6 (`d22578c`, `2b91a68`, `a1c391d`, `1c28449`, `167398b`, `b99b8d7`): M8 Scale/Travel/Economy/Siege/Warband (`TRVL`/`ECON`/`WARB`/`RSCH`), `TerrainStreamer` + 37-biome `BiomeLoader`, `CalendarHud` (G-48), `DevConsole` (G-39), `AutosaveManager` + 32-chunk Format-3 E2E verified against `envelope.py`, `UiStrings` (G-35), and full-stack wiring across Inn, Hamlet, and Living Valley.
2. **Copied scripts drifting apart (`docs/FORK_DRIFT.md` — DONE inside `game/`):** Zero forked core helpers or kit copies inside `game/`. Archiving or removing obsolete `spikes/` directories remains an explicit post-integration owner step.
3. **Player screens, culture skins & main menu (`JOB-036` + `UI_STYLE.md` §9 — DONE):** All 13 live skins (plus prehistoric/steampunk theme skins), 19 OFL fonts, `MainMenu`, and all 10 player screens built and visually audited on Vulkan Forward+.
4. **Unified world-event notice feed (`JOB-037` + `NoticeFeed` + `NoticeToastBar` — DONE):** `surfacing_lint --strict` 0 errors/0 warnings; live per-slot toasts and arrival digests mounted in Inn, Hamlet, and Living Valley.
5. **One `RLMSAVE` save system (`docs/SAVES.md` — DONE):** Format-3 TLV envelope + `AutosaveManager` (rotating ring, `.bak` keep-last-good, ironman permadeath), verified across all 32 chunks (`16` chunk groups + `END_`), `358/358` entry points mapped.
6. **Combat, magic & biome audio (`JOB-034`, `G-26` — DONE `9519539`):** **`146/146` real stereo 44.1 kHz MP3s on disk** via deterministic physical-modeling DSP + FFmpeg, **`100%` coverage across all 7 required domains**, `0` missing, `0` orphans, `0` errors/warnings in `audio_audit --strict`, wired live into `SoundBank` & `WorldAudioBridge` (`310/310` Godot audio tests + `19/19` `audio_audit` pytest PASS).
7. **Unified `InputMap` actions & gamepad bindings (`JOB-031`, `G-34` — DONE):** `InputBinder` registers all 79 actions; `input_lint --scan game --strict-raw` passes at **`0` raw-key matches** across production scripts in `game/`.
8. **Per-player client preferences & accessibility (`JOB-032`, `G-33` — DONE `9412483`):** `ClientPrefsStore` (35 prefs: 29 `per_player` + 6 `host`) wired live across `PlayerController`, pause menus, `MainMenu`, 5-bus `AudioServer`, `CaptionStrip`, and M14 WCAG/CVD 15-skin accessibility (`9412483`, `234/234` PASS).
9. **In-game dev console (`G-39` — DONE `b99b8d7`, expanded `1836636`, `bae24a6`, `f128181`):** `DevConsole` mounted in `WorldHudOrchestrator` across Inn, Hamlet, and Living Valley, expanded to **`79` live registered subsystems** across 6 domains (`1836636` `70` → `bae24a6` `77` → `f128181` `79`, adding `perf_telemetry` & `l10n_bridge`).
10. **Runtime config-override validator (Gap #10 — DONE `51605ea`, wired `1836636`):** `ConfigOverrideValidator` (`game/core/config_override_validator.gd`) validates all **`275` world knobs + `35` client prefs** (`0` collisions) at boot and reload with range clamps, migrations, and Rule 10 non-host protection (`28/28` PASS).
11. **Calendar & seasons HUD (`G-48` — DONE `51605ea`, wired `1836636`):** `CalendarSeasonHud` (`game/ui/hud/calendar_season_hud.gd`) integrates live Weather + Astronomy lunar disc/omens + 11-culture observances + 4-season almanac across 14 `UiSkin` variants with Pause/PhotoMode suppression (`28/28` PASS), live in `LivingValley` (`1836636`).
12. **Carry-forward UX, onboarding, localisation & release closures — DONE:**
    - **Marta dialogue camera (`aef4838`, `16f0d85`):** **DONE** — clean `2.30 m` front-facing two-shot (`121/121` twoshot PASS).
    - **Pause menu / modal prompt suppression (`aef4838`, `16f0d85`):** **DONE** — world prompts, crosshair, barks & Arrival Horizon strictly hidden behind Pause Menu & modals.
    - **`G-32` First-10-Minutes Onboarding (`23b9c3f`, `16f0d85`):** **DONE** — `OpeningArrivalDirector`, Gallows Hill vista (`content.dark_places` gated), `< 100 m` MatterSim props (`28/28` G-32 + `256` regression assertions PASS).
    - **`G-35` Localisation String-Table Readiness & Live Bridge (`1c28449`, `1b01bda`, `88a64c1`, `f128181`):** **DONE** — `L10nStringTable` (`game/core/l10n_string_table.gd`) + live `L10nRuntimeBridge` (`EN` ↔ `PSEUDO +35%` in `MainMenu` & `DevConsole`) + `data/l10n/ui_en.json` & `ui_pseudo.json` (`375` canonical keys, `19` ICU plurals) + 13-skin `+35%` pseudo-locale layout stress audit (`28/28` + `32/32` + `32/32` PASS, `0` clipping).
    - **Windows Standalone Release Packaging & Smoke Kit (`abda4aa`, `7e81f48`, `e59f8cf` + CI gates 26–27):** **DONE** — `game/export_presets.cfg`, `tools/release_pkg/verify_release_readiness.py --strict`, `tools/release_pkg/build_windows_release.ps1 -Zip -SmokeTest` (verified on `e59f8cf`: `257/257` SHA-256, `RealmGDX.exe` `93.2 MB` + `RealmGDX.pck` `37.5 MB` + `RealmGDX-windows-x86_64.zip` `71.11 MB`, **`7/7` exported-EXE smoke PASS**), `24/24` smoke gates (`game/tests/release_smoke/test_release_readiness.gd`) + `14/14` `release_pkg` pytest (enforced in `tools/ci/data_tools_ci.sh`, **27/27** gates).

## Post-Integration Playable Closure, M9–M14 Milestones & Core Gameplay Pillars (2026-12-13 — DONE)

| Deliverable | Commit SHA | Verified Proof |
|---|---|---|
| **M9–M14 Milestones & 132/132 Unified Structures** | `5d3af8f`, `6f66fb6`, `9affb7f`, `03828a8`, `c0a05fb`, `9412483`, `e2e381c` | M9 Magic/Combat (`89/89`), M10 Prehistoric (`29/29`), M11 Livelihoods (`26/26`), M12 Structures/LandPlan (`122/122`, `125/125`, `18/18`), Unified `132/132` Structures (`17/17`), M13 Depth (`61/61`), M14 Ship Quality (`234/234`) |
| **Post-M14 Steampunk, Deep World, Lockstep Co-op & E2E Audit** | `2ebf984`, `000faa2`, `fae4454`, `4b73d3b` | Steampunk Pack #3 (`26/26`), Deep Living-World (`47/47`), Deterministic Local Co-op Lockstep (`130/130`), Grand 30-Gate Full-Game E2E Audit (`30/30` + 14-day soak) |
| **`G-26` / `JOB-034` 146/146 Audio Pack** | `9519539` | `146/146` stereo 44.1 kHz MP3s on disk, `100%` coverage across 7 required domains, `0` missing; `310/310` Godot audio tests + `19/19` `audio_audit` pytest PASS |
| **Gap #10 `ConfigOverrideValidator` & `G-48` `CalendarSeasonHud`** | `51605ea` | `275` world knobs + `35` client prefs validated at boot/reload (Rule 10 non-host guard) + live 4-season/lunar/observance almanac HUD (`28/28` PASS) |
| **`G-35` Localisation String-Table Readiness** | `1b01bda` | `L10nStringTable` + `375` canonical keys (`19` ICU plurals) + `+35%` pseudo-locale stress audit (`28/28` PASS, `0` clipping) |
| **Windows Standalone Release Packaging & Smoke Kit** | `abda4aa` | `game/export_presets.cfg`, `verify_release_readiness.py --strict`, `build_windows_release.ps1` (E2E `.exe` + `.pck` + `MANIFEST.sha256` + `--check-boot` exit `0`), `24/24` smoke gates + `14/14` pytest (CI gates 26–27) |
| **`G-32` First-10-Min Onboarding & Inn Camera/Pause Fixes** | `16f0d85` | `OpeningArrivalDirector`, Gallows Hill vista (`content.dark_places` gated), `< 100 m` MatterSim props, Marta `2.30 m` two-shot (`121/121`), Pause/modal prompt hiding (`28/28` G-32 + `256` regression assertions PASS) |
| **Playable Live Wiring Wave 5 (`LivingValley`)** | `1836636` | `811` live `WorldCodex` entries across `10` chapters, `70` registered `DevConsole` subsystems, `5` grounded Guild Waystones, live `CalendarSeasonHud`, `ConfigOverrideValidator` & `146/146` audio (`36/36` PASS) |
| **Core Pillar: Tactile Combat Feel & 146-SFX Choreography** | `5a78e4b` | `game/combat/feel/`: hitstop, poise-break, telegraphed duels & 146-SFX spatial audio (`49/49` PASS) |
| **Core Pillar: Living Biome Wildlife Ecology & Spoor** | `49c8706` | `game/monsters/ecology/`: predator-prey food-webs, downwind scent, tracking spoor (`37/37` PASS) |
| **Core Pillar: Wilderness Campcraft & 3-Watch Night Rotation** | `27226a3` | `game/travel/campcraft/`: bivouac site physics, 8-recipe hearth alchemy, whetstone care, 3-watch night rotation (`46/46` PASS) |
| **Core Pillar: Companion Retinue Loyalty & Tactical Formations** | `d65f4f2` (`fa1798a`) | `game/people/retinue/`: campfire bonds, sworn loyalty arcs, personal quests & formation morale (`37/37` PASS) |
| **Core Pillar: Master Lockpicking, Trap-Disarming & Heist Acoustics** | `4bb75ba` (`7d5a0f3`) | `game/stealth/heists/`: lockpicking physics, trap disarming, floor acoustics & watch-patrol vault heists (`40/40` PASS) |
| **Core Pillar: Dungeon Environmental Puzzles & Secret Vaults** | `aca5b5f` (`234248d`) | `game/scenes/dungeon/puzzles/`: rotating rune dials, sluice cisterns, mirror beams & secret vaults (`46/46` PASS, `0` orphans) |
| **Core Pillar: Equestrian Horsemanship, Warhorses & Stables** | `e1bf3bd` (`b1cae28`, `3e60dc5`) | `game/travel/horsemanship/`: 5-breed warhorses, gait/lather physics, farrier forge & stables (`37/37` PASS, `0` orphans) |
| **Grand Master E2E Audit v2 & Release Kit v2 + Wave 6 UX Polish** | `4944161`, `b888658`, `7e81f48`, `bae24a6` | `27/27` CI gates (`4944161`), `44/44` Grand Full-Game E2E Audit v2 (`GRAND_AUDIT_DIGEST=474801e1ee569a0c...`, `b888658`), Windows Release Kit v2 (`HOW_TO_PLAY.txt`, `PLAY_REALMGDX.bat`, `7/7` exported-EXE smoke, `7e81f48`), Full-Slice UX Polish & Wave 6 integration (`36/36` PASS bit-identical `SLICE_RELEASE_DIGEST`, `876` Codex entries, `76+` subsystems, `bae24a6`) |

## Waves 7–10 Playable Integration & Polish Log (2026-12-13, `88a64c1`..`e59f8cf` — DONE)

> **2026-12-16:** the Living Valley stations, road encounters and wilderness sites in this log are hidden since the
> overhaul (`living_valley.gd:56`, `:404-422`); their suites pass but a player cannot reach them. The 4-realm
> `GOLD_60FPS` row is superseded by `BASELINE.md` §5.

All 4 linked playable realms (**Living Valley**, **Belorgard Hamlet**, **The Sunken Flagon Inn**, **Sunken Vault Dungeon**) plus live localisation, performance telemetry, cross-realm fast travel, `916`-entry World Codex, and the standalone Windows release (`e59f8cf`) are integrated and verified with `0` leaked orphan nodes and bit-identical digests:

| Wave / Deliverable | Verified Commit SHA(s) | Deterministic Verification Gates & Digests |
|---|---|---|
| **Wave 7 — Live `L10nRuntimeBridge` & 13-Skin Stress Previewer** | `88a64c1` (`3382986`) | `game/ui/l10n_runtime_bridge.gd`: per-slot live `EN` ↔ `PSEUDO +35%` locale switcher (`375` keys, `19` ICU plurals) + 13-skin WCAG/clipping stress auditor — `test_l10n_runtime_bridge.gd` **`32/32` PASS** bit-identical `L10N_BRIDGE_DIGEST`, `0` orphans, `0` clipping |
| **Wave 7 — Living Valley `6` Grounded Interactive RPG Stations** | `7fba350` (`1afb852`) | `game/scenes/valley/valley_activity_stations.gd`: Sparring Ring, Traveller's Campfire & Cauldron, Guild Strongbox & Tripwire Frame, Coaching Stables & Farrier Anvil, Sworn Retinue Map-Table, Woodland Hunter's Spoor Post — `test_wave7_valley_stations.gd` **`36/36` PASS** bit-identical `WAVE7_VALLEY_DIGEST`, `0` orphans |
| **Wave 7 — Sunken Vault Live 3D Reliquary Puzzle Altar** | `4eb3c87` (`5757c62`) | `game/scenes/dungeon/dungeon_reliquary_bridge.gd`: live 5-chamber Reliquary Puzzle Altar (Rune Dial, Counterweight Arch, Sluice Valve, Lantern/Mirror Beam, Acoustic Flagstones) & Dark-Stone overlay — `test_wave7_dungeon_reliquary.gd` **`32/32` PASS** bit-identical `WAVE7_DUNGEON_DIGEST`, `0` orphans |
| **Wave 7 — RS17 Inn `local_slot` Inheritance Collision Fix** | `fea2e30` | Removed duplicate `local_slot: int = 0` in `inn_evening.gd` inherited from `dungeon.gd` (`4eb3c87`) — `test_release_readiness.gd` **`24/24` PASS** (`RELEASE_SMOKE_DIGEST=4f3cd71f3c87e482`, `0` orphans), `test_opening_g32_scene_gate.gd` **`28/28` PASS**, `test_wave7_dungeon_reliquary.gd` **`32/32` PASS**, `lint_player_singleton` `185` files / `0` hits, `27/27` CI PASS |
| **Wave 7 — Belorgard Hamlet `4` Village Stations & 4-Realm 60 FPS Min-Spec Certification** | `11317f3` (`7a53537`), `c4e5aec` (`9127d70`), synced `14c4989` | `hamlet_activity_stations.gd` (`4` grounded stations: Notice Board, Smithy Anvil, Market Stall, Courtyard Hearth) — `test_wave7_hamlet_stations.gd` **`30/30` PASS** bit-identical `WAVE7_HAMLET_DIGEST`, `0` orphans; `PerfTelemetryHud` (`perf_telemetry_hud.gd`) — `test_wave7_perf_certification.gd` **`32/32` PASS** bit-identical `PERF_CERT_DIGEST`, 4-realm Forward+ Vulkan MSAA 4× `GOLD_60FPS` (Valley `247 FPS` `p50=4.02ms`, Hamlet `138 FPS` `p50=7.26ms`, Inn `141 FPS` `p50=7.09ms`, Dungeon `135 FPS` `p50=7.40ms`), `0` orphans & `84.8%` peak headless memory reclamation |
| **Wave 8B & 8C — Sunken Vault Hazards/Warden & Sunken Flagon Hearth Activities** | `62c19fd` (`260cead`), `bfcd71c` (`5b914cf`), synced `f688ba6` | `dungeon_hazards_warden.gd` (`4` ignitable braziers, `3` disarmable traps, telegraphed G-33 Vault Warden duel) — `test_wave8_dungeon_hazards.gd` **`38/38` PASS** bit-identical `WAVE8_DUNGEON_HAZARDS_DIGEST`, `0` orphans; `inn_hearth_activities.gd` (Taproom Kettle & Mead Cask, Knucklebones `2d6` Dice, Tavern Bounty Post) — `test_wave8_inn_activities.gd` **`36/36` PASS** bit-identical `WAVE8_INN_ACTIVITIES_DIGEST`, `0` orphans |
| **Wave 8A — Living Valley `3` Grounded Roadside 3D Encounters** | `9436bdb` (`459d363`), synced `b119337` | `valley_road_encounters.gd`: Salt-Merchant Caravan, pacing Hearthguard Road Patrol, Wandering Ballad Minstrel — `test_wave8_valley_encounters.gd` **`36/36` PASS** bit-identical `WAVE8_VALLEY_ENCOUNTERS_DIGEST`, `0` orphans |
| **Wave 8D — Live `PerfTelemetryHud` (`F3`/`F12`) & `L10nRuntimeBridge` Wiring** | `f128181` (`243ccd2`) | Mounted `PerfTelemetryHud` (`debug_render_overlay`, DevConsole `perf`) & `L10nRuntimeBridge` (`EN` ↔ `PSEUDO +35%` MainMenu toggle, DevConsole `l10n`) in `WorldHudOrchestrator` & `MainMenu` (`79` live DevConsole subsystems) — `test_wave8_hud_perf_l10n.gd` **`32/32` PASS** bit-identical `WAVE8_HUD_WIRING_DIGEST`, `0` orphans |
| **Wave 9A & 9B — Belorgard Seasonal Fair & Seamless Cross-Realm `F7` Waypost** | `6af5cf2` (`8deb1a0`, `ac5c6dc`), `6c3b44d` (`8b315a5`), synced `981835b` | `hamlet_living_events.gd` (pacing Town Crier & Proclamation Bell, Archery Butts wind-ballistics shoot, Goose & Hound fauna, fair bunting) — `test_wave9_hamlet_events.gd` **`36/36` PASS** bit-identical `WAVE9_HAMLET_EVENTS_DIGEST`, `0` orphans; `realm_travel_signpost.gd` + `realm_travel_waypost_3d.gd` (`F7` `open_travel` overlay & 4-arm 3D waypost across all 4 realms, auto Hearthfolk/Dark-Stone skin switch) — `test_wave9_realm_travel.gd` **`36/36` PASS** bit-identical `WAVE9_REALM_TRAVEL_DIGEST`, `0` orphans at every hop |
| **Wave 9C & 10A — Living Valley `4` Wilderness Sites & Sunken Vault Delve Sanctuaries** | `fc92b35` (`8e662cd`), `33081a4` (`6e7359f`), synced `75f8feb` | `valley_wilderness_sites.gd` (Moonwort Herbalist Glade, Elder Moss Wayshrine, Stag-Hollow G-33 Spoor Blind, Old Quarry Ore Outcrop — `18` Valley landmarks total) — `test_wave9_wilderness_sites.gd` **`38/38` PASS** bit-identical `WAVE9_WILDERNESS_DIGEST`, `0` orphans; `dungeon_alchemy_alcove.gd` (Alchemist's Alembic Bench, Sanctified Restorative Font, Carved Crypt Lore Lectern w/ `4` tablets) — `test_wave10_dungeon_alcove.gd` **`38/38` PASS** bit-identical `WAVE10_DUNGEON_ALCOVE_DIGEST`, `0` orphans |
| **Wave 10B — Sunken Flagon Peddler Pack, Hearth Skald & Guest-Book Chest** | `9d16882` (`aa22c1c`), synced `1f666ab` | `inn_patron_tales_and_gear.gd` (Travelling Peddler's Pack, Hearth Skald's Harp, Flagon Guest-Book & Wayfarer Chest — `6` Inn hearthside activities total) — `test_wave10_inn_tales.gd` **`38/38` PASS** bit-identical `WAVE10_INN_TALES_DIGEST`, `0` orphans |
| **Wave 10C — `916`-Entry World Codex, Wave 5–10 `HOW_TO_PLAY.txt` & Verified Windows Release** | `e59f8cf` (`240029b`) | `WorldCodexModel` expanded to **`916` entries / `10` chapters** (`0` duplicates) + Wave 5–10 `HOW_TO_PLAY.txt` — `test_wave10_codex_and_guide.gd` **`28/28` PASS** bit-identical `WAVE10_CODEX_GUIDE_DIGEST`, `0` orphans; Standalone Windows Release (`build_windows_release.ps1 -Zip -SmokeTest`) verified: `257/257` SHA-256, `RealmGDX.exe` (`93.2 MB`) + `RealmGDX.pck` (`37.5 MB`) + `RealmGDX-windows-x86_64.zip` (`71.11 MB`), **`7/7` exported-EXE smoke PASS** (`0` fatal errors across all 4 realms), `27/27` CI PASS |

## Genuinely Remaining Future Work (Post-M14 Shipping & Distribution)

> **2026-12-16:** the first item is done (`91ebd51`; kept struck as the record). Open work also includes the vertical
> slice gates S1–S14 (`docs/RELEASE_BUILD.md` §0.4) and the M4 world scale (2 × 2 km, 3–5 hamlets), which is the next
> milestone, not done, and an owner call (`RELEASE_BUILD.md` §0.3 item 5).

- ~~**Release-template C++ GDExtension DLL builds (`scons`):**~~ *(done in `91ebd51`)* Compile `target=template_release` Windows `x86_64` DLLs for `realm_voxel` (and `chronicle`) so `tools/release_pkg/build_windows_release.ps1 -Mode release -StrictReleaseDll` exports pure release binaries instead of falling back to the checked-in `template_debug` DLLs.
- **Post-M14 multi-language human translations (`G-35` shipping phase):** Translate the `375`-key `data/l10n/ui_en.json` table and build target-language inflected dialogue lexicons beyond English + `+35%` pseudo-locale verification.
- **Storefront packaging & publishing (Steam / itch.io):** Depot/manifest configuration, Windows Authenticode code signing, store-page assets, and optional Steamworks achievements/cloud-save SDK bindings.
- **WAN / Steamworks live multiplayer networking:** Real internet transport, relay/NAT traversal, and lobby matchmaking built atop the deterministic local lockstep/delta-sync layer in `game/net/` (`fae4454`).
- **Optional polish & housekeeping:** Archiving retired `spikes/` directories after owner sign-off, optional commercial/studio voice or music commissioning over the verified `146/146` DSP MP3 pack, and the minor legacy M2 visual/tooling nits marked *Open* above (Tobble spawn seat angle, burnt-door debris confirm, gibbet `"full"` sightline, `15 m/s` fall-damage review, PractRand `"unusual"` reporter).


