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
| GitHub remote | `LeviticusFigglebottom/RealmGDX` (private repo); `main` is at `6fac1e0` |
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
| Prior Claude transcript | `C:\Users\Aaron\.claude\projects\C--Users-Aaron\81a3864f-b313-48ef-9b43-331bb883bc37.jsonl` (stopped 2026-12-16 11:03 UTC at `88af99f`) |
| Cloud A/B mailboxes | Git branch `origin/claude/cloud-hub`: `docs/cloud/{INBOX.md,STATUS.md,INBOX_B.md,STATUS_B.md,PRODUCTION_PLAN.md}` |
| Master game design docs | `docs/{GAME_PLAN,GAPS,SIM_CONTRACT,CONFIG_SCHEMA,MULTIPLAYER_READY,STYLE_RULES,UI_STYLE,BIOMES,CULTURES,STRUCTURES,CRAFTING,MAGIC,COMBAT,MONSTERS,DIALOGUE,QUESTS,STREAMING,SAVES,INPUT,CLIENT_PREFS,RELEASE_BUILD}.md` |
| Latest built Windows EXE | `C:\Users\Aaron\Documents\GitHub\RealmGDX\dist\windows\RealmGDX.exe` (+ `PLAY_REALMGDX.bat`, `dist\RealmGDX-windows-x86_64.zip`) |

---

## 4. Exact Verified Starting Point (`claude/overhaul-integration` @ `73e4bd01`+)

### Already Merged & Certified on `claude/overhaul-integration`
Base `88af99f` (Phase 0–2 overhaul tracks + WS1–WS10 + `prod-mount` + `ws9b` + P3 r1 `c2da58a` + P5 r1 `8633943`) PLUS **all 13 finished PC & Cloud A/B lanes** cleanly merged and verified:

| # | Branch | Merge Commit | What Landed |
| --- | --- | --- | --- |
| 1 | `claude/prod-perf` (`82f2e11`) | `1ff61562` | P1 valley/inn parking (`WorldParking`), Flagon door 16.7 s -> 0.4–0.55 s, `LoadingVeil` card, square declutter & waypost moved to east highroad verge |
| 2 | `claude/prod-combat-anim` (`e00fa59`) | `a59556fd` | P2 weighty 3P melee/bow/staff animations, `RigActor` `anim_event` hooks, `test_anim_events` (11/11) |
| 3 | `origin/claude/prod-ui` (`70e6ef7`) | `a3c7e427` | P4 single `HudLayout` authority (16:9 + 21:9/2000x840 zero overlap), `UiKeyCap`, per-scene F1 `ControlsHelp`, `SettingsWindow`, poise groove & stamina pulse |
| 4 | `origin/claude/cloud-prod-quest` (`d68d22a`) | `0c317fa5` | 8-step orientation questline `"The Road In"`, bound to real Bramble mount & creator discipline flavour |
| 5 | `origin/claude/cloud-b-classes` (`c530229`) | `17f65de3` | Real Bannerlord lifepath & discipline data/effects (`lifepaths.json`, `disciplines.json`, `kit.json`, `CreatorRules`, `test_creator_rules` 156/156, `test_creator_journey` 28/28) |
| 6 | `origin/claude/cloud-talk-face` (`1cdc826`) | `ebda077f` | Valley & hamlet residents pause and turn to face player during dialogue + WS3 docs sync |
| 7 | `origin/claude/cloud-b-review` (`59e5629`) | `171f6b9d` | 6 slice regression fixes (loot/spells after rebuild, spell refusal text, props travel, Companions freed lambdas) |
| 8 | `origin/claude/cloud-b-integ-fix` (`8a908ce`) | `bbad8dcf` | `test_valley_life` LIFE-14/17 count sync |
| 9 | `origin/claude/cloud-tm09` (`f98fe16`) | `48b8c246` | Lockstep inn collision determinism & `test_core_init_counts` |
| 10 | `origin/claude/cloud-b-combat-sys` (`e0ee60e`) | `147cbbe3` | 60 Hz deterministic combat systems (`CombatSys`: parry windows, poise/stagger, stamina rhythm, combo data, telegraphs, AI answers) |
| 11 | `origin/claude/cloud-ws6b` (`49890c2`) | `3b81a8f7` | `CraftCellPatch.hide_site`/`restore_site`, barrow Will cost, `cast_touch` on Caps Lock, `ValleySpellHud`, `MatterWatch` move tracking |
| 12 | `origin/claude/cloud-b-load` (`b51347c`) | `73d745c6` | Fine load phases, threaded terrain grid, worker far-ring colors, export-safe cache keys (`LoadTrace`) |
| 13 | `origin/claude/cloud-b-pad` (`845e335`) | `46d5b288` | Gamepad/keyboard reachability across all valley & creator pages (`test_pad_pages` 73/73, `test_pad_creator`), canonical **127** action count synced everywhere |
| — | Mechanical integration seam fixes | `867fa390`, `73e4bd01` | Mapped 3 `b-load` probes in `docs/SAVES.md` (393/393), restored `Waystones` in `test_release_pkg.py`, fixed Godot 4.8 `String(Array)` in `test_creator_journey.gd`, wired `prod-perf` door parking <-> `prod-quest` `OrientationInteriorCard`/`ValleyOrientation` (`OQ01`–`OQ15` 16/16), updated `test_inn_purse.gd` for `b-classes` `ItemModel` kit upgrade (`IP01`–`IP10` 10/10) |

### Verified Green Baseline at `73e4bd01` (Windows Godot 4.8-beta5)
- **Core Godot CI (`tools/ci/run_godot_headless_ci.ps1 -Profile core`):** **107/107 PASS** (0 failures, 0 script errors, 0 orphans).
- **Python Hygiene (5/5 PASS):** `input_lint --strict-raw` (127 actions, 0 raw keys across 806 files), `raw_rng_lint check` (0/0), `mouse_capture_lint check` (0/0), `shortcut_clash_lint check` (0/0), `verify_release_readiness --strict` (6/6 PASS).
- **Data Tools CI (`bash tools/ci/data_tools_ci.sh`):** **55/55 PASS** (`datalint` 267 files 0 errors/warnings, `doccounts` 91/91 fresh, `fork_drift` fresh, `save_audit` 393/393 mapped, `ai_budget` 0 errors, `release_pkg` 20/20).
- **Overhaul Checks CI (`bash tools/ci/overhaul_checks_ci.sh`):** **67/67 pytest PASS**; `rig_scale` PASS (0), `road_vignettes` PASS (0/6 fail, max 52 m, 28 vignettes); static `ui_layout` flags only 1 expected full-rect (`game/ui/loading_veil.gd:70`).
- **Windows `--export-release` Standalone Build (`dist/windows/RealmGDX.exe`, 98.8 MB + `dist/RealmGDX-windows-x86_64.zip`, 82.94 MB):** **8/8 exported-EXE smoke PASS** (`276/276` SHA-256 manifest, `exe_check_boot` 127/127 actions & 4/4 worlds, all 4 scenes 0 fatal errors, **`flow_probe` 8/8 PASS with 0 ERROR lines**, `new_journey` 12.9 s, `continue` 14.6 s, bit-exact Chronicle save/Continue hash).

### Preserved Active WIP Worktrees (DO NOT LOSE — Unmerged Round-2 Local Work!)
1. **`C:\Users\Aaron\AppData\Local\Temp\realm_claude\realm-prod-combat-feel`** (`claude/prod-combat-feel` @ `ac0e92c` + **4 uncommitted round-2 files**: `data/combat/encounter_tuning.json`, `game/combat/feel/encounter_tuning.gd`, `game/combat/feel/tests/test_combat_impact_feel.gd`, `game/world/dungeons/dungeon_bestiary.gd`).
2. **`C:\Users\Aaron\AppData\Local\Temp\realm_claude\realm-prod-creator`** (`claude/prod-creator` @ `8633943` + **10 uncommitted round-2 files**: `hero_builder.gd`, `hero_look.gd`, `hero_preview.gd`, `test_character_creator.gd`, `test_hero_look.gd`, `capture_heroes.gd`, `living_valley.gd`, `inn_bubble.gd`, `hamlet_demo.gd`, `procedural_dungeon_host.gd`).
3. **`C:\Users\Aaron\AppData\Local\Temp\realm_ag\wave_m4_valley\m4_valley`** (`m4/living-valley` @ `eef402bc`) — preserve untouched.
4. **Ignore `origin/claude/cloud-b-ws6b`** (stale alias; `origin/claude/cloud-ws6b` `49890c2` is already merged).

---

## 5. Phase A — Immediate "In Action" Queue (Ship Production Vertical Slice -> Merge to `main`)

Run parallel subagents across isolated worktrees under `C:\Users\Aaron\AppData\Local\Temp\realm_claude\`, holding `render.lock` for single-writer windowed GPU captures and visually inspecting every saved PNG before merging:

### Tier A1 — Finish WIP Round-2 PC Lanes & Cross-Lane Wire-Ups
1. **P3 `combat-feel` (`realm-prod-combat-feel`):** Commit existing round-2 WIP, merge latest `claude/overhaul-integration` (bringing P2 `anim_event` + `b-combat-sys` `CombatSys` + P4 poise HUD), wire `actor.notify_contact(...)` in `living_valley.gd:action_perform_melee_swing` (`docs/prod/combat-feel/README.md:44`), reconcile `CombatFeelHooks` with `CombatSys`, fix the `prod-quest` finding where a world collider blocks +Z melee sweeps on `dummy_timber` (`docs/slice/prod-quest/README.md:106-109`), capture 30 fps real-game combat strips, verify `fight_log.gd` tuning table, inspect frames, merge.
2. **P5 `creator` (`realm-prod-creator`):** Commit existing round-2 WIP, merge `claude/overhaul-integration` (bringing real `b-classes` data/rules + P4 shared UI kit), finish dark-skin face readability, feminine/masculine body pass, discipline carry-over into the Sunken Flagon inn (`docs/prod/creator/README.md:133`), and voice bark hookup; capture updated live valley/inn/hamlet/dungeon character frames (`b_valley_*` post-fix), inspect frames, merge.
3. **P2 `combat-anim` (`realm-prod-combat-anim`, merge integration):** Finish first-person view-model animation parity (`docs/prod/combat-anim/README.md:138`); implement proper `ride` pose + mount/dismount/whistle clips in `rig_style_defaults.gd` requested by `prod-mount` (`docs/slice/prod-mount/README.md:185-189`, replacing `sit` override so mounted riders never claim benches); capture 1P+3P melee/bow/staff/riding 30 fps strips, inspect frames, merge.
4. **P4 `ui` (`realm-prod-ui`, merge integration):** Wire `ValleySpellHud` (from `ws6b`) into `HudLayout.place(self, HudLayout.SPELL, ...)`, replace literal `"[E]"` in `valley_mounts.gd` prompts with `UiKeyCap`, add stamina-refuse vignette if appropriate, and add `# overhaul-ok` allowlist comment on `game/ui/loading_veil.gd:70` so static `ui_layout` is 0 findings.
5. **Pending `INBOX_B 12:40` Input Decision (NOT YET APPLIED despite `46d5b288`'s commit message!):** `data/input/actions.json` still has `call_horse` on `KEY_BACKSLASH` and `debug_toggle_hints` on `KEY_H`. Move `call_horse` default to **`KEY_H`** (keep `JOY_BUTTON_TOUCHPAD`), move `debug_toggle_hints` off `H` to **`Ctrl+F1`** behind `--dev-shortcuts` in debug builds, update `test_input_and_prefs_wiring.gd` / `docs/INPUT.md` / `tools/release_pkg/HOW_TO_PLAY.txt`, keep `input_lint --strict-raw` + `shortcut_clash_lint` at `0/0`.

### Tier A2 — `prod-mount-b` Polish & P1 Performance Close-Out
6. **`prod-mount-b` (`docs/slice/prod-mount/README.md:191-200`):** Add voxel-bounds collision on Harrow's Stable (like `polish-r4` grounded props), add hoofbeat/gallop audio + dust VFX + neigh cues, gate night trading cleanly on Maud Harrow's schedule (or align night dialogue), and give Maud a live WS3 `ValleyTalk` topic set.
7. **P1 `perf` Close-Out (`docs/prod/perf/README.md:144-161`):** Re-measure windowed `door_perf.gd` & `route_perf.gd long=300` on the merged head (with `b-load` & `ws9b` in!); close warm Continue <= 12 s, prewarm shader pipelines behind `LoadingVeil` to kill post-load > 100 ms hitches, and profile/raise 1% lows toward >= 60 fps @ 1080p High.

### Tier A3 — Real-GPU Windowed Visual Verification (RX 9070 XT, Hold `render.lock`)
8. **Verify `ws9b` double-sided collision-soup shadows on real Vulkan GPU** in hamlet, inn, and dungeon (`STATUS.md`), plus real draw-call & FPS numbers, BEFORE making any optional `ws9b` shadow look trades.
9. **Capture & visually inspect all owed lane frames:** Mounts `M1`–`M13` (`docs/slice/prod-mount/README.md:163-184`), Orientation Quest `#1`–`#11` + Aldric yard strip (`docs/slice/prod-quest/README.md:114-141`), burning granary perf/look, Hollowbone Barrow combat, living clock dusk->dawn, updated creator faces, and combat strips. Fix any defect spotted by eye.

### Tier A4 — Vertical Slice Ship Gate & Merge to `main`
10. Capture the **12-shot live Forward+ Contact Sheet** (`game/tools/visual_audit/capture_contact_sheet.gd` at `1920x1080` & `2560x1080`, High preset -> 256-colour PNGs in `docs/visual-audit/after/`), pass `contact_sheet.py check`, and verify **12/12 PASS** vs `docs/visual-audit/BASELINE.md`.
11. Run all 6 automated probes under **`OVERHAUL_CHECKS_STRICT=1`** (`run_probes.sh` + `overhaul_checks_ci.sh`) and confirm 6/6 PASS.
12. Write **`docs/visual-audit/OVERHAUL_REPORT.md`**, pass `data_tools_ci.sh` (55/55) + `run_godot_headless_ci.ps1 -Profile core` (and check `-Profile full`), build & certify final Windows `--export-release` EXE + zip (`build_windows_release.ps1 -Mode release -StrictReleaseDll -SmokeTest -FlowProbe -Zip`) + real-Vulkan windowed `flow_probe` (`-FlowProbe -FlowProbeWindowed`), **merge `claude/overhaul-integration` -> `main`**, push `main`, and deliver Playtest #2 release artifacts.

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
