# RealmGDX — Master Continuity Handoff & Full-Game Blueprint for Lead Claude Code Session

> **2026-12-18 Systems / Engineering Update (non-graphical pass while Claude lead is paused; zero art/UI/animation/shader/lighting/camera files touched):**
> - **Reclaimed 10.66 GB on `C:`** by auditing and safely removing 15 already-merged legacy worktrees (`realm-feel` .. `realm-gear`); all 10 active `prod-*` worktrees, `realm-hub`, and `m4/living-valley` remain 100% untouched.
> - **Merged all 5 `READY` pure-systems Cloud C & Cloud M branches onto `claude/overhaul-integration` (`a68beb12`):** `cloud-c-region` (rev 3 region planner), `cloud-c-theme` (`ThemeData` + `theme_lint`), `cloud-c-packs` (`DataPacks` + `mod_lint` + `data/packs/registries.json`), `cloud-c-config` (`JourneyKnobs` + `config_reach`), and `cloud-m-all` (all 9 living-world lanes: economy/prices, politics, wars, levies, rank verbs, P5 war band, lord directives, manor estates, tithe collectors). Rebuilt Windows Chronicle DLLs (`debug` + `release`) in WSL `hymn` (`~/realm_ag_chronicle`, zero edits to `/root/realm`) and rebaked `game/shipped_cache/*.bin` (`14` files, `30,772,094` bytes, byte-identical).
> - **Unblocked Cloud K & Cloud L in Chronicle C++ (`347c8a73`):** shipped pure read-only `get_sites(kind := "")` (`realm-poi-site/1`, `RECORDS.md` §4) and `get_poi_events()` on both `Chronicle` and `ChronicleView` (`chronicle/src/world_sites.{h,cpp}`, `chronicle/theme/theme.cpp`, `chronicle/gdx/src/chronicle_gd.{h,cpp}`), rebuilt Windows DLLs, verified 10/10 Chronicle C++ tests (classic `6/6` and `18/18` goldens 100% untouched, `world_sites_test` 0 fail, `lint: ok`) and `42/42` Godot checks (`test_chronicle_sites_and_poi_events.gd`).
> - **Closed unowned headless hygiene & test drift (`1af40df0`):** eliminated all remaining `spikes/hamlet` raw-key `input_lint --strict-raw` hits (`0` raw keys across `1,118` files in `game/` + `spikes/hamlet`), refreshed `test_region_readers` pinned region-off herd digest (`35/35` PASS), verified `test_region_valley_build` PASS, and refreshed `docs/FORK_DRIFT.md`.
> - **Built Phase B pure headless backends & 2-slot `MULTIPLAYER_READY` soak (`446431d5`):** `HardshipImprint` (`G-44`, `15/15`), `BalanceTelemetryLog` (`G-40`, `9/9`, opt-in local JSONL sidecar), `ElectionCampaignSim` (`G-45`, `12/12`, `NOTB` `$i64`-safe), and `test_two_slot_valley_soak.gd` (`16/16`: Chronicle v2 2-slot arrival-order invariance, per-slot purse/notice/banking/election/telemetry isolation, Format-3 `RLMSAVE` save/load/re-save round-trip).
> - **Certified fresh standalone Windows release EXE (`dist/windows/RealmGDX.exe` + `dist/RealmGDX-windows-x86_64.zip`, `112.42 MB`):** `data_tools_ci.sh` `64/64` PASS, `overhaul_checks_ci.sh` `69/69` PASS, `shipped_cache_check.sh` PASS, exported-EXE smoke **`8/8` PASS** (`flow_probe` `8/8` steps, `0` ERROR lines, `339/339` SHA-256 manifest verified). `main` remains untouched (`6fac1e0`) pending Claude's Phase A visual bar.
>
> **2026-12-18 Wave 2 Systems / Engineering Update (non-graphical pass — zero art/UI/rig/weapon/animation/camera/shader/lighting edits):**
> - **Merged `origin/claude/cloud-d-sitecost` (`17068072`) + `origin/claude/cloud-m-treasury` (`d34e1898`) & rebuilt Windows Chronicle DLLs (`d1394956`):** Region streaming frame budget (`1.04 ms` p99 / `739.0 MB <= 800 MB` peak buffers, farmstead draw calls `9 -> 2`), `OP_P_TAX` collector treasury routing + live caravan hazards (`test_m_collectors_live` `56/56`, `test_m_caravan_road` `7/7`, `test_m_realm_watch` `44/44`, `test_region_safety` `83/83`, `test_region_far` `24/24`, `test_region_stream_cost` `5/5`, `test_draw_call_count` `34/34`, `test_m6_integrated` `18,130/18,130`, all 12 Linux Chronicle C++ suites PASS).
> - **Hardened Chronicle `get_sites()` dry-land coastal snapping & added CLI `--sites [kind]` / `--poi-events` JSON export (`44465a7c`):** Replaced 8-ray search with full-perimeter radius-16 ring search + 16-step walk-back + dry-land settlement fallback (`wet = 0` guaranteed across non-shipwreck sites on seeds `1, 2, 7`, classic & v2; `test_chronicle_sites_and_poi_events` `46/46` PASS; v2 hash `0xf54a5127c1269b4c` untouched).
> - **Wired `JourneyKnobs` & promoted 41 live knobs (`d7a7028e`):** Connected `player.companion_cap`, `player.property_upkeep`, 6 `NotablesV2Sim` politics/systems knobs (fixing enum-string `politics.plot_rate` parsing in `notables_v2_sim.gd`), and machine-scope caster caps (fixing `String(int)` crash in `m9_caster_law_morph.gd`). `config_reach`: **`43 -> 84` live**, **`89 -> 109` menu-offered**, W1 warnings **`87 -> 46`**, `0` errors (`test_config_live_phase_b_reach` `46/46` PASS).
> - **Built G-41 Automated Headless Gameplay QA & 4x Format-3 Save-Fuzz Bot (`b5ea0882`):** `test_qa_first_hour_and_save_fuzz_bot.gd` (`32/32` PASS, `0` errors) boots live `ValleySession` with G-40 telemetry + `ErrorTrap` and performs 4 chained mid-action `RLMSAVE` save -> `validate_file()` -> fresh reload -> continue checkpoints verifying byte-identical Chronicle hash, purse, quests, companions, weapon XP, and granary state.
> - **Built G-36 Save-at-Scale, Corruption-Recovery & Legacy Migration Stress Suite (`c27acb0f`):** `test_save_scale_recovery_and_migration.gd` (`24/24` PASS + Python `envelope.py validate` OK): 100-year 2-slot save **`5.24 MB`** (save `861 ms`, reload `279 ms` byte-exact), 1-bit payload/header CRC + truncation -> `.bak` & `AutosaveManager` recovery, Ironman single-slot lock, and **fixed a real pre-0.4 `chronicle/src/save.cpp` knob-table backward-compat bug** so both archived legacy `.sav.gz` fixtures upgrade cleanly to Format-3 `RLMSAVE` (Windows Chronicle DLLs rebuilt, 12/12 C++ tests PASS).
> - **Full CI audit & re-certified standalone Windows release EXE (`4b832a67`):** Fixed `AccessibilityVerifier` gamepad routing for Cloud M's 4 P5 war-band shouts (`test_m14_ship_quality` `235/235`), synced `game_bin/realm_voxel` DLL mirror (`test_overhaul_p2_perf_and_viewmodel` `166/166`), updated `test_overhaul_p1_ui_detox` bound-pref pin (`43/43`, `20/20`), updated `test_input_lint.py` (`33/33`), and refreshed `docs/FORK_DRIFT.md` (`data_tools_ci.sh` `64/64`, `overhaul_checks_ci.sh` `69/69`, `test_shipped_cache_fresh` `2/2`, `test_release_readiness` `24/24`, exported-EXE smoke **`8/8` PASS**, `flow_probe` `8/8` `0` errors, `dist/RealmGDX-windows-x86_64.zip` `112.48 MB`). *Note for Claude lead:* `test_overhaul_p6b_live_combat.gd` (`8/10`) has 2 pre-existing failures (`P6B-08` ballistic shot vs `_solve_shot` aim, `P6B-09` `ValleyHUD` location banner visibility) deliberately left untouched as they sit in `prod-combat-feel` / `prod-first-look`.
>
> **2026-12-18 Wave 3 Systems / Engineering Update (non-graphical pass — zero art/UI/rig/weapon/animation/camera/shader/lighting edits):**
> - **Wired v2 `world.wilderness_share` & promoted 11 C++ Chronicle knobs (`c8bf8a2d`):** Gated v2 settlement-count scaling to `P.gen_v2 && P.wilderness != 0.35` (all 6/6 classic, 18/18 long, and v2 default goldens 100% bit-exact untouched), rebuilt Windows Chronicle DLLs (`12/12` C++ PASS), and promoted 11 verified C++ Chronicle knobs (`world.river_density`, `world.lake_density`, `world.wilderness_share`, `politics.diplomacy_rate`, `politics.revolt_response`, `politics.government_mix`, `politics.colony_founding`, `time.days_per_season`, `combat.autoresolve_variance`, `perf.notable_budget`, `monsters.fauna_density`): `config_reach` now **`84 live, 59 chronicle (+11), 119 menu-offered (+10), 35 warnings (-11), 0 errors`** (`test_config_chronicle_reach` `58/58` knobs / `62/62` PASS; `test_config_menu_offer` `25/25`; `test_m6_integrated` `18,130/18,130`).
> - **Built Multi-Seed Chronicle v2 Worldgen & Biome-Coverage Analyzer (`638edb3e`):** `tools/worldgen_audit/` (`6/6` pytest + static `--strict` wired into `data_tools_ci.sh`) swept **180 live Chronicle v2 worlds** (`seeds 1..30` × all 6 presets -> `docs/WORLDGEN_AUDIT.md`): **`0` wet non-shipwreck sites across 11,745 POIs/dungeons**, **`0` zero-dungeon worlds**, `83.8%` static base climate grid (`32` surface, `4` overlay, `1` underground); surfaced `5` default-climate never-seen surface biomes (`crystal_barrens`, `desert_dunes`, `necropolis_plain`, `obsidian_fields`, `witchwood`) and noted all 6 presets' settlements cluster in 5 temperate biomes at default `world.climate=9 C`.
> - **Passed Deep Valley Soaks & Built 4-Slot Co-op Lockstep Soak (`8baecfa1`):** Verified `test_valley_soak` (**`9/9`**, 300s / 8,558 frames, 0 errors/orphans) and `test_valley_load_stress_long` (**`6/6`**, 10/10 bit-identical valley loads, 100 hammer rounds, 3,000 craft-worker races, 0 orphans). Added & registered `game/tests/multiplayer/test_four_slot_lockstep_soak.gd` (**`14/14`**, Chronicle v2 4-slot arrival/command permutation invariance `0x35bb7df118ea76c4`, 4-way isolation, 2-hop Format-3 `RLMSAVE` reload/advance/re-save, 0 orphans).
> - **Hardened G-32 `"The Road In"` Orientation State Machine (`1388ca78`):** Added & registered `game/quests/tests/test_orientation_save_and_multislot.gd` (**`11/11`**, `0` orphans; `test_orientation_line` `25/25`) proving chained Format-3 `RLMSAVE` save -> reload -> forward advance across all 8 steps (`arrival..barrow`), 3-slot independence (`active`/`skipped`/`offer_pending`), skip-and-reload idempotency across all 4 flavours, and G-40 pacing telemetry.
> - **Expanded M13 Multi-Pack Mod SDK Stress Harness (`eb1b6fd0`):** Added & registered `game/core/tests/test_mod_pack_multi_layer_stress.gd` (**`10/10`**, `0` orphans) + `tools/mod_lint/tests/test_mod_lint_stress.py` (**`3/3`**, total `161` passed; `test_data_packs` `564/564`) covering scrambled 3-pack priority stacks, conflict events, hostile `.gd`/`.tscn`/corrupt-JSON/bad-manifest isolation, hot-reload reset byte-identity, and theme-scoped overrides.
> - **Built 100y/500y Headless Chronicle Economy & Balance Simulator (`5bcf1768`) & Re-Certified Windows Release EXE:** `tools/chronicle_balance/` (`3/3` pytest wired into `data_tools_ci.sh`) audited all 6 presets at 100y + `old_empire` v2 out to **500 years** (`docs/CHRONICLE_BALANCE_REPORT.md`): **`0` numerical/survival errors**, linear `4.42 s` for 500y (`28k` stable pop, `119` fallen realms, `74` active caravans), and surfaced actionable chronic-glut tuning advisories (`tools_weapons` pinned at `0.25x` in 95–100% of settlements; `iron`/`stone`/`luxury` `0.25–0.48x`) for Claude's economy pass. Full CI green: **`data_tools_ci.sh` `67/67`**, **`overhaul_checks_ci.sh` `69/69`**, `test_shipped_cache_fresh` `2/2`, `test_release_readiness` `24/24`, exported-EXE smoke **`8/8` PASS** (`flow_probe` `8/8` `0` errors, `339/339` SHA-256 manifest, `dist/RealmGDX-windows-x86_64.zip` `112.48 MB`).
>
> **2026-12-19 Wave 4 Systems / Engineering Update (non-graphical pass — zero art/UI/rig/weapon/animation/camera/shader/lighting edits; all core backend systems logically wired & Format-3 persisted pending only Claude's visual/tangible pass):**
> - **Balanced Chronicle v2 Long-Horizon Economy & Rebuilt Windows DLLs (`ebb98885`):** Added v2-gated (`if (w.P.gen_v2)`) 40-day excess-reserve decay identically in `economy_day_settlement` and `intent_economy` (`chronicle/src/sys_economy.cpp`). Eliminated **all chronic `0.25x` gluts at Year 100 across all 6 presets (`0` warnings at Year 100; total warnings across 6 presets + 500y run dropped `41 -> 3`, `0` errors, 500y pop `15,780`)**. Rebuilt both debug & release Windows DLLs (`12/12` Linux C++ suites `CHRONICLE_ALL_PASS`, all 6/6 classic + 18/18 long goldens bit-exact untouched).
> - **Proved 32/32 (100%) Live Chronicle v2 Surface Biomes (`4cf9f3d1`):** Added `--climate-matrix` 8-profile sweep to `tools/worldgen_audit/` (`7/7` pytest PASS) across **244 live Chronicle v2 worlds** (`180` default + `64` multi-climate -> `docs/WORLDGEN_AUDIT.md`): **`32/32 (100.0%)` base surface biomes reached live**, **`0` wet non-shipwreck sites**, **`0` zero-dungeon worlds**, **`0` errors**.
> - **Wired M9 Spell Composer Backend into `ValleySpellCaster` + Format-3 Persistence (`4485092d`):** Added `game/magic/valley_m9_spell_bridge.gd` (`ValleyM9SpellBridge`, pure headless `RefCounted`, ZERO visuals, ZERO raw RNG) compiling all **7 schools (`heat`, `cold`, `charge`, `water`, `earth`, `rot`, `sanctity`) × 7 forms (`touch`, `bolt`, `cone`, `wave`, `rune`, `ward`, `aura`)** onto live `ValleyMatterSite` (`MatterRegion` + `BlameTable`), persistent proximity runes, counter-mitigating wards (`75%` mitigation + repel), `M9CasterLawMorph` per-slot deeds, regional `ILLEGAL_CASTING` enforcement, and `TRVL` Format-3 persistence (`test_valley_m9_spell_composer_backend` **`16/16`**, `test_valley_spell_matter` **`24/24`**, `test_valley_spell_deed` **`10/10`**, `test_valley_spell_hud` **`13/13`**).
> - **Wired M7 Live Forging, Cooking, Property Deeds, Upkeep & Faction/Council/Directive Verbs (`d24c0532`):** Added `game/scenes/valley/valley_sim_command_router.gd` (`ValleySimCommandRouter`) multiplexing `CommandBus.sim_sink` across `ValleySurfaces`, `ItemLedger`, `M9AlchemyForge`, `ProgressionWorld`, `DirectiveDesk`, `LivelihoodsSession`, `M8Session`, `MaritimeShippingSim`, and `ShipyardArmadaSim` with automatic `ValleyPurse` reconciliation (`test_valley_m7_craft_property_faction_e2e` **`19/19`**, `test_ws7_economy` **`54/54`**, `test_ws5c_one_purse` **`22/22`**, `test_directive_desk_live` **`21/21`**).
> - **Wired M8 Siege/Naval & M11 Livelihoods/`player.needs=full` Backend + Format-3 Persistence (`9db46c95`):** Wired `FullNeedsDiseaseSim` (`eat`/`drink`/`rest`/`cure_disease`), farming, fishing, M8 `siege_start`/`siege_bombard` (obeying `politics.siege_rate`), `MaritimeShippingSim` (`40`-port sync + cargo charters), and `ShipyardArmadaSim` (keel laying) with full Format-3 `TRVL` persistence (`test_valley_m8_m11_world_depth_e2e` **`16/16`**, `0` orphans).
> - **Proved M10 Second Theme (`prehistoric`) Live `ValleySession` E2E Parity (`f6645d23`):** Fixed `ValleySession.set_theme_id()` / `boot()` so `ThemeData.set_active()` & `QuestData` sync before subsystem load (honoring both `opts.theme_id` and `config_overrides.theme`), fixed Gate A1 comment-noun leak in `game/themes/theme_op_registry.gd:484`, and added `game/themes/tests/test_m10_prehistoric_session_e2e.gd` (**`15/15`**, live Chronicle barter + forging + M9 spell + WCAG UiSkin + Format-3 `theme_id` reload; `test_m10_second_theme_gate` **`29/29`**, `test_theme_data` **`60/60`**, `theme_lint` `0 T01 / 0 T02`).
> - **Verified `KEY_H` Input Gates & Wired M14 `AdaptiveMusicDirector` Backend onto `ValleySession` (`e7e9a745`):** Verified `call_horse = KEY_H` & `debug_toggle_hints = KEY_CTRL+KEY_F1` (`input_lint --strict-raw` `0/995`, `shortcut_clash_lint` `0` errors / `33/33`, `client_prefs` `43/43`, `test_input_and_prefs_wiring` **`33/33`**, `test_valley_mounts` **`100/100`**). Added lazy headless `ensure_music_director` / `bind_music_director` / `sync_music_context` on `ValleySession` with M8 active-siege combat escalation and zero-leak `release()` teardown (`test_valley_adaptive_music_backend` **`13/13`**, `test_m14_ship_quality` **`235/235`**).
> - **Full CI & Standalone Windows Release EXE Re-Certification:** `data_tools_ci.sh` **`67/67`**, `overhaul_checks_ci.sh` **`69/69`**, `save_audit --check docs/SAVES.md` OK (`422/422`), `test_shipped_cache_fresh` **`2/2`** (`14` files, `30,772,094` bytes byte-exact), `test_release_readiness` **`24/24`**, `test_m6_integrated` **`18,130/18,130`**, `test_data_packs` **`564/564`**, `test_overhaul_p2_perf_and_viewmodel` **`166/166`**, `test_overhaul_p1_ui_detox` **`20/20`**, `test_config_chronicle_reach` **`62/62`**, `test_config_live_phase_b_reach` **`46/46`**, `test_chronicle_sites_and_poi_events` **`46/46`**, `test_m_collectors_live` **`56/56`**, `test_m_realm_watch` **`44/44`**, `test_post_m14_world_systems` **`47/47`**, `test_qa_first_hour_and_save_fuzz_bot` **`32/32`**, `test_save_scale_recovery_and_migration` **`24/24`**, `test_two_slot_valley_soak` **`16/16`**, `test_four_slot_lockstep_soak` **`14/14`**, `test_orientation_save_and_multislot` **`11/11`**, `test_mod_pack_multi_layer_stress` **`10/10`**, exported-EXE smoke **`8/8` PASS** (`flow_probe` `8/8` `0` errors, `339/339` SHA-256 manifest, `dist/RealmGDX-windows-x86_64.zip` **`112.55 MB`**). `main` remains untouched (`6fac1e09`) pending Claude's Phase A visual bar.

**Written:** 2026-12-16 (after integrating all 13 finished PC + Cloud A/B lanes onto `claude/overhaul-integration` at `73e4bd01`, passing 107/107 core Godot suites + 55/55 `data_tools_ci` + 8/8 exported-EXE release smoke/flow-probe, and preserving the 2 active WIP PC worktrees untouched).

**Audience:** A brand-new local Claude Code session/account on Aaron's Windows PC starting with **zero prior conversation context**, taking over as **Lead Designer, Architect, and Subagent Orchestrator** of **REALM: Living World (`RealmGDX`)**.

**Two-Phase Mandate (Continuous, End-to-End):**
- **Phase A (Immediate "In Action" Close-Out):** Finish all in-progress Production Vertical Slice lanes, complete all real-GPU Vulkan visual verification & 12-shot audit, pass `OVERHAUL_CHECKS_STRICT=1`, write `OVERHAUL_REPORT.md`, certify the Windows `--export-release` standalone build, and merge `claude/overhaul-integration` -> `main`.
- **Phase B (Full Realized, Modular, Customizable Game — `M4` Full Scale -> `M14`):** Without stopping after Phase A, pan out logically milestone-by-milestone through `docs/GAME_PLAN.md` and `docs/GAPS.md` until **every intended system, scale, depth, visual standard, theme boundary, config knob, and modding layer is live-playable, GPU-verified, and certified** in the Windows release build.

---

## 1. Vision, Design Pillars & Binding Owner Decisions

**What RealmGDX is:** A living-world voxel RPG built on **stock Godot 4.8-beta5 (Forward+ / Vulkan)** using GDScript plus two native Windows x86_64 C++ GDExtensions (`realm_voxel` + `chronicle`), uniting **crisp hand-built voxel craft (`1 voxel = 1/16 m`, Barony clarity)** with **Dwarf Fortress / Bannerlord simulation depth** (persistent Chronicle history, physics -> Deed -> rumour/crime/guard/price/voxel-world causal chains, living NPC schedules, MatterSim elemental fire/water/storm with cause attribution, Bannerlord-style character creation, deep player crafting/livelihoods/politics/magic/mounts/seafaring, and full data-driven modularity/modding).

**Binding Tone & Visual Bar (Non-Negotiable):**
- *"Whimsical, but never cartoony. Serious and dark fantasy in some places, beautiful and regal in others, like a true immersive RPG."*
- Reference for soul, warmth, and architectural craft density: the hand-built voxel hamlet & Sunken Flagon (`docs/visual-audit/baseline/extra/x77_scene_hamlet.png`, `x77_scene_inn.png`), `docs/STYLE_RULES.md`, and `docs/UI_STYLE.md` (whimsical / regal / dark culture skins, upright text only, WCAG >= 4.5:1, zero debug/kiosk/mobile-ad clutter).
- **Hard Visual Rule (`docs/CLAUDE_VISUAL_AUDIT_BRIEF.md`):** *"No UI, rig, weapon, shader, lighting, animation, or world change may ever be merged or packaged on headless tests alone."* Render real frames on the Vulkan GPU and **visually inspect every saved PNG** before trusting any subagent report.

**Binding Owner Decisions (`docs/GAME_PLAN.md` §8 + Later Playtest Overrides):**
1. **Reference rights:** Friend approved building on REALM's builders/kits/palette/shaders; credit in-game.
2. **Camera (Updated by Aaron 2026-12-14):** **Both 1st and 3rd person**, with **3rd-person (Skyrim/Souls-style over-the-shoulder/behind-hero framing) as the default**, toggling seamlessly to 1st-person. (Supersedes the older Dec 10 "1st person default" wording in `GAME_PLAN.md` §8 row 2.)
3. **Tone & gore:** Whimsical baseline palettes contrasted with dark-fantasy places/events (gallows, crypts, executions, plague pits, battlefields); `content.gore` (`off`/`low`/`full`, default `low`).
4. **Game day:** ~30 real minutes, with travel and sleep compressed, feeding the live Chronicle.
5. **Death:** No permadeath by default (defeat becomes a situation); permadeath is a config toggle.
6. **Combat style:** Simple attacks + stances first; directional combat (`combat.style = simple | directional`) is a required player option by M9.
7. **World size & biomes:** Fully customizable — from single basin up to massive multi-km worlds with dozens of distinct biomes (37 biomes already registered in `data/`, 18 cultures, 132 structure types), each with distinct palettes, flora, terrain shaping, weather, POIs, creatures, and quirks.
8. **Fire burning towns:** Enabled by default (`magic.fire_spread_in_towns`) with visible NPC firefighting (`sim.fire_response`: bucket chains, firebreaks, wetting, rebuild drives) feeding history.
9. **Every gap in `docs/GAPS.md` is valid and scheduled (G-1..G-78):** Nothing is dropped as "out of scope" — digging/building/terraforming, farming/livestock/hunting/fishing/mining, optional full survival needs, mounts & mounted combat, boats & naval combat, disease, stealth/theft/lockpicking, climbing/swimming, law/trials/prison, housing/business/inheritance, music/audio, UI/UX, tutorial, accessibility/gamepad, localisation readiness, modding tools, forging/cooking/elections/inventory.
10. **Multiplayer-Ready Architecture From Day One (`docs/MULTIPLAYER_READY.md`):** Co-op ships post-M14, but **every single milestone** enforces: zero player singletons (everything keyed per `player_slot`), every player action flows through the command bus, authoritative sim cleanly separated from presentation, multiple players allowed everywhere, delta serialization.
11. **Structures, Crafting & Pillar P8 ("Player-Deep, NPC-Cheap"):** Different biomes, factions, religions, and rural vs urban settlements MUST look and build distinctly (`docs/STRUCTURES.md`, 129–132 types). Every hands-on player mechanic pairs (a) rich interactive player depth, (b) cheap pure-function NPC abstraction at World/Region tier (zero unbounded per-NPC state machines), and (c) a bounded exit into Chronicle (goods tag with quality tier, capped unique `Item`, or `Deed`).

**Owner's Playtest #1 Verdict (`f82d09c`, 2026-12-16):**
- Verdict: *"pretty incredible ... seemed really solid."*
- Priorities that govern Phase A immediately: fun & weighty combat animations/feel (melee, bow, staff), smooth loads & tavern door transitions (no hitches > 100 ms, warm Continue <= 12 s, 1% lows >= 60 fps @ 1080p High, <= 350 draw calls), decluttered Belorgard square & crisp 16:9 + 21:9 HUD, Bannerlord-style character creator, and `"The Road In"` orientation questline ending with earning/buying Bramble the horse.
- **Autonomy:** You are the lead. Make design/engineering decisions directly, record one-line decisions in track READMEs/specs, work continuously with parallel subagents in isolated worktrees, and ship clean milestone releases without stalling.

---

## 2. Non-Negotiable Modularity, Customizability & "Live-Playable Only Counts" Contract

Adhere to these four architectural contracts across **both** Phase A and Phase B so the finished game is genuinely modular, customizable, and real:

1. **Strict Core vs. Theme Boundary (`data/themes/<theme>/`):**
   - Core C++ extensions (`realm_voxel`, `chronicle`), planners, and `game/core/` speak **only** abstract tags and roles (`food`, `fuel`, `metal`, `light_source`, `container`, `mount`, `guard`, `temple`, `tavern`).
   - Fantasy nouns, palettes, skins, recipes, spells, monster stats, and text tables live strictly in `data/themes/fantasy/` (and `data/` registries). Never hardcode fantasy strings or world assumptions into core planners or UI chrome.
   - Proven hard at **M10** when a second theme pack (prehistoric pack) runs on 100% unchanged core code & planners.
2. **"Everything RNG or Rule-Driven Is Configurable" (`docs/CONFIG_SCHEMA.md`, `data/config/schema.json`):**
   - Every new mechanic registers its schema knobs, ranges, defaults, forecast/validation hooks, and dedicated seeded `RealmRng` streams (`game/core/rng.gd`).
   - **Live runtime wiring is mandatory:** Worldgen, sim, combat, magic, economy, needs, AI, and UI MUST read and obey validated player config overrides — never silently fall back to hardcoded defaults.
3. **Layered Mod-Pack Readiness (`M13` Modding SDK, Designed For From Day One):**
   - Data registries load cleanly in layers: `core defaults` -> `data/themes/<active_theme>/` -> `user://mods/<enabled_pack>/` (deterministic load order, schema-validated via the same `datalint` / `config_lint` rules, safe conflict reporting).
   - Themes, biomes, cultures, structures, quests, items, recipes, spells, monsters, UI skins, and world rules must all be declaratively extendable or overridable by data packs without modifying GDScript or C++.
4. **"Live-Playable Only Counts" (`docs/GAPS.md` Audit Rule):**
   - Many M5–M14 subsystems currently have **headless simulation modules & unit tests**, NOT live playable integrations in the rendered game.
   - **A milestone or gap is NEVER closed until a real player can experience it end-to-end starting from `Title -> New Journey -> Live World` in the exported Windows `--export-release` EXE**, backed by real-GPU Forward+ screenshots, passing perf budgets (`<= 350` draw calls, `>= 60` FPS 1% lows @ 1080p High), `0` script/fatal errors, and passing headless + exported-EXE `flow_probe` CI.

---

## 3. Machine, Toolchain & Continuity Files

| Resource | Exact Path |
| --- | --- |
| Main repo checkout | `C:\Users\Aaron\Documents\GitHub\RealmGDX` (currently on `claude/overhaul-integration`) |
| GitHub remote | `LeviticusFigglebottom/RealmGDX` (**PUBLIC** repo — commit nothing private); `main` is at `6fac1e09` |
| Godot 4.8-beta5 console | `C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe` |
| GPU & Display | AMD Radeon RX 9070 XT (Vulkan Forward+), 3440x1440 monitor |
| Export templates | `%APPDATA%\Godot\export_templates\4.8.beta5\windows_release_x86_64.exe` (installed) |
| Release GDExtension DLLs | `game/bin/{chronicle,realm_voxel}.windows.template_release.x86_64.dll` (current; rebuild in WSL `hymn` only if C++ changes) |
| Subagent worktrees root | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\` |
| Shared agent brief | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\TRACK_BRIEF.md` |
| Production phase plan | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\briefs\PRODUCTION_PLAN.md` |
| Vertical slice plan | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\briefs\VERTICAL_SLICE_PLAN.md` |
| Lead merge helper | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\tools\lead_merge.sh` |
| GPU render mutex | `mkdir /c/Users/Aaron/AppData/Local/Temp/realm_claude/render.lock` (single windowed Godot at a time) |
| Prior Claude session memory | `C:\Users\Aaron\.claude\projects\C--Users-Aaron\memory\realm-gdx-{overhaul-state,playtest-1-feedback,project}.md` |
| Prior Claude transcript | `C:\Users\Aaron\.claude\projects\C--Users-Aaron\004105dd-2e92-48ec-b084-9690be03bbab.jsonl` (Opus 5.5 lead session through Trial t38 `6453f306`; older session `81a3864f-b313-48ef-9b43-331bb883bc37.jsonl`) |
| Primary live PC lead brief | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\HANDOFF_LEAD.md` (exact live worktree/report/cloud table) |
| Cloud A–M mailboxes | Git branch `origin/claude/cloud-hub` (worktree `realm_claude\realm-hub`, pushed at `a0f77597`): `docs/cloud/{CLOUD_BRIEF,INBOX,STATUS}_{C,D,F,K,L,M}.md` |
| Master game design docs | `docs/{GAME_PLAN,GAPS,SIM_CONTRACT,CONFIG_SCHEMA,MULTIPLAYER_READY,STYLE_RULES,UI_STYLE,BIOMES,CULTURES,STRUCTURES,CRAFTING,MAGIC,COMBAT,MONSTERS,DIALOGUE,QUESTS,STREAMING,SAVES,INPUT,CLIENT_PREFS,RELEASE_BUILD}.md` |
| Latest built Windows EXE | `C:\Users\Aaron\Documents\GitHub\RealmGDX\dist\windows\RealmGDX.exe` (+ `PLAY_REALMGDX.bat`, `dist\RealmGDX-windows-x86_64.zip`) |

---

## 4. Exact Verified Starting Point (`claude/overhaul-integration` @ `f082adc9`)

### Live Certified Baseline at `f082adc9` (2026-12-19, Windows Godot 4.8-beta5)
Built cleanly atop Opus 5.5's **Trial t38 (`6453f306`)** (which already merged `scenes d574a03e`, `combat-anim 32a1c994`, `combat-feel bcaf96c5`, `first-look 03fe79ac`, `perf c0be7c8b`, `creatures e9063a51`, and `worldgen c95ec0b1` behind `world.generator=v2`) plus Antigravity's **Waves 1–4 non-graphical systems/backend stack**:
- **Data Tools & Overhaul CI:** `data_tools_ci.sh` **`67/67` PASS**, `overhaul_checks_ci.sh` **`69/69` PASS**, `datalint` (`328` files `0/0/0`), `input_lint --strict-raw` (`131` actions, `KEY_H` mount + `Ctrl+F1` hints, `0/995` raw keys), `shortcut_clash_lint` (`0/0`), `client_prefs` (`43/43`), `theme_lint` (`0 T01 / 0 T02`), `save_audit` (`422/422` mapped), `config_reach` (`84` live, `59` chronicle, `119` menu-offered, `0` errors), `mod_lint` (`161` passed).
- **Core Godot & Systems Suites:** `test_shipped_cache_fresh` **`2/2`** (`14` files, `30,772,094` bytes byte-exact), `test_release_readiness` **`24/24`**, `test_m6_integrated` **`18,130/18,130`**, `test_data_packs` **`564/564`**, `test_m14_ship_quality` **`235/235`**, `test_overhaul_p2_perf_and_viewmodel` **`166/166`**, `test_valley_mounts` **`100/100`**, `test_region_safety` **`83/83`**, `test_config_chronicle_reach` **`62/62`**, `test_theme_data` **`60/60`**, `test_m_collectors_live` **`56/56`**, `test_ws7_economy` **`54/54`**, `test_post_m14_world_systems` **`47/47`**, `test_config_live_phase_b_reach` **`46/46`**, `test_chronicle_sites_and_poi_events` **`46/46`**, `test_m_realm_watch` **`44/44`**, `test_region_readers` **`35/35`**, `test_input_and_prefs_wiring` **`33/33`**, `test_qa_first_hour_and_save_fuzz_bot` **`32/32`**, `test_m10_second_theme_gate` **`29/29`**, `test_save_scale_recovery_and_migration` **`24/24`**, `test_valley_spell_matter` **`24/24`**, `test_ws5c_one_purse` **`22/22`**, `test_directive_desk_live` **`21/21`**, `test_overhaul_p1_ui_detox` **`20/20`**, `test_valley_m7_craft_property_faction_e2e` **`19/19`**, `test_valley_m9_spell_composer_backend` **`16/16`**, `test_valley_m8_m11_world_depth_e2e` **`16/16`**, `test_two_slot_valley_soak` **`16/16`**, `test_m10_prehistoric_session_e2e` **`15/15`**, `test_four_slot_lockstep_soak` **`14/14`**, `test_valley_adaptive_music_backend` **`13/13`**, `test_orientation_save_and_multislot` **`11/11`**, `test_mod_pack_multi_layer_stress` **`10/10`**, `test_m_caravan_road` **`7/7`**.
- **Standalone Windows `--export-release` Package (`dist/RealmGDX-windows-x86_64.zip`, `112.55 MB`):** `339/339` SHA-256 manifest verified, exported-EXE smoke **`8/8` PASS**, `flow_probe` **`8/8` PASS (`0` errors)**.

### Live Backend Modules Wired by Waves 1–4 (Ready for Visual/UI/3D Presentation — Do NOT Re-Plumb!)
| Subsystem | Authoritative Backend Entry Point on `f082adc9` | Persistence & Proof | What Remains (Claude Visual/Tangible Pass) |
| --- | --- | --- | --- |
| **Chronicle v2 Economy & Sites/POIs** | `chronicle/src/{sys_economy,world_sites}.cpp`, `Chronicle.get_sites(kind)` & `get_poi_events()` | 12/12 C++ PASS, `0` Y100 warnings, `32/32` surface biomes, `0` wet sites (`46/46`) | Wire `get_sites()`/`get_poi_events()` into Cloud K/L & `worldgen` visual placements; flip `world.generator=v2` default after GPU frames |
| **M9 Spell Composer (7×7)** | `ValleySpellCaster.compose_spell()` / `cast_composed()` -> `ValleyM9SpellBridge` (`game/magic/valley_m9_spell_bridge.gd`) | Format-3 `TRVL` (`m9_world_json` + `m9_bridge_json`), `16/16` + `24/24` | Tactile Spell Composer UI, rune/ward 3D VFX & glyph decals, visual deed morphology |
| **M7 Forging, Cooking, Property, Factions, Directives** | `ValleySession.submit_sim_command(slot, op, args)` -> `ValleySimCommandRouter` (`game/scenes/valley/valley_sim_command_router.gd`) | Format-3 `LDGR` + `PROG` + `ECON` + `ValleyPurse` sync (`19/19`, `54/54`, `22/22`, `21/21`) | Forge/hearth interactive stations & crafting/property/council UI cards in `UI_STYLE.md` look |
| **M8 Siege & Naval + M11 Livelihoods & `needs=full`** | `ValleySession.submit_sim_command()` + `ensure_hub_models` / `ensure_maritime_sim` / `ensure_shipyard_sim` / `livelihoods` | Format-3 `TRVL` (`livelihoods_json`, `maritime_state`, `shipyard_state`) + `PROG` (`16/16`) | Siege engine/wall destruction VFX, farming plot/fishing 3D props, hunger/thirst/fatigue/disease HUD, port/shipyard UI |
| **M10 Second Theme (`prehistoric`)** | `ValleySession.boot({"theme_id": "prehistoric"})` + `ThemeData` + `BarterPriceEngine` + `PrehistoricThemePack` | Format-3 header + `TRVL` `theme_id` reload (`15/15`, `29/29`, `60/60`) | New Journey theme selector UX & real-GPU prehistoric settlement/biome visual pass |
| **M14 Adaptive Music & `KEY_H` Mounts** | `ValleySession.ensure_music_director()` / `sync_music_context()` + `InputBinder` (`131` actions) | `13/13` + `235/235` + `33/33` + `100/100` | Live-play audio balance, real-GPU polish, remaining accessibility/credits/photo mode |

### Active Unmerged PC Visual/Gameplay Worktrees (Untouched — See `HANDOFF_LEAD.md` §3 for Exact Orders!)
All 10 PC `prod-*` lanes sit under `C:\Users\Aaron\AppData\Local\Temp\realm_claude\realm-prod-*` on top of `6453f306` + their latest Dec 18 round commits & `R\requests\lead_*.md` reports (all need to merge `f082adc9` after inspecting uncommitted WIP):
- **`realm-prod-people` (`72975dc3`, `dirty=0` — MERGE ON HOLD, GATES `main`)** & **`realm-prod-weapons` (`e99e4055`, `dirty=9` — GATES `main`)**: hands, grips, collars (`test_cover 891/0`), faces, sleeves, tool scales.
- **`realm-prod-combat-anim` (`69cb0d1b`, r15)** & **`realm-prod-combat-feel` (`3438feff`, r12)**: lock-on framing, ward hand, polearm `GripL 0.58`, 1P/3P camera & vault lock (`P6B-08`).
- **`realm-prod-ui` (`claude/prod-first-look`, `60f62039`, `dirty=14` active r10 WIP!)**: Marta+hearth arrival `(172, 420)`, night A/B sheet 33, `P6B-09`, class/tutorial UI.
- **`realm-prod-worldgen` (`655e59b9`, `dirty=2`, r7+)**: `start.place` knob (**append at END of `schema.json` past index 321 when rebasing onto `f082adc9`!**), back lanes, `TownWallBuilder`, `get_sites()`/`get_poi_events()` wiring, v2 default flip.
- **`realm-prod-perf` (`ccf99ef1`, `dirty=7`, r11)**, **`realm-prod-settle` (`55bff8aa`, `dirty=2`, r4)**, **`realm-prod-scenes` (`2ef1cac1`, `dirty=0`, r12)**, **`realm-prod-creatures` (`a412beae`, `dirty=5`, r6)**.
- **Preserve untouched:** `C:\Users\Aaron\AppData\Local\Temp\realm_ag\wave_m4_valley\m4_valley` (`m4/living-valley`); ignore stale `origin/claude/cloud-b-ws6b`.

---

## 5. Phase A — Immediate "In Action" Queue (Ship Production Vertical Slice -> Merge to `main`)

*(Historical Tier A1/A2 items already completed on `f082adc9`: `KEY_H`/`Ctrl+F1` input swap, `prod-mount-b` stable/audio/Maud `100/100`, `p1_ui_detox` 43-pref pin, `spikes/hamlet` strict-raw `0/1,118`, `test_region_readers` `35/35`, and legacy worktree cleanup. Follow **`HANDOFF_LEAD.md` §3–§5** as your live tactical execution checklist!)*

Run parallel subagents across isolated worktrees under `C:\Users\Aaron\AppData\Local\Temp\realm_claude\`, using `gdrun.sh` (4 slots, 1 windowed slot per lane) and visually inspecting every saved PNG before merging:

### Tier A1 — Judge Dec 18 Lane Rounds, Rebase onto `f082adc9` & Clear the `main` Visual Bar
1. **`people` (`72975dc3`) + `weapons` (`e99e4055`) [GATES `main`]:** Review trades-with-anvil & 3-light face sheets, fix HandMesh / tool prop scales / 1P sleeve cache / heavy hammer return, inspect every sheet by eye until hands, faces, hair, collars, and clothing pass cleanly.
2. **`combat-anim` (`69cb0d1b`) + `combat-feel` (`3438feff`):** Judge r15 lock-on shots & ward hand, re-solve polearm guards for `GripL 0.58`, close r12 vault lock/cistern webs/124-spot recount/hero-down bug + `P6B-08` + wolf/spider telegraph tells.
3. **`first-look` (`60f62039` + 14 dirty r10 files):** Commit r10 Marta+hearth arrival, judge sheet 33 (night A/B, tour two), fix `P6B-09`, and integrate creator class choice + tutorial flow.
4. **`perf` (`ccf99ef1`) + `settle` (`55bff8aa`) + `scenes` (`2ef1cac1`) + `creatures` (`a412beae`):** Judge r11 instancing A/B & `.import` tracking decision, r4 compact hamlets/name boards, r12 10-min barrow/vault playthrough sheets, and r6 pens/stirrups/horse tail.
5. **`worldgen` (`655e59b9`) + Cloud D/F/K/L merges:** Rebase `worldgen` onto `f082adc9` (re-append `start.place` at the end of `schema.json` + `gen_knob_ids.py` + rebuild Windows Chronicle DLLs), finish wall fitting & Osumar homes, trial-merge ready Cloud D (`drawcalls3`/`entrances`/`places`), Cloud F (`settlements`), Cloud K (`dungeons` now fed by live `get_sites()`!), and Cloud L (`all`/`pois`/`looks`/`flora`/`registry` now fed by live `get_poi_events()`!), resolve the 4 open Cloud PC rulings (`LiveCadence`, `world.generator` menu offer, wet uplands, `DATA_SKIP`), and flip `world.generator=v2` + region streaming default ON once GPU frames pass!

### Tier A2 — Visual/Tangible Presentation Over Wave 4 Backends & Phase A Ship Gate
6. **Hook tactile RPG UI & 3D presentation onto Wave 4's already-wired live backends** (M9 Spell Composer UI/VFX, M7 forging/cooking/property/council stations, M8 siege/naval & M11 survival/livelihoods HUD/props, M10 prehistoric theme selector & GPU check) — zero simulation plumbing to re-write!
7. Capture the **12-shot live Forward+ Contact Sheet** (`1920x1080` & `2560x1080`, High -> `docs/visual-audit/after/`), pass `contact_sheet.py check` **12/12 PASS**.
8. Run all 6 automated probes under **`OVERHAUL_CHECKS_STRICT=1`**, write **`docs/visual-audit/OVERHAUL_REPORT.md`**, pass `data_tools_ci.sh` + Godot CI (`-Profile core` & `full`), build & certify final Windows `--export-release` EXE + zip (`-Mode release -StrictReleaseDll -SmokeTest -FlowProbe -Zip`) + real-Vulkan windowed `flow_probe`, **merge `claude/overhaul-integration` -> `main`**, publish GitHub pre-release, and proceed straight into Phase B (§6)!

---

## 6. Phase B — Full Realized, Modular, Customizable Game (`M4` Full Scale -> `M14`+)

Immediately after Phase A lands cleanly on `main`, roll forward systematically through the full `docs/GAME_PLAN.md` §6 and `docs/GAPS.md` roadmap. **Every milestone below must ship as live-playable in the Windows `--export-release` EXE with real-GPU captures, passing perf budgets (`<= 350` draw calls, `>= 60` FPS 1% lows @ 1080p High), 0 errors, and full config/theme modularity.**

Audit what already exists in `game/` (many subsystems have headless sims/models built during earlier waves) vs. what is genuinely wired into live play, and elevate every milestone to full playability:

### Milestone B1 — Full M4 Open-World Scale, Streaming & Live Config Enforcement
- **Scope (`GAME_PLAN.md` M4, `STREAMING.md`, `BIOMES.md`, `CONFIG_SCHEMA.md`):**
  - Graduate from the single 512 m Belorgard basin to a **seamless streamed 2x2 km Living Valley** (`3–5` distinct walkable hamlets connected by roads, bridges, milestones, and roadside vignettes; `>= 6` live distinct biomes with real biome palettes/flora/weather/POIs; physical caravan parties patrolling roads you can meet, escort, or raid; multiple generated dungeons).
  - **Live Config Validation & Override Enforcement:** Ensure every New Journey knob in `data/config/schema.json` (world size, biome mix, climate, chaos, fire spread/remediation, gore, permadeath, combat style, jump-in year, starting rules, item caps) is **validated and genuinely obeyed at runtime** (no ignored overrides).
  - **Full Live M4 Premise Proof:** From Title -> New Journey, commit one major deed (kill bandit captain, deliver grain, or burn a granary with live NPC firefighting) and observe consequences across prices, dialogue/rumours, map pins, Chronicle book, and voxel geometry within 1–3 sessions — captured on real GPU.

### Milestone B2 — M7 Live Progression, Factions, Companions, Property, Law & Crafting
- **Scope (`GAME_PLAN.md` M7, `M7_PROGRESSION.md`, `M7_CRAFT_CRIME.md`, `CRAFTING.md`, `STRUCTURES.md`):**
  - Wire use-based skills & unlockable perks across **all 6 weapon families** into live combat & character sheet.
  - Wire live **reputation ledger, faction ranks/verbs, and council votes** with visible political outcomes in towns.
  - Wire **property ownership** (buy or inherit a generated voxel house, stash, rest, decorate).
  - Wire **4-member companion party** with live AI following/fighting/camping, approval reactions to deeds, and equipment management.
  - Wire **live interactive forging & cooking** (`simple` mode first with real forge/hearth voxel stations, material properties & heat source driving outputs, Pillar P8 NPC abstraction + bounded item caps).
  - Wire **live law, trials, fines/prison, disguise, crime syndicates & fences**, plus **16+ distinct live structure types** (civic seats, temples, bakeries, guilds).

### Milestone B3 — M8 Open-World Scale, Kingdoms, Sieges & Regional Travel
- **Scope (`GAME_PLAN.md` M8, `M8_SCALE_TRAVEL.md`, `STRUCTURES.md`, `BIOMES.md`):**
  - Seamless streamed **4x4 km medium world (~40 rural & urban settlements)** with customizable larger sizes (`huge` / experimental km with honest forecast warning), **distant visible town silhouettes & castles** (LOD ring + atmospheric haze), and **`>= 12` live distinct biomes**.
  - **42+ live structure types** distinguishing rural hamlets from walled cities: city cores, curtain walls & gatehouses, castles & palaces, cathedrals & monasteries, inns, counting houses/banks, ferries, market-day squares.
  - Live **fast travel with road encounters & "news on arrival"**, **banking**, **sieges & destructible wall integrity**, **instanced war-band battles** (player war band with 3 orders: follow / hold / charge), and **Region-tier NPC schedules at scale**.
  - **Mandatory GPU Exit Check:** Ride on horseback from a walled city to a distant visible castle across multiple biomes while holding `<= 350` draw calls and `>= 60` FPS 1% lows at 1080p High.

### Milestone B4 — M9 Magic Depth, Directional Combat & Deep Crafting
- **Scope (`GAME_PLAN.md` M9, `MAGIC.md`, `COMBAT.md`, `CRAFTING.md`):**
  - Live **Spell Composer** covering all 5 elemental schools + **Rot and Sanctity**, with expanded forms (**rune, ward, wave** alongside bolt/touch) all running on MatterSim with cause attribution and per-cast budgets.
  - **Material-based armour**, **NPC casters gated by law & personality**, and **deed-driven visual morphology**.
  - Full **Directional Combat (`combat.style = directional`)** selectable in Settings alongside `simple`, sharing all weapon families/stances/animations/parry-poise feel.
  - **Alchemy, exotic heat sources/forges, and `standard` + `deep` crafting modes** (owner-tunable hammer/brew skill loops), plus **academy and alchemist** live structures.

### Milestone B5 — M10 Second-Theme Modularity Proof Gate
- **Scope (`GAME_PLAN.md` M10, `GAME_PLAN.md` §4.12):**
  - Audit and strip any remaining hardcoded fantasy assumptions from core C++/GDScript/planners/UI.
  - Build and play-verify a **Second Theme Pack (`data/themes/prehistoric/`)**: distinct voxel palette/reskin, barter economy, 3 theme-specific building types, and 1 theme-specific world operation — booting from Title -> New Journey -> Live World on **100% unchanged core engine and planners**.
  - **Hard Gate:** Both `fantasy` and `prehistoric` pass full headless + GPU capture + exported-EXE smoke without a single `if theme == ...` branch in core logic.

### Milestone B6 — M11 Livelihoods, Survival & Home
- **Scope (`GAME_PLAN.md` M11, `GAPS.md` §5):**
  - Live **plan-based building**, **farming, livestock, hunting, fishing, and mining** (Pillar P8 NPC abstraction + bounded economy outputs).
  - Optional **`player.needs = full`** (hunger/thirst/fatigue/warmth/disease, cleanly toggleable in config).
  - **Rowboat** water traversal, **disease** outbreaks & remedies, **furnishing & running a player business**, **courtship, family & heir inheritance**, **pets**, **tavern gambling & musical/skald performing**.

### Milestone B7 — M12 Full Structures, Culture & Biome Breadth
- **Scope (`GAME_PLAN.md` M12, `STRUCTURES.md`, `BIOMES.md`, `CULTURES.md`):**
  - Bring **all 129–132 structure types** live into worldgen with verified biome/culture/faction/religion differentiation (theatres, arenas, libraries, aqueducts, shipyards, glassworks, citadels, temple-citadels, columbaria, monster-tribe architecture, mobile/nomad settlements).
  - **LandPlan fields & property boundaries**, **staged visible construction** over time, **diegetic world signage**, **multi-storey interiors (> 2 storeys)** with full walkability gates (`game/tools/walkability.gd`), and the **full 24–37 biome catalogue** live and visually distinct.

### Milestone B8 — M13 Depth Breadth & Player Modding SDK
- **Scope (`GAME_PLAN.md` M13, `GAPS.md` §5):**
  - **Mounted combat & mount gear** (saddles, barding, lance/sword/bow from horseback, horse stamina/armour).
  - **Sailing & naval combat** (ships, wind/helm, coastal trade/raiding, shipyards).
  - **Free voxel sculpting & building** (bounded cleanly inside persistence/chunk deltas and MatterSim).
  - **Full Modding SDK & Layered Mod Loader:** Documented `mods/<pack>/` manifest, hot-validated layered loading (`core` -> `theme` -> `mods`), CLI mod pack validator (`tools/mod_lint/`), and in-game Mod Manager screen on Title/New Journey so players can modularly mix, match, create, and toggle themes, biomes, cultures, structures, quests, items, recipes, spells, monsters, and rule overrides with zero code edits.
  - **Lord play, standing for election, NPC commissions, enchanting**, and the reserved crafts (**weaving, dyeing, pottery, glass, carpentry, tanning**).

### Milestone B9 — M14 Ship Quality & Final 1.0 Production Release
- **Scope (`GAME_PLAN.md` M14, `GAPS.md`, `RELEASE_BUILD.md`):**
  - **Adaptive music system** (exploration, settlement culture, tavern hearth, tension/combat, dark crypt, victory), full **accessibility suite** (captions/bark speaker names, colour-blind cues, reduced motion, UI/text scaling, hold/toggle remapping), **100% gamepad parity** across every screen & mechanic, **localisation-ready string tables**, **min-spec hardware profiling sign-off**, polished **Credits** (including crediting the friend's original REALM craft) and **Photo Mode**.
  - Final full-game visual audit across biomes, cities, interiors, dungeons, combat, magic, mounts, sailing, and second theme; full `data_tools_ci` + `overhaul_checks_ci` (`STRICT=1`) + full Godot CI (`-Profile full`) + certified final Windows `--export-release` EXE & zip on `main`.
  - *(Post-M14 stretch once M14 is shipped and signed off: generated religions/doctrines/myths, Mind magic, 300-year epochs, culture drift, steampunk theme, deeper vassalage, and seamless co-op multiplayer leveraging the `MULTIPLAYER_READY` foundation maintained throughout.)*

---

## 7. Non-Negotiable Technical Guardrails & PC Rules (Apply in Both Phase A & Phase B)

1. **Parallel Subagent Execution:** Spawn background subagents in dedicated worktrees under `C:\Users\Aaron\AppData\Local\Temp\realm_claude\realm-<lane>` (never let two subagents edit the same worktree or directly edit `C:\Users\Aaron\Documents\GitHub\RealmGDX`). Use `TRACK_BRIEF.md` + per-lane briefs + `tools/lead_merge.sh` for clean merges.
2. **Single-Writer GPU Mutex (`render.lock`):** ONLY ONE windowed Godot process on the PC at a time. Every non-headless Godot run MUST acquire/release `/c/Users/Aaron/AppData/Local/Temp/realm_claude/render.lock` with a `trap` cleanup; release between runs, never hold while editing. Headless runs need no lock.
3. **Per-Worktree `user://` Isolation:** Concurrent Godot runs share `%APPDATA%\Godot\app_userdata\Realm` by default and WILL corrupt save/door/flow tests. Always set `APPDATA=<worktree>\.userdata` (excluded via `.git/info/exclude`) per parallel worker.
4. **NEVER Use `git stash`:** The stash stack is shared across all worktrees of the repo — always use temporary WIP commits on your branch instead.
5. **Refresh Class Cache After Merges:** Run `"$GODOT" --headless --import --path game` after merging branches that add `class_name` scripts so `game/.godot/global_script_class_cache.cfg` stays current.
6. **Godot 4.8 Strictness & Anti-Hang Rules:**
   - Never run a non-test helper `.gd` with `--script` (it hangs Godot).
   - Always use `str(array)` (NEVER `String(array)` — Godot 4.8 throws a runtime constructor error that aborts `_run()` before `quit()` and hangs headless tests indefinitely).
   - Enforce per-test timeouts on batch runs.
   - Always run `game/tools/walkability.gd` + exported-EXE fall-through sweeps on new content milestones (`docs/SCALE.md`).
7. **Hygiene & Repo Invariants:**
   - Stage files by explicit name; clean untracked `game/**/*.uid` and `*.import` files created by `--import` before committing.
   - Commit as `git -c user.name="LeviticusFigglebottom" -c user.email="LeviticusFigglebottom@users.noreply.github.com" commit` with LF line endings (`* -text`; in Python on Windows write with `newline=''`).
   - Keep `window/stretch/aspect="keep_height"` in `game/project.godot`; per-`player_slot` only (`lint_player_singleton.gd` clean); zero raw keys (`input_lint --strict-raw`); zero raw RNG (`raw_rng_lint check` 0/0); zero `var_to_bytes`/`store_var`; WCAG >= 4.5:1 contrast; upright text only; 0 orphan nodes.
   - Refresh `docs/FORK_DRIFT.md` (`python -I -B tools/fork_drift/fork_drift.py --root . --no-git --write-doc docs/FORK_DRIFT.md`) and `docs/SAVES.md` (`save_audit.py --check docs/SAVES.md`) whenever touched files affect them. Run Python tool pytest suites via `bash tools/ci/data_tools_ci.sh` (individual tool `conftest.py` files clash if combined).
   - Rebuild native C++ GDExtensions in WSL `hymn` (via PowerShell, never Git Bash) ONLY when `engine/`, `gdx/`, or `chronicle/src/` changes, updating both `template_debug` and `template_release` DLLs in `game/bin/`.
   - Never touch `reference/`, `.wslconfig`, WSL `/root/realm`, `m4/living-valley` worktree, or `docs/OFFLOAD_JOBS.md`.
8. **Per-Milestone Ship Discipline:** At the close of Phase A and each Phase B milestone (`B1`–`B9`), merge cleanly to `main`, push `main`, rebuild and certify `dist/windows/RealmGDX.exe` + `dist/RealmGDX-windows-x86_64.zip` (`8/8` smoke + `8/8` flow probe + windowed Forward+ flow probe), and log real-GPU visual & perf evidence so Aaron always has a fresh playable release build on disk.
