# M5 Track 6 — Digging, Mining, Foraging, Hunting, Full Stealth & Pickpocketing (`spikes/m5_stealth_gather/`)

*Status: verified spike on local branch `m5/stealth-and-gathering`. Implements `docs/GAME_PLAN.md` §6 M5 ("From GAPS: digging, mining and hunting, foraging, full stealth, pickpocketing"), following `docs/GAPS.md` (G-1, G-2, G-3, G-14, G-16, G-18, G-51), `docs/MULTIPLAYER_READY.md`, and `docs/SIM_CONTRACT.md`.*

---

## 1. Architecture Overview & Public APIs

The spike is self-contained inside `spikes/m5_stealth_gather/` with its own `project.godot`, live C++ GDExtension (`bin/realm_voxel.gdextension` + `bin/realm_voxel.windows.template_debug.x86_64.dll`), voxel shaders (`shaders/`), and portable data resolver (`core/data_root.gd` -> `../../data`). All modules are strictly `MULTIPLAYER_READY` (zero player singletons; all actors, suspicion tables, ledgers, and bounties keyed by `player_slot: int`) and use counter-based deterministic SplitMix64 RNG (`SgRng`) with zero unseeded global RNG calls.

| Module | File | Public API & Responsibility |
|---|---|---|
| **Data Root** | `core/data_root.gd` | Portable `../../data` resolver (`dir()`, `reset()`, `missing_error()`) validating `crafting/materials.json`, `crafting/ingredients.json`, `monsters/species.json`, and all 6 target biomes. |
| **Deterministic RNG & Hasher** | `core/sg_rng.gd` (`SgRng`) | Counter-based SplitMix64 (`draw_u64`, `draw_float01`, `draw_int_range`) on canonical streams (`STREAM_PLR_GATHER 0x0F01`, `STREAM_PPL_WITNESS 0x0508`, `STREAM_MON_SPAWN 0x0904`, `STREAM_MON_HUNT 0x0906`, `STREAM_CNT_FLORA 0x0B0A`) + sorted-key 64-bit `hash_variant` & JSON-lossless `to_hex64`/`from_hex64`. |
| **Repo Data Loader** | `core/sg_data.gd` (`SgData`) | Loads real repository registries (`53` materials, `49` ingredients, `106` monster species, `6` biomes: `temperate_meadow`, `mixed_forest`, `pine_upland`, `lakeland`, `deepwood`, `underdeep`). Exposes `load_all()`, `has_material()`, `has_ingredient()`, `biome_forage_pool()`, `biome_game_species()`. |
| **Voxel Digging & Mining Kernel** | `gather/dig_mine.gd` (`DigMine`) | Operates directly on live C++ `VoxelVolume`: `apply_palette(vol)`, `strike_voxel(slot, vol, cell, tool_id, skill, stealth_sim, tick)`, `excavate_voxel(...)`, `replay_deltas(vol)`, `to_dict()`, `from_dict()`, `state_hash()`. Enforces shovel vs pickaxe vs bare-hands tool appropriateness, tool tier checks, bedrock protection (`y <= 0` / `VOX_BEDROCK`), hardness hits-to-break, live voxel removal (`set_voxel(..., 0)`), live collision rebuild (`build_collision`), VOXD edit logging, acoustic `StealthSim.emit_sound` strikes, and verified `data/crafting/materials.json` drops. |
| **Foraging & Hunting Kernel** | `gather/forage_hunt.gd` (`ForageHunt`) | Biome-aware foraging (`pick_biome_ingredient`, `add_forage_node`, `harvest_forage_node`, `get_forage_node`, `advance_ticks`) across all 6 biomes using real `data/crafting/ingredients.json` weights, season/skill scaling, `stubble` depletion, and deterministic closed-form regrowth. Stealth-coupled hunting (`add_wildlife`, `set_wind_dir`, `step_wildlife`, `inspect_tracks`, `attempt_hunt_shot`, `field_dress`) integrating downwind vs upwind scent, noise, light exposure, surface tracks, bow/spear takedowns, and carcass field dressing (`meat.game`, `fat.animal`, `hide.raw`/`fur.pelt`, `mon.bone`). |
| **Full Stealth Engine** | `stealth/stealth_sim.gd` (`StealthSim`) | Strictly `player_slot`-keyed perception & alert engine (`set_actor_slot`, `add_light`, `add_observer`, `compute_light_exposure`, `compute_footstep_sound`, `emit_sound`, `has_voxel_los`, `evaluate_sight`, `force_alert`, `step_tick`, `step_ticks`, `to_dict`, `from_dict`, `state_hash`). Evaluates ambient + voxel roof cover + wall-occluded point lights + posture/cloak, floor-material × posture sound propagation with 3D voxel wall muffling, directional sight cones + live `VoxelVolume` DDA occlusion, and 4-state alert machine (`unaware` -> `suspicious` -> `searching` -> `alerted`) with deterministic decay. |
| **Pickpocketing & Crime Attribution** | `stealth/pickpocket.gd` (`PickpocketSim`) | Per-slot pickpocketing & G-16 planting (`set_npc_pocket`, `evaluate_pickpocket`, `attempt_pickpocket`, `attempt_plant`, `get_slot_bounty`, `get_crimes_for_slot`, `to_dict`, `from_dict`, `state_hash`). Enforces proximity (`<= 2.25 m`) and non-alerted target gates; silent transfer on unobserved success; immediate target + witness `alerted` escalation, `"pickpocket_fail"` sound emission, and M2/M4-compatible `Theft` Crime Witness Record (`hops=0`, `confidence=240`, `traced=true`, `fine_cp`, `bounty_delta`, `witness_ids`) on failure/witnessing. |
| **Authoritative Session Orchestrator** | `core/sg_session.gd` (`SgSession`) | Composes live `VoxelVolume`, `DigMine`, `ForageHunt`, `StealthSim`, `PickpocketSim`, and `ledgers_by_slot` (`join_slot`, `cmd_excavate`, `cmd_forage`, `cmd_hunt_shot`, `cmd_field_dress`, `cmd_pickpocket`, `step_ticks`, `save_json`, `load_json`, `state_hash`). Embeds 64-bit `state_hash_hex` checksum and hardens `load_json` via silent `JSON.new().parse(...)` against malformed JSON, checksum tampering, negative slots, and non-finite inputs with `0` script errors. |

---

## 2. Six Track-6 Mechanics Summary

1. **Voxel Digging (`DigMine` — G-1)**: Excavates `turf`, `soil`, and `clay` directly on live `VoxelVolume` with shovel tools (`wooden_shovel`, `iron_shovel`); enforces `bare_hands` rejection on hard `clay`, removes voxels live, updates `build_collision` geometry, logs VOXD edit deltas, and drops verified crafting IDs (`fuel.peat`, `add.lime`).
2. **Voxel Mining (`DigMine` — G-1 / G-2)**: Mines `stone` and all 8 canonical ore veins (`bog_iron` -> `ferrous.bog`, `iron` -> `ferrous.bloom`, `copper` -> `cuprous.copper`, `tin` -> `cuprous.tin`, `silver` -> `noble.silver`, `coal` -> `fuel.coal`, `flint` -> `stone.flint`, `obsidian` -> `glassy.obsidian`) with pickaxes (`iron_pickaxe` tier 1, `steel_pickaxe` tier 2, `deep_iron_pickaxe` tier 3). Enforces tier requirements (`obsidian`/`silver` require tier `>= 2`), rejects `bare_hands`/shovel on ore and bedrock (`y <= 0` / `VOX_BEDROCK`), and emits `15.5–21.0 m` acoustic `mining_strike` events alerting nearby stealth guards.
3. **Biome Foraging (`ForageHunt` — G-3)**: Dynamically weights wild flora from `data/crafting/ingredients.json` across `temperate_meadow`, `mixed_forest`, `pine_upland`, `lakeland`, `deepwood`, and `underdeep` (subterranean fungus only). Applies season & skill yield modifiers, transitions depleted nodes to `stubble` (rejecting early re-harvest), and regrows deterministically via closed-form tick catch-up.
4. **Stealth-Coupled Hunting (`ForageHunt` — G-2)**: Tracks wildlife (`red_deer`, `deer`, `boar`, `elk`, `fox`, `lynx`, `otter`, `aurochs`, `wolf`, `blind_fish`) from `data/biomes/*.json` `fauna.game[]`. Couples downwind vs upwind scent checks, `StealthSim` footsteps, and light exposure: quiet crouched downwind stalks earn `1.85x` bow stealth damage and field-dress verified `meat.game`, `fat.animal`, `hide.raw`/`fur.pelt`, and `mon.bone`, whereas loud upwind torchlit sprints spook prey (`fled`), leave persistent surface tracks, and reject shots.
5. **Full 4-Factor Stealth (`StealthSim` — G-14 / G-51)**: Independently evaluates (a) Light Exposure (ambient daylight × voxel roof cover + wall-occluded point lights + carried light × crouch/cloak), (b) Sound Propagation (`grass < wood < stone < gravel < water` footsteps + mining/pickpocket events muffled by solid walls), (c) Directional Sight Cones × live 3D `VoxelVolume` DDA line-of-sight, and (d) per-`player_slot` 4-state alert machine (`unaware -> suspicious -> searching -> alerted`) with investigation movement and deterministic decay back to `unaware`.
6. **Pickpocketing, Planting & Crime Hooks (`PickpocketSim` — G-16 / G-18)**: Computes deterministic theft odds from skill, behind/front angle, crouch posture, light exposure, target awareness, and item weight/value. Unobserved success silently transfers items (`stolen = true`) without alerting NPCs; witnessed or failed attempts immediately alert target + witnesses, emit `"pickpocket_fail"` noise, log M2/M4-compatible `Theft` crime witness records (`hops=0`, `traced=true`, `fine_cp`), and block repeat attempts against alerted targets.

---

## 3. Running Headless Verification (`--headless --import` Prerequisite)

Because `spikes/m5_stealth_gather/` uses `class_name` global scripts and the `realm_voxel` C++ GDExtension, run a one-time headless import to populate `.godot/global_script_class_cache.cfg` before invoking test scripts:

```powershell
$godot = "C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
& $godot --headless --import --path spikes/m5_stealth_gather
& $godot --headless --fixed-fps 60 --path spikes/m5_stealth_gather --script res://tests/test_m5_stealth_gather.gd
```

*(Note: on Windows Godot 4.8-beta5, `--headless --import` writes the class cache cleanly and may occasionally return a non-zero editor shutdown code after `[ DONE ] loading_editor_layout`; run the test script command directly afterward.)*

### Automated Gate Results (`tests/test_m5_stealth_gather.gd`)

Executed **twice** in separate Godot 4.8-beta5 headless processes:
- **Run 1**: **22/22 PASS, 0 FAIL** (`exit 0`, `0` script/engine errors), `MASTER_HASH=0af3beff5ff54e1d`
- **Run 2**: **22/22 PASS, 0 FAIL** (`exit 0`, `0` script/engine errors), `MASTER_HASH=0af3beff5ff54e1d` (**cross-process bit-identical**)
- **`python tools/config_lint.py .`**: **0 errors, 2 warnings** (unchanged baseline, `exit 0`)
- **`python tools/datalint/datalint.py data`**: **0 errors, 0 warnings, 0 info** (`229` files, `exit 0`)
- **`python tools/m4_check/check_m4.py --strict`**: **0 errors** (`3` unchanged baseline warnings, `exit 0`)

| Gate | Checks | Result | Verified Proof & Negative Controls |
|---|---|---|---|
| **DATA** | 1 / 1 | **PASS** | Canonical `data/crafting/materials.json` (`53`), `ingredients.json` (`49`), `monsters/species.json` (`106`), and `6/6` target biomes load with `0` errors. |
| **SG1** | 4 / 4 | **PASS** | Live `VoxelVolume` shovel digging (`turf`/`soil`/`clay` -> `fuel.peat`, `add.lime`, collision verts `36 -> 72`) + all `8/8` ore veins (`ferrous.bog`, `ferrous.bloom`, `cuprous.copper`, `cuprous.tin`, `noble.silver`, `fuel.coal`, `stone.flint`, `glassy.obsidian`, `8/8` collision updates); pickaxe strikes alert facing-away guard `unaware (0.00) -> searching (1.00)` (`sound:mining_strike`). **Neg control**: bare hands on iron/clay, shovel on iron, tier-1 pickaxe on obsidian, and bedrock (`y <= 0`) rejected cleanly with voxels intact. |
| **SG2** | 4 / 4 | **PASS** | `6/6` biomes yield distinct verified `ingredients.json` flora pools (`underdeep` fungus-only vs `temperate_meadow` / `deepwood`); depletion -> `stubble` blocks early re-harvest -> deterministic regrowth (`45t`) + autumn/high-skill (`3`) > winter/low-skill (`1`); quiet downwind crouched stalk downs `red_deer` (`82.3` dmg) & field-dresses `meat.game`, `fat.animal`, `hide.raw`, `mon.bone` (double dress blocked). **Neg control**: loud sprinting upwind torchlit hunter spooks `red_deer` (`fled`, `22.5 m`, tracks left) & shot rejected (`target_fled`). |
| **SG3** | 4 / 4 | **PASS** | **SG3a Light**: roofed shadow crouch (`0.030`, roof `1.00` -> `unaware`) vs torchlit open ground (`0.890` -> `alerted 1.00`). **SG3b Occlusion**: intact `VoxelVolume` wall (`solid=3` -> `unaware`) vs carved opening (`solid=0` -> `alerted 1.00`). **SG3c Sound**: floor ordering `grass (0.23) < wood (0.37) < stone (0.45) < gravel (0.60) < water (0.64)`; crouch grass stays `unaware`; gravel sprint sends facing-away guard `searching` toward exact sound origin (`z=10.0 -> 7.45`). **SG3d Decay**: breaking LOS decays `alerted -> searching -> suspicious -> unaware (0.00)`. |
| **SG4** | 3 / 3 | **PASS** | Hidden crouched high-skill Slot 0 silently steals `merchant_key` (`chance 0.96`, `roll 0.13`) & plants `stolen_brooch` with target `unaware` & `0` bounty; witnessed lit pickpocket fails (`pickpocket_witnessed`), alerts merchant & guard (`[200, 201]`), logs M2/M4 `Theft` record (`hops=0`, `traced=true`, `180 cp` fine/bounty). **Neg control**: alerted target (`target_alerted`), far target (`too_far`), missing item, and unknown NPC cleanly rejected. |
| **SG5** | 3 / 3 | **PASS** | Forward & reverse 2-player isolation: Slot 0 spotted/bountied (`150 cp`)/mined `ferrous.bloom` while Slot 1 stays `unaware (0.00)`, `0` bounty, forages `herb.mild`, and `deer902` stays `grazing`; reverse test passes identically. Static regex lint across `core/`, `gather/`, `stealth/`, `tools/` (`9` files): **`0` player singletons, `0` unseeded RNG calls**. |
| **SG6** | 3 / 3 | **PASS** | Mid-session JSON Save/Load reproduces bit-identical mid hash (`a4932de423371bf8`), live `VoxelVolume` voxel parity, and Tick+25 continuation hash (`e5150c8561dee83c`). **Neg controls**: malformed JSON, empty JSON, array root, tampered checksum, bad schema version, negative slots, `NaN`/`Inf`/`-Inf` positions/lights/radii, out-of-bounds voxels, and unknown tool/biome/species IDs all fail cleanly with `0` script errors. |

---

## 4. Windowed Forward+ Visual Capture Verification

Rendered via windowed Vulkan Forward+:

```powershell
& $godot --fixed-fps 30 --path spikes/m5_stealth_gather --script res://tools/capture_stealth_gather.gd
```

- **Output**: `spikes/m5_stealth_gather/results/stealth_gather_capture.png` (`1600 × 900` RGB8 PNG).
- **Visual audit summary** (inspected directly via `read_file`):
  - **Left 3D Forward+ Scene (`1020 × 900`)**: Live `VoxelVolume` mine & shadow courtyard showing freshly excavated ore cliff niche (`60` voxels removed via live `DigMine`) framed by timber shoring beams with glowing iron, copper, silver, coal, and obsidian veins; glowing orange acoustic pickaxe clang ring; warm torch brazier casting crisp shadows against cool moonlight; vivid crimson-amber raycasted Guard sight cone (`FOV 96°`) visibly wrapping exposed Slot 0 (`Light 0.69 -> ALERTED`) while clipping cleanly against BOTH the torch pedestal AND the solid stone occlusion wall; crouched dark-hooded Slot 1 clearly framed inside the roofed cool-blue shadow alcove (`Light 0.03 -> HIDDEN`); Merchant with brass strongbox stall in back-right; wild berry bush & red-capped mushrooms on front-left turf.
  - **Right Telemetry Panel (`580 × 900`)**: High-contrast 5-card dashboard displaying live Light Exposure bars, Sound Propagation meters, 4-stage Alert State Machine ladder, Dig/Mine live metrics & verified `materials.json` drops, 6-biome Foraging & Hunting summary, Pickpocketing/Crime attribution stats, and the `MULTIPLAYER_READY` 2-slot isolation & `22/22 PASS` determinism badge.
  - Zero overlapping text, zero clipped edges, crisp dark-vs-warm lighting contrast throughout.
