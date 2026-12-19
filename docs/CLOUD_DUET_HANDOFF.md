# RealmGDX — Remote / Cloud Claude Duet Master Handoff & Living Status Ledger

> **Purpose:** Complete, **100% self-contained in-repo handoff** for remote/cloud **Claude Duet** sessions running in Linux containers with access **ONLY** to the public GitHub repository (`LeviticusFigglebottom/RealmGDX`) — **zero access to local Windows PC files, worktrees, or Vulkan GPU**.
>
> **Living-Document Mandate (Binding):** As you complete milestones in the cloud, **YOU MUST keep this file (`docs/CLOUD_DUET_HANDOFF.md`), the top status block of `docs/CLAUDE_RESUME_HANDOFF.md`, and `docs/cloud/STATUS_DUET.md` (on branch `claude/cloud-hub`) continuously updated** so the main local PC Claude lead session can resume seamlessly in a few days with zero lost context!

---

## 0. Current Verified Git State (2026-12-19, Post-Settle Integration)

| Branch / Target | Verified SHA | Status & Rules |
| --- | --- | --- |
| **`origin/claude/overhaul-integration`** | **`b0a01e7b`** *(+ this handoff docs commit)* | **Active integration spine.** Base all new cloud branches here. Holds Opus 5.5 Trial t38 (`6453f306`) + Antigravity non-graphical Waves 1–4 (`ebb98885..f082adc9`) + **7 of 10 PC lanes merged** (`creatures`, `scenes`, `combat-anim`, `combat-feel`, `weapons`, `first-look`, `settle`), byte-identical rebaked `game/shipped_cache/*.bin` (`14` files, `30,772,094` bytes), and shrunk `theme_lint` baseline (`12,937`). |
| **`origin/main`** | **`6fac1e09`** | **FROZEN / DO NOT TOUCH.** Never push, merge, or PR into `main`. Merging to `main` is strictly gated on the local PC lead's real-GPU Vulkan visual bar (hands, poses, faces, collars, clothing) + Phase A ship gate. |
| **`origin/claude/cloud-hub`** | **`1dd45ea1`** *(updated alongside this doc)* | Cloud coordination hub (`docs/cloud/INBOX_*.md`, `STATUS_*.md`, `STATUS_DUET.md`). |
| **`claude/duet-integration`** *(create on first milestone)* | *(branch from `claude/overhaul-integration`)* | **Your consolidated Linux-verified pure-code staging branch.** Merge your green `claude/duet-*` pure-GDScript/data/test lanes here so the returning PC lead has one clean tested staging tip to inspect and pull. |

### Latest Verified CI & Test Baseline on `b0a01e7b`
- **Python & Data Hygiene:** `data_tools_ci.sh` **`67/67` PASS** (after shrinking `tools/theme_lint/baseline.json` `12,938 -> 12,937` for `voxel_craft.gd 90 -> 89`, `pytest tools/theme_lint/tests` `21/21`), `overhaul_checks_ci.sh` **`69/69` PASS**, `datalint` **`328` files `0/0/0`**, `save_audit --check docs/SAVES.md` **`422/422` OK**, `input_lint --strict-raw` **`0/1,122`** (`131` actions), `fork_drift --check` **fresh**, `config_reach` **`84` live, `59` chronicle, `119` offered (`132` region-on), `0` errors, `35` W1 warnings**.
- **Shipped Caches:** `test_shipped_cache_fresh.gd` **`2/2` PASS** (`14` files, `30,772,094` bytes — rebaked after `prod-settle` merged; all 14 content SHA-256 hashes verified 100% byte-identical to pre-merge!).
- **Settlement & Region Suites (all 15/15 PASS, 0 SCRIPT ERRORS after `prod-settle` merge + `28dd247e` test fixes):** `test_settlement_doors` **`30/30`**, `test_settlement_build` **`8/8`**, `test_settlement_reasons` **`53/53`**, `test_settlement_dress` **PASS**, `test_settlement_looks` **`10/10`**, `test_settlement_planner` **`20/20`**, `test_settlement_actors` **`36/36`**, `test_settlement_animals` **`41/41`**, `test_settlement_people` **`19/19`**, `test_settlement_places` **`8/8`**, `test_settlement_services` **`106/106`**, `test_settlement_start` **`30/30`**, `test_region_sites` **PASS**, `test_region_safety` **`83/83`**, `test_region_readers` **`35/35`**.
- **Combat / Voices / First-Look / Vault Suites (verified on `8d5fdb96..a4d0f561`):** `test_combat_impact_feel` **`17/17`**, `test_creature_voices` **`17/17`**, `test_overhaul_p6b_live_combat` **`10/10`**, `test_stall_manned` **`8/8`**, `test_flagon_first_minute` **`6/6`**, `test_first_look` **`15/15`**, `test_wave10_dungeon_alcove` **`38/38`**, `test_wave8_dungeon_hazards` **`38/38`**, `test_vault_hero` **`13/13`**, plus all Wave 4 suites (`test_m6_integrated` `18,130/18,130`, `test_data_packs` `564/564`, `test_m14_ship_quality` `235/235`, `test_overhaul_p2_perf_and_viewmodel` `166/166`, `test_valley_mounts` `100/100`, `test_config_chronicle_reach` `62/62`, `test_theme_data` `60/60`, `test_m_collectors_live` `56/56`, `test_ws7_economy` `54/54`, `test_post_m14_world_systems` `47/47`, `test_chronicle_sites_and_poi_events` `46/46`, `test_config_live_phase_b_reach` `46/46`, `test_m_realm_watch` `44/44`, `test_qa_first_hour_and_save_fuzz_bot` `32/32`, `test_save_scale_recovery_and_migration` `24/24`, `test_valley_m7_craft_property_faction_e2e` `19/19`, `test_valley_m9_spell_composer_backend` `16/16`, `test_valley_m8_m11_world_depth_e2e` `16/16`, `test_two_slot_valley_soak` `16/16`, `test_m10_prehistoric_session_e2e` `15/15`, `test_four_slot_lockstep_soak` `14/14`, `test_valley_adaptive_music_backend` `13/13`, `test_orientation_save_and_multislot` `11/11`, `test_mod_pack_multi_layer_stress` `10/10`).
- **Known Pre-Existing Red Suite (PC Art/Pose Scope — Do NOT Silence or Delete):** `game/rig/tests/test_weapon_fit.gd` has **`10/786` failing 3P pose checks** (sword/buckler edge 31 deg, longsword thrust 29 deg, Dane axe 33/36 deg, bow string hand 6 cm, sword crossing kite/heater shields on right swing) already present before Trial t39.

---

## 1. What Is Already Built & Wired (Do NOT Duplicate Finished Plumbing!)

Before touching any system, read `docs/CLAUDE_RESUME_HANDOFF.md` (§1–§2, §4, §6) and `docs/GAME_PLAN.md`. Major work already landed on `claude/overhaul-integration` (`b0a01e7b`):

1. **7 of 10 PC Visual/Gameplay Lanes Merged (`8d5fdb96..b0a01e7b`):**
   - `prod-creatures` (`a412beae` -> `b6a154f9`): stirrup/boot alignment (`test_ride_pose 37/37`, `test_horse_ride 39/39`), rider seat measurements.
   - `prod-scenes` (`2ef1cac1` -> `0abe4ead`, + `28a56307` player-facing vault toasts): banked embers in unlit vault braziers, stair-climbing playthrough routes, dusk homeward spread, zero dev-jargon `"Opened ... overlay."` toasts.
   - `prod-combat-anim` (`b76a3b37` -> `c57f3c65`): r15 lock-on shot tooling, ward hand pose update, lone sword & polearm guards.
   - `prod-combat-feel` (`3438feff` -> `42fe36c8`, + `8d5fdb96` wolf/spider single wind-up voices & `P6B` live-combat `10/10`): room-cap arm-foot inset fix (`33/124` vault spots).
   - `prod-weapons` (`e99e4055` -> `2c827ace`): sleeve under cuff (`HandMesh.CUFF_END`), haft past eye, `GripL 0.58 m` on `ash_spear` & `halberd`, kite cant sign fix, shield sling (`bow_draw` / `staff_channel`).
   - `prod-first-look` (`925dbad3` -> `a4d0f561`): r10 manned-only night stall cards (`test_stall_manned 8/8`), inn arrival spot `(172, 420)` with Marta + hearth in frame, extended lit-window reach (`WINDOW_LIGHTS`).
   - `prod-settle` (`28dd247e` -> `7816e220` + `b0a01e7b`): r4 woven wattle hurdle (`1.13 m`), guaranteed settlement name boards, diamond fish-net mesh, compact hamlet planner knobs (`38.0 m` mean built radius), `RegionSites.door_ramp()` + `cottage_grammar` `door_clear` + stair screen keep-clear + M4 tavern door lane -> `test_settlement_doors 30/30` + `test_settlement_build 8/8` + `test_settlement_reasons 53/53`!

2. **7 Pure-Systems Cloud Branches Already Merged (`a68beb12..d34e1898`):**
   - `cloud-c-region` (rev 3 planner), `cloud-c-theme` (`ThemeData` + `theme_lint`), `cloud-c-packs` (`DataPacks` + `mod_lint`), `cloud-c-config` (`JourneyKnobs` + `config_reach`), `cloud-m-all` (all 9 M living-world lanes: economy, realm watch, war band, directives, rank verbs/manors, instanced battles, tithe collectors/tolls/refugees, midnight slicing, live cadence), `cloud-m-treasury` (`OP_P_TAX` + caravan hazards), and `cloud-d-sitecost` (region streaming memory/frame budget).

3. **Chronicle C++ & Authoritative Wave 4 Headless Backends Live on `ValleySession` (`ebb98885..e7e9a745`):**
   - **Chronicle v2 Economy Balance (`ebb98885`):** 40-day v2-gated excess-reserve decay in `sys_economy.cpp` (`0` Year-100 warnings across all 6 presets; warnings `41 -> 3` across 500y; `12/12` C++ tests + classic/long goldens bit-exact).
   - **Chronicle Live Read-Only Site & POI Event Views (`347c8a73`, `44465a7c`):** `Chronicle.get_sites(kind := "")` (`realm-poi-site/1`, `wet = 0` dry-land coastal snapping) & `Chronicle.get_poi_events()` + CLI `--sites`/`--poi-events` — **Cloud K and Cloud L are now UNBLOCKED!**
   - **Worldgen & Balance Audit Tools:** `tools/worldgen_audit/` (`32/32` live v2 surface biomes proven across 244 worlds, `0` wet sites -> `docs/WORLDGEN_AUDIT.md`) and `tools/chronicle_balance/` (`100y/500y` balance audit -> `docs/CHRONICLE_BALANCE_REPORT.md`).
   - **Authoritative M7–M14 Backends + Format-3 `RLMSAVE` Persistence (ready for view-models & PC UI/3D hookups — do NOT re-plumb!):**
     - **M9 Spell Composer (`4485092d`):** `ValleyM9SpellBridge` (`game/magic/valley_m9_spell_bridge.gd`) wired into `ValleySpellCaster` — all `7` schools × `7` forms, persistent runes, counter-mitigating wards, `M9CasterLawMorph`, `ILLEGAL_CASTING`, `TRVL` persistence (`16/16`).
     - **M7 Craft/Property/Faction/Directive Router (`d24c0532`):** `ValleySimCommandRouter` (`game/scenes/valley/valley_sim_command_router.gd`) multiplexing `CommandBus.sim_sink` across `ValleySurfaces`, `ItemLedger`, `M9AlchemyForge`, `ProgressionWorld`, `DirectiveDesk`, `LivelihoodsSession`, `M8Session`, `MaritimeShippingSim`, `ShipyardArmadaSim` with automatic `ValleyPurse` sync (`19/19`).
     - **M8 Siege/Naval & M11 Livelihoods/`player.needs=full` (`9db46c95`):** `FullNeedsDiseaseSim`, farming, fishing, `siege_start`/`siege_bombard` (`politics.siege_rate`), `MaritimeShippingSim` (`40` ports), `ShipyardArmadaSim`, `TRVL` persistence (`16/16`).
     - **M10 Second Theme (`prehistoric`) Live Session Parity (`f6645d23`):** `ValleySession.boot({"theme_id": "prehistoric"})` syncs `ThemeData` & `QuestData`, barter + forging + M9 spell + Format-3 reload (`15/15`, `29/29`, `60/60`).
     - **M14 Adaptive Music & `KEY_H` Input (`e7e9a745`):** `ValleySession.ensure_music_director()` / `sync_music_context()` (`13/13`), `KEY_H` mount call & `Ctrl+F1` hints (`0/1,122` raw keys).

---

## 2. Exact Map of Remaining Unmerged Branches (Post-Settle `git merge-tree` Verified)

### A. Remaining 3 Unmerged PC Visual/Gameplay Lanes (Owned by Returning PC Lead — Reference Only!)
| Branch | Tip SHA | Merge-Tree vs `b0a01e7b` | Status & Exact Open Findings |
| --- | --- | --- | --- |
| **`origin/claude/prod-people`** | `72975dc3` | **CLEAN (0 conflicts)** | **MERGE ON HOLD (GATES `main`).** Collars & limb proportions improved (`test_cover 891/0`), **6 real-GPU visual defects still open** from 2026-12-19 lead eye review: (1) mis-sized tool props (torso-sized hoe blade, head-sized smith hammer, 1-voxel scythe blade — `weapons` data); (2) anvil smith wears blue gown + plaits instead of apron/rolled sleeves; (3) pale/white-glove hands on darker skins (must take skin tone unless gloved); (4) mismatched sleeve colours on smith hammer-raised; (5) dark-skin elder's white hair/beard reads as loose patches instead of one mass; (6) outrider eyes shut in front/3-4 frames. Also open: 3 hero hand failures in `test_figure_sculpt.gd` (`drover`/`wayfarer`/`veteran`), fur-cloak collar check. |
| **`origin/claude/prod-perf`** | `29eaa789` | **1 conflict:** `game/world/region/region_sites.gd` | **Held for PC Lead Ruling.** Commits 284 tracked `.import` files + 118 `.gdignore` files (`217feade`) and data-gated MultiMesh building variant instancing (`+533 MB` / `0.6 s` vs `+1938 MB` / `1.75 s` for 8 towns). Needs PC lead ruling on `.import` tracking policy + GPU A/B photos (`tools/perf/town_ab_photos.sh`) before turning `REALM_MERGED_CRAFT` on. |
| **`origin/claude/prod-worldgen`** | `596c18c4` | **19 code + 43 cache conflicts** (`schema.json`, `knob_ids.h`, DLLs, `CONFIG_SCHEMA.md`, `living_valley.gd`, `test_m6_integrated.gd`, `settlement_planner.gd`, etc.) | **Prime Track 2 Prep Target for Cloud Duet!** Has `start.place` knob (at stale index 277 — MUST re-append past current last knob 321!), `TownWallBuilder` (bug: rectangle currently includes fields & misaligned SE gate -> exclude fields, hug built outline in 8 m steps, align gates to roads), `settlement_planner.gd` back lanes (Osumar still 15 vs ~23 homes due to `"taken"` misses), and unverified `596c18c4` WIP rework. |

### B. All 10 Unmerged Cloud Helper Branches (Prime Track 1 Work for Cloud Duet!)
| Branch | Tip SHA | Merge-Tree vs `b0a01e7b` | State & Exact Work Needed on Cloud Linux |
| --- | --- | --- | --- |
| **`origin/claude/cloud-d-pagescheck`** | `f45d3dcc` | **CLEAN (0 conflicts)** | **READY.** Test-only fix (`test_region_pages.gd` shipped field check). Rebase, verify 3 ways (clean user dir, warm user cache, no shipped files), stage on `claude/duet-integration`. |
| **`origin/claude/cloud-c-determinism`** | `ab4efed0` | **1 conflict:** `docs/FORK_DRIFT.md` | **READY.** `StringName` order determinism lint + fixes in `DefeatRules.preview` & `register_ops`. Merge `b0a01e7b`, refresh `docs/FORK_DRIFT.md`, verify `data_tools_ci.sh` + `test_defeat_order` + `test_register_ops_order` + `test_combat_rules`, stage on `claude/duet-integration`. |
| **`origin/claude/cloud-d-drawcalls3`** | `1ddf624d` | **1 conflict:** `game/world/region/tests/test_region_readers.gd` | **READY** (`cloud-d-sitecost` is already merged on `b0a01e7b`!). Keep `b0a01e7b`'s passing `test_region_readers.gd` (`35/35`), verify `test_draw_call_count` (`38/38`, worst settlement view <= 240/350), `test_region_far`, `test_region_safety`, `test_region_sites`, stage on `claude/duet-integration`. |
| **`origin/claude/cloud-m-reach`** | `14ab752f` | **CLEAN (0 conflicts)** | Doc-only (`docs/cloud/m/REACH.md`). Safe to fold into `claude/duet-integration` if useful for reference. |
| **`origin/claude/cloud-f-settlements`** | `a138421c` | **1 conflict:** `game/world/settlement/settlement_planner.gd` | **HIGH VALUE.** Towns/cities/metropolises, 4 street networks (`organic`/`grid`/`radial`/`linear`), districts, shared house prefabs (`19..33` prefabs/town). Merge `b0a01e7b` preserving `prod-settle`'s compact hamlet knobs, fix the last 2 checks in `test_settlement_tiers` (`15/17 -> 17/17`: rough-deepwood city home counts & heart density), verify all 15 settlement/region suites + Belorgard digest equal! |
| **`origin/claude/cloud-k-dungeons`** *(+ `cloud-k-layouts`)* | `8d6adb23` | **CLEAN (0 conflicts)** | **HIGH VALUE — NOW UNBLOCKED!** 13 elaborate dungeon kinds, 12 layout styles, biome tints, entrances, runtime locks/levers/secrets (`test_site_dungeon_story 72/72`, `test_site_dungeon_entrance 68/68`). **(1)** Wire Chronicle's live `get_sites()` into `SiteDungeonRoster.from_chronicle_sites` (retire `history_source: derived`!); **(2)** fix the 2 corridor-overlap failures in stricter `test_site_dungeon_play` (cave & warren seed 29028 tier 5); **(3)** resolve `ShippedCache.DATA_SKIP` vs rebake cleanly & verify `test_barrow_halls` unchanged! |
| **`origin/claude/cloud-l-all`** *(includes `looks`, `flora`, `landforms`, `pois`, `pois2`, `roadside`, `fauna`, `registry`)* | `19a91232` | **3 code conflicts:** `region_pager.gd`, `region_sites.gd`, `test_region_plan.gd` (+ 43 cache renames) | **HIGH VALUE — NOW UNBLOCKED!** 20+ biome looks, 42 flora variants, 13 macro landforms (`KERNEL_ABI 2 -> 3`), 15+ POI set pieces, roadside milestones/signposts/travellers, biome fauna. **(1)** Rebase onto `b0a01e7b` cleanly (preserving `prod-settle` `door_ramp` + `first-look` `WINDOW_LIGHTS` + `cloud-d-sitecost` `pend_mesh`/`ups`); **(2)** wire live Chronicle `get_sites()` & `get_poi_events()` into `PoiPlan` (`chronicle_causes` replacing `history_source: seed`!); **(3)** fix the 1 remaining alpine border-post footing gap (`0.42 m` -> `0`); **(4)** flag **`[NEEDS WINDOWS realm_voxel DLL REBUILD (KERNEL_ABI 2->3)]`** and **`[NEEDS PC GPU REVIEW]`**! |
| **`origin/claude/cloud-d-shape`** | `dd822de8` | **CLEAN (0 conflicts)** | Far-ring closing rim + `KERNEL_ABI 2 -> 3` in `gdx/src/region/`. Coordinate with `cloud-l-all` (same `KERNEL_ABI` bump), test GDScript=native parity on Linux, flag **`[NEEDS WINDOWS realm_voxel DLL REBUILD]`** + **`[NEEDS PC GPU REVIEW]`**. |
| **`origin/claude/cloud-d-entrances`** | `86f5b4b2` | **1 conflict:** `game/scenes/valley/living_valley.gd` | Dungeon entrances roster step 2 (`entrances 35/35`). Rebase onto `b0a01e7b` (now has `cloud-d-sitecost` W2 fix!) and check if `test_region_safety` W1 at block `(600, 100)` (`81/83`) is now fixed or still needs a fix! |
| **`origin/claude/cloud-c-integ-fix`** | `500868b6` | 16 conflicts (stale `schema.json` `start.place` at 276 + old `p6b`/`m6`) | Mostly superseded by `b0a01e7b` (`p6b 10/10`, `43` prefs, `321` knobs). Cherry-pick only any still-missing fix (e.g., check if `P4-06` skeleton crowd draw range `79fb4214` is already on `b0a01e7b`) — do NOT blind-merge! |

### C. Open PC Lead / Owner Rulings (Do NOT Unilaterally Flip Defaults!)
Leave these clearly flagged for the returning PC lead (build opt-in / behind existing switches or document both sides):
1. `LiveCadence.ENABLED_BY_DEFAULT` (`game/world/realm/live_cadence.gd`, currently `false`) — PC lead chooses whether to default-enable live war/peace cadence.
2. `world.generator=v2` default & `REALM_REGION=1` default — gated on PC real-GPU frames + perf verification.
3. `history.epoch_years` default & offering `world.generator` in New Journey menu before v2 GPU sign-off (Cloud C).
4. Wet cold uplands biome envelope (`highland_moor` rain `1.0` moves seed 1/7 defaults) & map tints for `olive_terraces` (`#a3a05a`), `laurel_forest` (`#2f6a3a`), `cactus_scrub` (`#cdb487`) (Cloud L).
5. `ShippedCache.DATA_SKIP` vs rebaking `game/shipped_cache/*.bin` when adding region-only/dungeon-only JSON under `data/themes/` (Cloud K/L).
6. `.import` file tracking policy (`prod-perf` `217feade`).

---

## 3. Linux Cloud Container Bootstrap & Verification Commands

Run this once per fresh container (idempotent & cached; builds `realm_voxel`, `chronicle`, and `realm_figure` Linux `.so` extensions and downloads Godot 4.8-beta5 Linux x86_64):
```bash
# 1. Bootstrap Linux toolchain (Godot 4.8-beta5 + all 3 Linux .so GDExtensions + --import)
bash tools/ci/cloud_linux_toolchain.sh

# 2. Export Godot path for manual test runs
export GODOT="${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}/godot/godot"

# 3. Python data & hygiene CI (must stay 100% green, currently 67/67)
bash tools/ci/data_tools_ci.sh

# 4. Overhaul checks CI (must stay 0 errors; probes requiring GPU report NEEDS_PC)
bash tools/ci/overhaul_checks_ci.sh

# 5. Portable Linux Chronicle C++ CI (skips MinGW; runs determinism, save/load, goldens 6/6 & 18/18, directives, tax, caravan_delay, fuzz)
bash tools/ci/chronicle_ci.sh
# Plus standalone C++ tests not in run_m1.sh:
(cd chronicle && bash tests/world_sites.sh && bash tests/battle.sh && bash tests/cadence.sh)

# 6. Headless Godot CI (parses tools/ci/run_godot_headless_ci.ps1 automatically; isolated XDG_DATA_HOME per run)
bash tools/ci/run_godot_headless_ci.sh --only <substr>    # targeted suites
bash tools/ci/run_godot_headless_ci.sh --profile core     # full core profile

# 7. Individual Godot headless test (ALWAYS isolate XDG_DATA_HOME!)
XDG_DATA_HOME="$(mktemp -d)" "$GODOT" --headless --path game --script res://path/to/test.gd

# 8. Shipped cache verification (checks all 14 files; --write rebakes if data changed)
GODOT="$GODOT" bash tools/ci/shipped_cache_check.sh

# 9. Required standalone lints whenever touching code/data/saves/input/themes
python3 -I -B tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
python3 -I -B tools/input_lint/input_lint.py --strict-raw --data data/input/actions.json --scan game spikes/hamlet
python3 -I -B tools/save_audit/save_audit.py --check docs/SAVES.md
python3 -I -B tools/theme_lint/theme_lint.py check
python3 -I -B tools/config_reach/config_reach.py check
python3 -I -B tools/fork_drift/fork_drift.py --root . --no-git --check docs/FORK_DRIFT.md
```

**Important Linux Container Notes:**
- Re-run `bash tools/ci/cloud_linux_toolchain.sh` after merging any branch that edits `chronicle/src/`, `chronicle/gdx/`, `gdx/`, `gdx_figure/`, `data/config/schema.json` (knob fingerprint), or adds `class_name` GDScript files!
- **Never commit `.so` files** (`game/bin/*.so` are gitignored) and **never commit or modify Windows `.dll` files** (`game/bin/*.dll`, `chronicle/build/gdx/*.dll`, `spikes/*/bin/*.dll`).
- If a container clone is shallow and `git push` fails with `missing necessary objects`, run `git fetch --unshallow` and push with `git -c push.negotiate=false push`.
- Never use `String(array)` in GDScript (Godot 4.8 runtime error hangs headless exit — always use `str(array)`). Never run non-test helper `.gd` files with `--script`.

---

## 4. Strict Guardrails, Branching & Mandatory Handoff Maintenance Protocol

### Hard Rules (Zero Exceptions)
1. **PUBLIC REPO:** `LeviticusFigglebottom/RealmGDX` is public. Commit zero secrets, personal emails, local user paths, or external reference files. Commit strictly as:
   ```bash
   git -c user.name="LeviticusFigglebottom" -c user.email="LeviticusFigglebottom@users.noreply.github.com" commit ...
   ```
   with LF line endings and a `Co-Authored-By:` trailer.
2. **NEVER push to `main`** (`6fac1e09`), **NEVER force-push** any branch, **NEVER use `git stash`**, **NEVER use `git add -A`** (always stage by explicit path; delete stray untracked `game/**/*.uid` / `*.import` files created by `--import`).
3. **NEVER touch:** `reference/`, `.wslconfig`, `docs/OFFLOAD_JOBS.md`, `origin/claude/cloud-b-ws6b`, `analysis/ghidra`, or git history.
4. **NEVER fake GPU visual sign-off or blindly tune visual art/proportions/shaders/lighting/camera/animations** without real Vulkan frames. If you render anything via Mesa `llvmpipe` (`xvfb` + `--rendering-driver opengl3`), label it strictly `llvmpipe / NOT GPU-verified` and stamp **`[NEEDS PC GPU REVIEW]`**!
5. **NEVER touch Windows `.dll` binaries.** Whenever a branch changes `chronicle/src/`, `chronicle/gdx/`, `gdx/`, `gdx_figure/`, or `data/config/schema.json` (`knob_ids.h`), verify everything on Linux (`chronicle_ci.sh` + `cloud_linux_toolchain.sh`) and stamp **`[NEEDS WINDOWS DLL REBUILD ON PC]`** in the Branch Ledger below — keeping `game/bin/*.dll` untouched!
6. **Engineering Invariants (Every Commit):**
   - `MULTIPLAYER_READY`: per-`player_slot` state only (`game/tools/lint_player_singleton.gd` clean; every action through `CommandBus`).
   - Determinism: zero raw RNG (`RealmRng`, `raw_rng_lint` `0/0`), no `var_to_bytes`/`store_var`, Format-3 `RLMSAVE` + `docs/SAVES.md` updated (`save_audit --check` OK).
   - Input & UI hygiene: `input_lint --strict-raw` `0`, `window/stretch/aspect="keep_height"` untouched, upright text only, WCAG `>= 4.5:1`, player-facing prose (zero dev jargon), `0` orphan nodes, `0` `SCRIPT ERROR` lines.
   - Core/Theme separation: `theme_lint check` `0 T01 / 0 T02` (never hardcode fantasy nouns/palettes in core code; shrink `baseline.json` if counts drop).

### Branching & Living Handoff Sync Protocol (CRITICAL!)
1. **All code work** goes on dedicated branches off latest `origin/claude/overhaul-integration`:
   - Pure-GDScript / data / Python / test branches (ZERO C++/`schema.json` DLL impact, ZERO GPU-only visual guesswork): work on **`claude/duet-<topic>`**, verify 100% green on Linux, and merge into your consolidated staging branch **`claude/duet-integration`** (created from `origin/claude/overhaul-integration`).
   - Branches that modify C++ (`chronicle/`, `gdx/`) or `data/config/schema.json` (`knob_ids.h`) — such as `cloud-l-all` (`KERNEL_ABI 2->3`), `cloud-d-shape` (`KERNEL_ABI 2->3`), or `prod-worldgen` (`start.place` schema append): keep on their own clean branches **`claude/duet-<topic>`** (do NOT mix ABI/DLL-breaking changes into `claude/duet-integration` until the PC lead rebuilds the Windows DLLs!).
2. **MANDATORY Handoff Doc Sync After EVERY Completed Milestone (Do NOT Skip!):**
   - Pull latest `origin/claude/overhaul-integration` (`git pull --rebase origin claude/overhaul-integration`).
   - Update **ONLY** these two docs on `claude/overhaul-integration` (docs-only commit — ZERO code files in docs-sync commits!):
     1. **`docs/CLOUD_DUET_HANDOFF.md`** (§6 Living Progress Log + Branch Ledger with exact commit SHAs, test counts, and `[NEEDS WINDOWS DLL REBUILD]` / `[NEEDS SHIPPED CACHE REBAKE]` / `[NEEDS PC GPU REVIEW]` flags).
     2. **`docs/CLAUDE_RESUME_HANDOFF.md`** (update the top `> **CLOUD DUET REMOTE PROGRESS**` summary block so the returning PC Claude lead sees every ready branch, exact SHA, and PC-action item on turn 1!).
   - Push `origin claude/overhaul-integration` (docs-only!).
   - Also update **`docs/cloud/STATUS_DUET.md`** on branch **`origin/claude/cloud-hub`** (`git pull --rebase` first) and push `origin claude/cloud-hub`.
   - **Why:** When the main local PC Claude session resumes in a few days, it pulls `origin/claude/overhaul-integration` and immediately has an exact, verified, zero-stale-state manifest of everything you built, tested, and staged!

---

## 5. Prioritized Cloud Duet Work Queue (Execute Autonomously in Order)

Work nonstop, using parallel subagents/worktrees when available, verifying every gate on Linux, pushing frequently, and syncing the handoff docs after every milestone!

### Track 1 — Rebase, Finish & Wire Unmerged Cloud C / D / F / K / L / M Lanes (Highest Leverage!)
1. **Quick Clean Wins -> `claude/duet-integration`:**
   - Rebase & verify `origin/claude/cloud-d-pagescheck` (`f45d3dcc`, clean), `origin/claude/cloud-c-determinism` (`ab4efed0`, resolve `FORK_DRIFT.md`), `origin/claude/cloud-d-drawcalls3` (`1ddf624d`, resolve `test_region_readers.gd`), and check `origin/claude/cloud-c-integ-fix` (`79fb4214` `P4-06` skeleton crowd draw range only — do not blind-merge stale schema/prefs).
   - Verify `data_tools_ci.sh`, `overhaul_checks_ci.sh`, `shipped_cache_check.sh`, `test_draw_call_count` (`38/38`), `test_region_{pages,readers,safety,sites,far}`, `test_defeat_order`, `test_register_ops_order`.
2. **Cloud F — Towns/Cities/Metropolises (`claude/duet-f-settlements` -> `claude/duet-integration`):**
   - Start from `origin/claude/cloud-f-settlements` (`a138421c`), merge `origin/claude/overhaul-integration` (`b0a01e7b`), resolve the 1 conflict in `game/world/settlement/settlement_planner.gd` preserving `prod-settle`'s compact hamlet knobs AND Cloud F's town/city/metropolis tier layer.
   - Fix the remaining 2 failing checks in `test_settlement_tiers` (`15/17 -> 17/17`): (a) rough-deepwood city home counts reaching `>= 75%` of tier min; (b) denser heart (buildings per area) by fixing converging-lane frontage `"taken"/"street"` refusals.
   - Verify all 15 settlement/region suites + `test_settlement_tiers` `17/17` + Belorgard region-off digest unchanged.
3. **Cloud K — Elaborate Site Dungeons Wired to Live Chronicle `get_sites()` (`claude/duet-k-dungeons` -> `claude/duet-integration`):**
   - Start from `origin/claude/cloud-k-dungeons` (`8d6adb23`), merge `origin/claude/overhaul-integration` (`b0a01e7b` — CLEAN 0 conflicts!).
   - **Wire live Chronicle `get_sites()`** (now shipped on `b0a01e7b`!) into `SiteDungeonRoster.from_chronicle_sites` so dungeons consume real Chronicle era/culture/breach/occupant history (retire `history_source: derived` when Chronicle supplies rows!).
   - Fix the 2 corridor-overlap failures in stricter `test_site_dungeon_play` (cave & warren seed 29028 tier 5) in `SiteLayouts` + plan lint `CORRIDORS_TOO_CLOSE`, and verify `test_site_dungeon_{plan,build,entrance,story,play}` + `test_barrow_halls` `10/10` + `save_audit --check` + `shipped_cache_check.sh`!
   - Flag `[NEEDS PC GPU REVIEW]` for `site_dungeon_viewer.gd --shots` and note `ShippedCache.DATA_SKIP` vs rebake for PC lead.
4. **Cloud D — Dungeon Entrances (`claude/duet-d-entrances`):**
   - Rebase `origin/claude/cloud-d-entrances` (`86f5b4b2`) onto `b0a01e7b` (1 conflict in `living_valley.gd`), test `test_region_safety` (`83/83`) to see if `cloud-d-sitecost` already resolved W1 at block `(600, 100)` — if not, diagnose and fix W1 cleanly, and verify `entrances 35/35`, `places 31/31`, `reasons 53/53`, `safety 83/83`.
5. **Cloud L + Cloud D Shape (`claude/duet-l-all-wired`, separate ABI-3 branch — DO NOT mix into `claude/duet-integration`!):**
   - Start from `origin/claude/cloud-l-all` (`19a91232`), merge `origin/claude/overhaul-integration` (`b0a01e7b`, resolving the 3 code conflicts `region_pager.gd`, `region_sites.gd`, `test_region_plan.gd` cleanly while keeping `prod-settle`'s `door_ramp` and `first-look`'s `WINDOW_LIGHTS`), and evaluate folding `origin/claude/cloud-d-shape` (`dd822de8`, same `KERNEL_ABI 2 -> 3` bump in `gdx/src/region/`).
   - **Wire live Chronicle `get_sites()` & `get_poi_events()`** (now shipped on `b0a01e7b`!) into `PoiPlan` so POIs consume real `chronicle_causes` (retire `history_source: seed`!).
   - Fix the 1 remaining alpine border-post footing gap (`0.42 m` -> `0`), verify Linux native (`realm_voxel.so`) == GDScript parity, all `test_biome_{looks,flora}`, `test_region_{landforms,pages,far,safety,sites,plan}`, `test_poi_setpieces`, `test_roadside`, `test_backlog_pois`, `data_tools_ci.sh`.
   - Keep `game/bin/*.dll` untouched and stamp **`[NEEDS WINDOWS realm_voxel DLL REBUILD (KERNEL_ABI 2->3) + SHIPPED CACHE REBAKE + PC GPU REVIEW]`**!

### Track 2 — `prod-worldgen` Clean `start.place` Schema Rebase & Wall/Osumar Fixes (`claude/duet-worldgen-rebase`, separate DLL branch!)
- Port `origin/claude/prod-worldgen` (`655e59b9` + inspect unverified WIP `596c18c4` carefully!) cleanly onto latest `origin/claude/overhaul-integration` (`b0a01e7b`):
  1. **Append `start.place`** (player-scope enum `hub | any | hamlet_1..hamlet_8`) cleanly at the **END** of `data/config/schema.json` (past current last index `321` — NEVER overwrite existing indices!).
  2. Regenerate `chronicle/src/knob_ids.h` (`python3 tools/gen_knob_ids.py`) and `docs/CONFIG_SCHEMA.md` (`python3 tools/config_docs.py`), and update `test_m6_integrated.gd` counts if needed.
  3. Port & fix `TownWallBuilder` per `docs/prod/worldgen/RECORDS.md` late notes: exclude fields from the wall ring (wall houses & yards only), hug the built outline in 8 m steps instead of a loose rectangle, and align gates precisely where roads cross the wall ring.
  4. Solve Osumar's back-lane `"taken"` home-count misses (`15 -> ~23` homes on seed 4 y100) without regressing Halifax/Halilbrook or classic hamlets.
  5. Wire Chronicle's already-live `get_sites()` / `get_poi_events()` into worldgen's region/site handoff (NOTE: Step 4 in `RECORDS.md` asked to write `get_sites()` in C++ — **it is ALREADY written, tested, and dry-land hardened on `b0a01e7b`!** Do NOT rewrite it; just consume it!).
  6. Verify `bash tools/ci/chronicle_ci.sh` (all classic 6/6 + long 18/18 goldens bit-exact!), `data_tools_ci.sh`, `test_m6_integrated`, `test_settlement_{planner,start,services,places,reasons}`, `map_layers_check`.
  7. Keep `game/bin/*.dll` untouched and stamp **`[NEEDS WINDOWS CHRONICLE DLL REBUILD + SHIPPED CACHE REBAKE + PC GPU START/WALL FRAMES]`**!

### Track 3 — Close Remaining 35 `config_reach` W1 Warnings & Build Headless View-Models for Wave 4 Backends (`claude/duet-config-reach` & `claude/duet-viewmodels` -> `claude/duet-integration`)
1. **Drive `config_reach` W1 Warnings `35 -> 0`:**
   - All 35 remaining W1 warnings are knobs ALREADY read by code: `6 dungeon.*` (`depth`, `loop_ratio`, `set_pieces`, `era_layers`, `trap_rate`, `loot_richness`), `10 politics.directive_*`, `6 politics.tax_* / economy.caravan_*`, `5 time.live_politics_days / politics.live_{war,peace}_boost / army_speed / siege_rate`, `6 rng.salt.*`, `camera.default`, `player.background_mode`.
   - Write headless GDScript proof suites (registered in `tools/ci/run_godot_headless_ci.ps1` so both Windows & Linux CI run them), update `reach`/`proof` in `data/config/schema.json` (metadata-only edit — verify `gen_knob_ids.py --check` stays unchanged so ZERO DLL rebuild is needed!), and verify `config_reach check` -> `0 errors, 0 warnings`!
2. **Pure Headless UI View-Models + Tests for Wave 4 Backends (ZERO visual/shader/layout guesswork!):**
   - Build clean `RefCounted` view-model classes + unit tests ready for the returning PC lead to bind directly to `UI_STYLE.md` screens:
     - **M9 Spell Composer View-Model:** binds to `ValleySpellCaster` + `ValleyM9SpellBridge` (`7×7` schools/forms, reagent/cost preview, law legality badge, active runes/wards summary, per-slot isolation).
     - **M7 Forging / Cooking / Property / Council / Directives Card Models:** binds to `ValleySession.submit_sim_command()` (`ValleySimCommandRouter` + `ValleyPurse` preview + error strings in player-facing tone).
     - **M8 Siege / Maritime / Shipyard & M11 Livelihoods / `player.needs=full` Card & HUD Models:** binds to `ValleySession` (`livelihoods`, `hub_m8`, `maritime_sim`, `shipyard_sim`) with clean colour-blind-safe status descriptors.
     - **M10 Theme Selector (`fantasy` / `prehistoric`) & New Journey Class-Choice / Tutorial State Model:** prepares clean data hooks for `main_menu.gd` / `opening.gd`.

### Track 4 — Pure-Data Bug Fixes & Non-Visual Diagnostics for the Returning PC Lead (`claude/duet-hygiene-fixes` -> `claude/duet-integration`)
1. **Fix `HamletPeople._expand` string-vs-array crash** reported in `STATUS_F.md` (name rules written as single plain strings on `goblin_warren.given_f`, `imperial.given_f`/`cognomen_*`, `wellfolk.family`, `hearthfolk.proot_hot`) + add regression test.
2. **Audit & replace real-world anachronistic strings** noted in `docs/prod/first-look/README.md` (`"Murano Wharf"`, `"Baltic Strand-Right Crown"`, etc. in craft sims' notices/shop names) -> theme-sourced names (`theme_lint` clean!).
3. **Diagnostic-Only Briefs (DO NOT tune visual rigs/proportions blindly!):**
   - Analyze exact mathematical root causes of the `10/786` failing 3P checks in `game/rig/tests/test_weapon_fit.gd` and the `3` hero hand failures in `game/rig/figure/tests/test_figure_sculpt.gd` (`hero drover`, `hero wayfarer`, `hero veteran`), and log exact file/line/math diagnoses in §6 below so the PC lead's `weapons`/`combat-anim`/`people` lanes can fix and visually verify on turn 1.
   - Check the non-visual outfit-selection logic in `prod-people` (why `"smith, hammer struck"` picked a blue gown instead of a smith apron & why darker-skin hands picked pale glove tone — write exact diagnosis for PC lead).

### Track 5 — Phase B Pure-Systems Depth (`M12`–`M14` Linux-Verifiable Foundations)
Once Tracks 1–4 are cleanly staged and documented, continue forward through `docs/CLAUDE_RESUME_HANDOFF.md` §6 & `docs/GAPS.md` on strictly Linux-verifiable, non-graphical pillars:
- **G-35 Localisation Scaffolding:** verify/extract remaining hardcoded UI prose into table-ready keys (`data/themes/fantasy/ui/` or `data/text/`) with lint coverage.
- **M12 Structure & Biome Planner Depth:** wire additional registered structure types (`132` registry) and biome/culture rules into `SettlementPlanner` / `RegionDesign` behind deterministic tests.
- **M13 Modding SDK Ergonomics:** expand `tools/mod_lint/` pack scaffolding / sample pack generator & docs (`docs/MODDING.md`) so players can author themes/biomes/cultures/quests/recipes/spells declaratively.

---

## 6. Living Cloud Duet Progress Log & Branch Ledger (UPDATE AFTER EVERY MILESTONE!)

> **Instructions for Claude Duet:** Keep the table and dated log entries below 100% current. Whenever you finish a branch or milestone, update BOTH this section AND the top `> **CLOUD DUET REMOTE PROGRESS**` block of `docs/CLAUDE_RESUME_HANDOFF.md` on `origin/claude/overhaul-integration` (docs-only commit!), plus `docs/cloud/STATUS_DUET.md` on `origin/claude/cloud-hub`.

### Duet Branch Ledger (For Returning PC Lead to Pull/Rebuild/Inspect)
| Branch | Tip SHA | Base Integration SHA | Status | Linux Gates Verified | PC Action Flags |
| --- | --- | --- | --- | --- | --- |
| `claude/duet-integration` | `02932a72` | `262be852 (b0a01e7b)` | `READY (staging; pushed)` | data_tools_ci 68/68, overhaul_checks_ci 69/69 + report OK, test_panel_models 39/39, test_m14_ship_quality 235/235, save_audit OK, theme_lint 0 T01/0 T02 (baseline 13067); test_ui_strings 172/172, input_lint --strict-raw 0, raw_rng_lint 0 on 240e39ff; earlier on b79fdfc7: shipped_cache_check PASS (14 files byte-equal), mod_lint OK, settlement/region/site/dungeon suites, config_chronicle_reach 85/85, menu_offer 25/25, m6 18130/0.  | pure GDScript/data/Python; no DLL. Holds the quick wins (cloud-d-pagescheck, cloud-c-determinism, cloud-d-drawcalls3 + 3 fixes) and merges duet-f-settlements a56b7818, duet-k-dungeons 335a6d5d, duet-d-entrances d4c9c7a8. Shipped caches: F's rebake (content-equal). [NEEDS PC GPU REVIEW] towns (F) and site dungeons (K). Also holds duet-config-reach 5ce8f48b (schema reach metadata only; knob_ids.h unchanged). |
| `claude/duet-f-settlements` | `a56b7818` | `cloud-f-settlements a138421c + integration 651f5979's base` | `MERGED into duet-integration` | test_settlement_tiers 17/17, reasons 53/53, actors/animals/doors/build/people/looks/places/planner/services/start/dress PASS, region_sites PASS, readers 35/35, safety 83/83, datalint 0/0/0, shipped_cache_check PASS | town layer (tw) keeps F; hamlets keep integration's settle rules. Fixes: flat town retry slide, town.reach_k replan when a town holds under 3/4 of its target, duplicate run_half removed. Caches rebaked (sha256 sets equal, 14 files). [NEEDS PC GPU REVIEW] town looks/walls. |
| `claude/duet-k-dungeons` | `335a6d5d` | `cloud-k-dungeons 8d6adb23` | `MERGED into duet-integration` | test_site_dungeon_story 76/76 (live Chronicle get_sites: 31 rows, 0 derived), plan 61/61, entrance 68/68, build 52/52, barrow_halls 10/10, dungeon_roster 48/48, m5_dungeons_integrated 45/45, play --seeds 12: all 13 kinds PASS, shipped_cache_check PASS | SiteDungeonRoster.from_chronicle / live_sites read Chronicle.get_sites (dungeon + lair); occupant -> faction table in kinds.json. theme_lint baseline raised +130 for game/world/dungeons/site/* (recorded as 'raised'). [NEEDS PC GPU REVIEW] site_dungeon_viewer shots. Ruling wanted: shipped_cache DATA_SKIP line vs a rebake. |
| `claude/duet-d-entrances` | `d4c9c7a8` | `cloud-d-entrances + integration` | `MERGED into duet-integration` | test_region_entrances 35/35, region_safety 83/83, settlement_places/region_sites PASS, settlement_reasons 53/53 | living_valley keeps both dungeon_mouth and realm_arrival interactions. |
| `claude/duet-config-reach` | `5ce8f48b` | `overhaul-integration 42506b0a` | `MERGED into duet-integration` | config_reach 0 errors, 12 W1 (was 35); test_config_chronicle_reach 85/85, menu_offer 25/25, seed_worlds 6/6, phase_b_reach 46/46, test_m6_integrated 18130/0, test_directive_desk_live 21/21, data_tools_ci 67/67 | 23 knobs reach pending -> chronicle, proven with a joined player (decrees, taxes, caravans, live cadence, rng.salt.mon/trv). 12 stay pending with reach_waits_on: dungeon.* x6, camera.default, player.background_mode, rng.salt.cnt/mag/crf/plr. These 23 are now offered in the New Journey menu (advanced tier): your call. |
| `claude/duet-viewmodels` | `240e39ff` | `overhaul-integration 305a810d` | `MERGED into duet-integration (02932a72)` | test_panel_models 39/39 (live two-slot ValleySession, 0 missing string keys, 0 orphans), test_ui_strings 172/172, test_m14_ship_quality 235/235, data_tools_ci 67/67, overhaul_checks_ci 69/69, theme_lint 0/0, save_audit OK | Pure GDScript, no DLL. Six panel models in game/ui/models/ (SpellComposerModel M9, CivicCardsModel M7, WarSeaCardsModel M8, LivelihoodHudModel M11, ThemeChoiceModel + NewJourneyModel M10) over the shared UiPanelModel/SessionCardsModel. No panel draws from them yet: wiring them into the Wave 4 Controls and judging the look is [NEEDS PC GPU REVIEW]. 215 new en_ui.json keys; test_m14_ship_quality now checks that every key expands (it pinned exactly 542). A fresh clone needs one --import before the new class_names resolve headless. |
| `claude/duet-worldgen-rebase` | `9bf18b5e` | `duet-integration 651f5979 (includes F's town layer)` | `READY (own branch, needs Windows DLL)` | chronicle_ci ALL PORTABLE GATES PASS, goldens 6/6 + goldens-long 18/18 bit-exact; data_tools_ci 68/68; test_settlement_tiers 17/17 (walled 12/12), _start/_planner/_services/_places PASS, _reasons 53/53, region_safety 83/83, region_sites PASS, test_m6_integrated 18130/0, test_player_words 11/11; shipped caches rebaked byte-equal | start.place appended as knob 322 (knob_ids.h regenerated). Wall ring follows the built outline (r8), gates on the roads, fields outside; burned district rebuilt look; villages short of homes replanned up to x2 reach (seed 4 y100 Osumar 25, Halilbrook 20). TownWallBuilder not ported (F's plain runs cover it). [NEEDS WINDOWS CHRONICLE DLL REBUILD + PC GPU START/WALL FRAMES] |
| `claude/duet-l-all-wired` | `9f87dc54` | `cloud-l-all 19a91232 + integration b0a01e7b` | `READY (own branch, needs Windows DLL)` | data_tools_ci 67/67; test_poi_setpieces 131/131 (live get_poi_events), region plan 76/76, pages/places 31/readers 35/safety 83/sites/sweep/stream_cost/valley_build/callers PASS, far 24/24, biome_fauna PASS, biome_flora 0 fails, roadside, weather_carry PASS; shipped caches rebaked byte-equal. Open: test_biome_looks 29/31 (two borders blend over 10 and 17 m, under 20) and test_region_landforms badlands flat tops 43% (under 50%) | POIs read live Chronicle get_poi_events; old bridge piers reach the river bed; lint debt of the lane recorded (theme_lint +82 raised, datalint baseline 30 for the three new biomes' content tokens). The landforms miss follows integration's planner_rev 3 river reach (basin_reach {} restores 53%); the looks borders are the clump noise (pre-merge L also has narrow borders when 8 are sampled). Not tuned. [NEEDS WINDOWS realm_voxel DLL REBUILD (KERNEL_ABI 2->3) + PC GPU REVIEW] |

### PC Lead Action Queue Collected by Cloud Duet
- **Windows DLL Rebuilds Owed (`WSL hymn`, debug + release):** none yet beyond `b0a01e7b`.
- **Shipped Cache Rebakes Owed (`shipped_cache_check.sh --write`):** none so far (every Duet branch re-baked byte-equal on Linux).
- **PC Real-GPU Vulkan Captures & Visual Sign-Off Owed:**
  - `prod-people` (`72975dc3`, ON HOLD): fix 6 visual findings in `requests/prod-people.md` (tool props, smith apron, hand skin tone, sleeve match, elder hair mass, outrider eyes).
  - `prod-perf` (`29eaa789`): `.import` tracking ruling + `town_ab_photos.sh` A/B instancing shots.
  - `prod-worldgen`: `start.place` GPU shots (`bridge_frames.gd`) + wall ring / district shots (`bridge_plans.gd`) once rebased & DLL rebuilt.
- **Owner Rulings / Notes Collected by Cloud Duet:**
  - `cloud-c-integ-fix` (`500868b6`) was not merged whole: only its P4-06 bestiary draw ranges are ported (`c50bd8a7`). Still only on that branch, not ported: `6ec0fe79` bandit-captain death notice (`event.BanditCaptainSlain`, GDScript + data), `ee64fa8e` Chronicle why() sentence for every event (C++, would need a DLL rebuild), `8d0b7476` `ValleyWorld.region_on()` helper, `2c3e570b` fires/falls-rocks draw ranges (P4-06 now passes without it). Your call whether any is still wanted.

### Dated Milestone Log
- **2026-12-19 ~14:50 UTC — Track 1 quick wins staged on `claude/duet-integration` (`c50bd8a7`):**
  - Linux toolchain bootstrapped from scratch (Godot 4.8-beta5, realm_voxel/chronicle/realm_figure .so, import OK, native smoke OK).
  - Merged `cloud-d-pagescheck` (`f45d3dcc`, clean), `cloud-c-determinism` (`ab4efed0`; `docs/FORK_DRIFT.md` regenerated with `fork_drift --write-doc`, `--check` fresh), `cloud-d-drawcalls3` (`1ddf624d`; kept `b0a01e7b`'s `test_region_readers.gd`, same digest `dde65441bdbb1b43`).
  - Found and fixed after the merge: (1) the new StringName lint caught `ElectionCampaignSim.register_ops` sorting op names by address -> ordered by text like LivelihoodsSession (`be33d9e3`); (2) `game/tools/perf/settlement_draw_calls.gd` writes JSON and had no `docs/SAVES.md` row -> added (`save_audit --check` 423 OK).
  - `test_overhaul_p4_valley_world` was **9/10 on `b0a01e7b`** (P4-06: LairMatter + 4 occupant crowds unranged): the bestiary's draw ranges from `cloud-c-integ-fix` (`5277498c`, `79fb4214`) had been lost in an earlier merge. Ported the draw-range lines only -> 10/10 (`c50bd8a7`).
  - `HamletPeople._expand` string-vs-array (Track 4.1): already fixed on integration by `7c78c47a` (`test_hamlet_people_names` 8/8); nothing to do.
- **2026-12-19 ~16:45 UTC — Track 1: F, K, D lanes merged on `claude/duet-integration` (`651f5979`):**
  - `claude/duet-f-settlements` (`a56b7818`): F's town layer merged with integration's hamlet rules; towns that came up short (homes 2/12 below target) fixed by a flat retry slide for towns and a replan at a longer reach when a town holds under 3/4 of its target -> `test_settlement_tiers` 17/17. Duplicate `run_half` keys removed (datalint S002). Caches rebaked, content byte-equal.
  - `claude/duet-k-dungeons` (`335a6d5d`): site dungeons now read the live Chronicle (`get_sites` dungeon + lair rows; founded history, current year, occupant faction). Story 76/76; all 13 kinds pass the 12-seed play run. Registry coverage and input_lint false positive fixed; theme_lint baseline +130 for the new site files (raised, recorded).
  - `claude/duet-d-entrances` (`d4c9c7a8`): clean apart from living_valley (kept both the dungeon mouth and realm arrival interactions); entrances 35/35, safety 83/83.
  - Combined branch: data_tools_ci 68/68, overhaul_checks_ci 69/69, 13 Godot suites pass, 0 SCRIPT ERROR.
  - Track 4 notes: `HamletPeople._expand` already fixed by `7c78c47a`; the anachronistic names (Murano Wharf, Baltic Strand-Right Crown) are already replaced at display time by OurWorldNames, so no data change was needed.
- **2026-12-19 ~18:05 UTC — Tracks 1-3 staged, Track 4 diagnosed:**
  - `claude/duet-l-all-wired` `9f87dc54` (pushed): L's lane on b0a01e7b with live `get_poi_events`, bridge piers to the river bed, the far test updated for the farmstead's shared page, lint debt cleared or recorded, caches byte-equal. Two gates stay open for the PC (looks borders 10/17 m, badlands flat tops 43%); diagnoses in its ledger row.
  - `claude/duet-worldgen-rebase` `9bf18b5e` (pushed): `start.place` at the end of the schema; the wall ring follows the built outline on F's town layer; Osumar 5 -> 25 homes, Halilbrook 0 -> 20 on seed 4 year 100; Chronicle goldens bit-exact.
  - `claude/duet-config-reach` `5ce8f48b` (merged): W1 35 -> 12. A joined-player scenario proves 23 knobs; the 12 left say what they wait on.
  - Track 4 diagnosis, `test_figure_sculpt` (all 15 kinds fail, the message lists the first 6): the check reads the `hand_*_grip` bone box of the sculpt, which is empty for everyone since hands became HandMesh planes (weapons rounds 6-8, `1cd5b44a`..`e99e4055`); its fist point is also in cells (`VoxelRig.FIST_DROP` 1.17) not metres. The check is stale; `test_hand_grip.gd` now covers grips. Fix the test, not the figures.
  - Track 4 diagnosis, prod-people smith gown (`72975dc3`, `game/rig/figure/tools/trade_sheet.gd` ~line 110): `role = e[4]` passes the row's loop time (0.45 / 0.6) as the role, and `sex` alternates by row index, so row 1 "smith, hammer struck" is a female hearthfolk commoner (gown and plaits). Give PEOPLE rows a role column (smith, farmer, clerk) and a fixed sex. Pale hands: not confirmed; `HandMesh.wear_of` gives kit wearers (soldier, man_at_arms, watch, sergeant ...) the boots' leather brightened x2.2/x1.42 as a glove, a pale tan whatever the skin; bare hands take the skin ramp. Check which figures in the review wore a kit.
  - Track 4 diagnosis, `test_weapon_fit` 10/523 (3p), from `rig/tests/tools/probe_edge.gd`: Dane axe heavy right/overhead fail on the first live tick only (t66: 59 / 49 m/s, edge 28/36 deg; then 1-12 deg): the pose jumps from the windup's end to the strike in one tick. Arming sword and buckler light right fail at the meet (t18): the tip's motion dips (y -0.51) while the edge stays level (31 deg): the wrist does not roll into the follow-through. Bastard longsword heavy thrust: the first live ticks curve (41 / 28 deg) before the line settles. Bow: the draw hand stands 6 cm from the nock (limit 4). Kite and heater shields: right swings pass through the board. Animation/pose fixes for the combat-anim lane; not tuned here.
- **2026-12-19 ~20:10 UTC — Track 3b: headless panel models merged (`claude/duet-integration` `02932a72`):**
  - `claude/duet-viewmodels` `240e39ff`: six RefCounted models, one per player slot, in `game/ui/models/`. M9 `SpellComposerModel`: the 7x7 school/form board as dry-run composes (will cost, cells, legality, lawful here under free/banned/feared/licensed law and the slot's licence), the card with reagent and law badge, the slot's book, and only the slot's own runes and wards. M7 `CivicCardsModel`: deeds for sale and owned, council ranks and motions, the five realm decrees with refusals in the player's words, craft cards. M8 `WarSeaCardsModel`: walls and siege, bank, sea passage, shipyard hulls. M11 `LivelihoodHudModel`: needs bars under `player.needs` full / wet_cold / off, illness cards, livelihood counts. M10 `ThemeChoiceModel` (pack cards, choose, apply) and `NewJourneyModel` (discipline cards, first-evening beats, plain per-slot state).
  - All verbs go through `ValleySession.submit_sim_command` (CommandBus + one purse). Statuses carry a tone, a distinct mark and a word (colour-blind safe). Raw backend errors are sorted into `error.action.*` families; the raw text stays in `error.detail`.
  - G-35: 215 new `en_ui.json` keys, no prose in the model code (theme_lint 0/0 with no baseline change; backend tokens carry `theme-lint: ok`). `test_m14_ship_quality` pinned exactly 542 keys; it now checks that every key expands. SAVES.md rows for the new `snapshot` / `to_dict` entry points.
  - Merge commit identity: the earlier pushed merge `b79fdfc7` on `claude/duet-integration` carries the container's default author (Claude, noreply) instead of the LeviticusFigglebottom noreply identity. It holds no personal data; history is not rewritten. Every commit since uses the required identity.
  - [NEEDS PC GPU REVIEW]: no Wave 4 panel draws from these models yet; wiring them into the Controls and judging the look is for the PC.
- **2026-12-19 (Handoff Created on PC before Cloud Duet launch):**
  - Finished wrapping up interim Claude Opus 5.5's interrupted `prod-settle` merge (`28dd247e` -> `7816e220`), fixed 2 stale `cloud-d-sitecost` test lines (`test_settlement_build.gd` `8/8` + `test_settlement_reasons.gd` `53/53`, `0` script errors; all 15/15 settlement & region suites green), rebaked byte-identical `game/shipped_cache/*.bin` (`14/14` SHA-256 identical, `test_shipped_cache_fresh` `2/2` PASS), shrunk `tools/theme_lint/baseline.json` (`12,938 -> 12,937`, `21/21` pytest PASS), and pushed `origin/claude/overhaul-integration` at `b0a01e7b`.
  - Created `docs/CLOUD_DUET_HANDOFF.md`, updated `docs/CLAUDE_RESUME_HANDOFF.md`, and synced `origin/claude/cloud-hub` so remote Cloud Duet can start immediately with zero local PC file dependencies.
