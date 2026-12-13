# Backlog: verifier findings carried forward (2026-12-10; audited & closed 2026-12-13)

> **Audit status (2026-12-13, `HEAD` `4bb75ba` + 27-gate CI):** Nearly all M2–M14 engineering, integration, audio, localisation-readiness, onboarding, release-packaging, and interactive gameplay-pillar backlog items are **DONE / CLOSED** with deterministic verification suites. Only explicitly marked minor legacy spike/capture nits and post-M14 shipping/distribution items remain open (summarized at the bottom under **Genuinely Remaining Future Work**).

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

## Rebuild the Chronicle DLL into `game/` (debug DLL DONE `990574a`; release-template DLL open)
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
9. **In-game dev console (`G-39` — DONE `b99b8d7`, expanded `1836636`):** `DevConsole` mounted in `WorldHudOrchestrator` across Inn, Hamlet, and Living Valley, expanded to **`70` live registered subsystems** across 6 domains (`1836636`, `36/36` PASS).
10. **Runtime config-override validator (Gap #10 — DONE `51605ea`, wired `1836636`):** `ConfigOverrideValidator` (`game/core/config_override_validator.gd`) validates all **`275` world knobs + `35` client prefs** (`0` collisions) at boot and reload with range clamps, migrations, and Rule 10 non-host protection (`28/28` PASS).
11. **Calendar & seasons HUD (`G-48` — DONE `51605ea`, wired `1836636`):** `CalendarSeasonHud` (`game/ui/hud/calendar_season_hud.gd`) integrates live Weather + Astronomy lunar disc/omens + 11-culture observances + 4-season almanac across 14 `UiSkin` variants with Pause/PhotoMode suppression (`28/28` PASS), live in `LivingValley` (`1836636`).
12. **Carry-forward UX, onboarding, localisation & release closures — DONE:**
    - **Marta dialogue camera (`aef4838`, `16f0d85`):** **DONE** — clean `2.30 m` front-facing two-shot (`121/121` twoshot PASS).
    - **Pause menu / modal prompt suppression (`aef4838`, `16f0d85`):** **DONE** — world prompts, crosshair, barks & Arrival Horizon strictly hidden behind Pause Menu & modals.
    - **`G-32` First-10-Minutes Onboarding (`23b9c3f`, `16f0d85`):** **DONE** — `OpeningArrivalDirector`, Gallows Hill vista (`content.dark_places` gated), `< 100 m` MatterSim props (`28/28` G-32 + `256` regression assertions PASS).
    - **`G-35` Localisation String-Table Readiness (`1c28449`, `1b01bda`):** **DONE** — `L10nStringTable` (`game/core/l10n_string_table.gd`) + `data/l10n/ui_en.json` & `ui_pseudo.json` (`375` canonical keys, `19` ICU plurals) + `+35%` pseudo-locale layout stress audit (`28/28` PASS, `0` clipping).
    - **Windows Standalone Release Packaging & Smoke Kit (`abda4aa` + CI gates 26–27):** **DONE** — `game/export_presets.cfg`, `tools/release_pkg/verify_release_readiness.py --strict`, `tools/release_pkg/build_windows_release.ps1` (verified E2E `RealmGDX.exe` + `.pck` + `MANIFEST.sha256` + `--check-boot` exit `0`), `24/24` smoke gates (`game/tests/release_smoke/test_release_readiness.gd`) + `14/14` `release_pkg` pytest (now enforced in `tools/ci/data_tools_ci.sh`, **27/27** gates).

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

## Genuinely Remaining Future Work (Post-M14 Shipping & Distribution)
- **Release-template C++ GDExtension DLL builds (`scons`):** Compile `target=template_release` Windows `x86_64` DLLs for `realm_voxel` (and `chronicle`) so `tools/release_pkg/build_windows_release.ps1 -Mode release -StrictReleaseDll` exports pure release binaries instead of falling back to the checked-in `template_debug` DLLs.
- **Post-M14 multi-language human translations (`G-35` shipping phase):** Translate the `375`-key `data/l10n/ui_en.json` table and build target-language inflected dialogue lexicons beyond English + `+35%` pseudo-locale verification.
- **Storefront packaging & publishing (Steam / itch.io):** Depot/manifest configuration, Windows Authenticode code signing, store-page assets, and optional Steamworks achievements/cloud-save SDK bindings.
- **WAN / Steamworks live multiplayer networking:** Real internet transport, relay/NAT traversal, and lobby matchmaking built atop the deterministic local lockstep/delta-sync layer in `game/net/` (`fae4454`).
- **Optional polish & housekeeping:** Archiving retired `spikes/` directories after owner sign-off, optional commercial/studio voice or music commissioning over the verified `146/146` DSP MP3 pack, and the minor legacy M2 visual/tooling nits marked *Open* above (Tobble spawn seat angle, burnt-door debris confirm, gibbet `"full"` sightline, `15 m/s` fall-damage review, PractRand `"unusual"` reporter).


