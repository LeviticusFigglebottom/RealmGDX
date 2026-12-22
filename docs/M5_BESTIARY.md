# M5 Track 2 — Bestiary v1 (`spikes/m5_bestiary/`)

*Status: verified spike on local branch `m5/bestiary-v1`. Implements `docs/GAME_PLAN.md` §4.10 & §6 M5 ("Bestiary v1 (6 species including one MatterSim-exploiting monster), lairs as growing, raiding Parties"), following `docs/MONSTERS.md` §14, `docs/SCALE.md`, `docs/STYLE_RULES.md`, and `docs/MULTIPLAYER_READY.md`.*

---

## 1. Architecture Overview

The spike is self-contained inside `spikes/m5_bestiary/` with its own `project.godot`, GDExtension (`bin/realm_voxel.gdextension` + `bin/realm_voxel.windows.template_debug.x86_64.dll`), voxel & MatterSim shaders (`shaders/`), base material table (`data/base_materials.json`), and portable data resolver (`core/data_root.gd` -> `../../data`).

| Module | File | Responsibility |
|---|---|---|
| **Data Root** | `core/data_root.gd` | Portable `../../data` resolver (`dir()`, `reset()`, `missing_error()`) validating all 12 canonical `data/monsters/*.json` files. |
| **Monster Data Loader** | `bestiary/monster_data.gd` (`MonsterData`) | Loads all 12 `data/monsters/*.json` files (`106` species, `39` archetypes, `18` body plans, `33` behaviours, `83` lairs, `27` materials, `79` sim responses, `5` tribes, `9` spawn rows) + theme nouns (`data/themes/fantasy/monsters/`). Validates and resolves the 6 canonical M5 v1 species, rejecting unknown/empty IDs cleanly. |
| **Monster Palette** | `bestiary/monster_palette.gd` (`MonsterPalette`) | Unified 8-bit `VoxelVolume` palette (`179/255` entries) loading monster ramps directly from `data/monsters/palette.json` (`wolfgrey`, `wolfcream`, `silk`, `wyvernred`, `drakegold`, `magmaglow`, `ecto`, `ghostlight`, `horn`, `gore`, `ember`) plus canonical inherited reference groups. |
| **Voxel Rig Builder** | `bestiary/monster_rig_builder.gd` (`MonsterRigBuilder`) | Operations-only articulated procedural voxel rig builder (`_loft`, `_ell`, `_tube`, `_plate`, Barony form shading) for all 6 M5 species + `1.63 m` Villager scale reference. Supports deterministic variant seeds, wound/status overlays (`wounded`, `burning`, `sanctified`, `webbed`), FNV-1a 64-bit hashing, and strict 6-connected BFS floating-voxel auditing (`audit_floating_voxels`). |
| **Live MatterSim Reactor** | `bestiary/sim_reactor.gd` (`SimReactor`) | Drives a live C++ `MatterSim` + `VoxelVolume` arena registering `70` materials (base + all `27` `data/monsters/materials.json` including `mon_web`, `mon_hide.burn_into = "char"`, `mon_gravebone`, `mon_ectoplasm`, `mon_ember_core` + magic reagents `lamp_oil`, `sanctified_water`, `sanctity_motes`, `ember_motes`). Multi-focus ready (`set_focus_slots` -> `MatterSim.set_focus_points`). |
| **Combat AI FSM** | `bestiary/monster_ai.gd` (`MonsterAI`) | Deterministic 8-state combat & MatterSim-exploitation FSM (`idle`, `stalk`, `telegraph`, `attack`, `flank`, `exploit_matter`, `flee`, `enrage`) keyed strictly by `player_slot: int` (`actors_by_slot`, `aggro_by_slot`, `debuffs_by_slot`, `damage_dealt_by_slot`, `damage_taken_from_slot`) with counter-seeded local RNG and full JSON `to_dict()`/`from_dict()` + `state_hash()`. |
| **Lair & Raid Simulator** | `bestiary/lair_sim.gd` (`LairSim`) | World-tier ecological simulator reading `lairs.json`, `ecology.json`, `tribes.json`, and `sim_responses.json`. Models logistic population growth, stages `0–4` (`sign` -> `overflowing`), notable promotion at tier `>= 3`, `territory_radius` & `pressure` escalation, `MonsterPack` raiding Party dispatch & garrison autoresolve, `threat` Situations, `clear_lair` disruption, per-slot discovery/clear ledgers, and bit-identical JSON Save/Load continuation. |

---

## 2. Canonical M5 Bestiary v1 Species (`docs/MONSTERS.md` §14)

| # | Species ID | Display Name | Archetype | Body Plan / Grain | Height (m) | Parts / Voxels (0 float) | Tone (W / D) | Lair | MatterSim Hook / Exploitation |
|---|---|---|---|---|---|---|---|---|---|
| 1 | `wolf` | Wolf | `pack_hunter` | `quadruped_canid` @ `1/32 m` | `0.72 m` | `8` parts / `2,428` vox | `0.3 / 0.4` | `wolf_den` | `repelled_by: heat > 200 C` (flees burning campfire/torch; overridden by `famine_bold` `torch_repel_disabled`) |
| 2 | `goblin_tribe` | Goblin | `goblinkin` (`goblin_warren`) | `biped_barony` (`goblin`) @ `1/16 m` | `1.31 m` | `6` parts / `811` vox | `0.6 / 0.4` | `warren` | `carries_light: kit.torch` + `torch_throw` ignites flammable `mon_web` / `thatch` cells in live `MatterSim` |
| 3 | `skeleton` | Skeleton | `restless_dead` | `biped_barony` (`SkeletonBuilder`) @ `1/16 m` | `1.63 m` | `6` parts / `628` vox | `0.4 / 0.5` | `crypt` | `mon_gravebone` (`sanctity = -0.4`) corroded by live consecrated MatterSim; `repelled_by: sanctity > 0.3`; crush `1.8x` weak |
| 4 | `giant_spider` | Giant Spider | `web_weaver` | `insectoid_8` @ `1/32 m` | `0.59 m` | `10` parts / `3,048` vox | `0.2 / 0.6` | `web_hollow` | **MatterSim Exploiter #1**: actively spins live `mon_web` (`ignite = 200 C`, `fuel = 0.9`) voxels that snare targets; fire burns webs to air & forces spider `flee` (`1.8x` heat weak) |
| 5 | `hearth_drake` | Hearth Drake | `drake` (`small`) | `dragon_winged` @ `1/48 m` | `0.54 m` | `11` parts / `3,519` vox | `0.95 / 0.1` | `chimney` | **MatterSim Exploiter #2**: `emits: heat` + `ignites_when_angered` breath ignites `thatch`/`lamp_oil` into self-sustaining fire -> `ash` with `blame_histogram` attribution & `town_fire_sparks` |
| 6 | `restless_ghost` | Restless Ghost | `haunting` | `spirit` (`ecto` + `ghostlight`) @ `1/16 m` | `1.64 m` | `4` parts / `778` vox | `0.3 / 0.6` | `haunt` | `mon_ectoplasm` (`sanctity = -0.6`); `repelled_by: sanctity > 0.6` (`3.0x` sanctity weak); physical immune; cradles warm golden locket (`STYLE_RULES C2`) |

---

## 3. Live MatterSim Interaction Proofs & Gate Verification (`tests/test_m5_bestiary.gd`)

All headless gates run via:

```powershell
C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/m5_bestiary --script res://tests/test_m5_bestiary.gd
```

Verified **31/31 PASS, 0 FAIL** across **2 independent processes** with bit-identical `MASTER_HASH=-7579195220833709980` (~3.8 s per run), alongside `python tools/datalint/datalint.py data` (**0 errors, 0 warnings**) and `python tools/m4_check/check_m4.py --strict` (**0 errors**).

| Gate | Scope | Verified Result | Negative Control |
|---|---|---|---|
| **B1** | Data & schema integrity (`data/monsters/*.json` + `MonsterPalette`) | **PASS (5/5)** — All 12 files load cleanly (`106` species, `39` archetypes, `18` body plans, `33` behaviours, `83` lairs, `27` materials, `79` sim responses, `5` tribes, `9` spawn rows); `6/6` v1 species resolve valid refs; `mon_hide.burn_into = "char"`, `mon_web.ignite = 200`, `mon_gravebone.sanctity = -0.4`, `mon_ectoplasm.sanctity = -0.6`, `mon_ember_core.emit_temp = 900`; palette `179/255` entries. | **PASS** — `resolve_species("nonexistent_wyrm_999")` and `resolve_species("")` rejected (`ok = false`, `unknown_species:...`). |
| **B2** | Voxel rig geometry, silhouettes, variants, overlays, 0 floating voxels | **PASS (4/4)** — All 6 species build deterministic rigs (`6/6` unique hashes, `6/6` distinct world bounding boxes), **`0` floating voxels** per part across all `24` variant rigs (`6` species × `4` seeds) and all `4` status overlays (`wounded`, `burning`, `sanctified`, `webbed`). | **PASS** — Injecting 1 detached voxel into a copied valid part volume is caught cleanly (`floating = 1`, `components = 2`). |
| **B3a** | **Live MatterSim: Hearth Drake Fire/Fuel Exploitation** | **PASS** — Provoked `hearth_drake` enters `exploit_matter`, breathes heat/embers into `thatch` + `lamp_oil` -> `104/222` fuel consumed, **`95` ash created**, peak temp **`900.0 C`**, peak fire **`330` cells**, `219` ignited ticks, **`5,007` blame cells**, `town_fire_sparks = true`, combat dmg **`104.1`**. | **PASS** — Inert `stone` control: **`0` ash**, **`0` ignited ticks**, `town_fire_sparks = false`, lower combat dmg (`62.1` vs `104.1`). |
| **B3b** | **Live MatterSim: Giant Spider `mon_web` Spinning & Fire Clearing** | **PASS** — Spider enters `exploit_matter`, spins **`81` live `mon_web` cells**, snares Slot 0; fire clears webs **`81 -> 0`** (`peakFire = 304`), forces spider `flee` and deals `1.8x` heat damage (`90.0 -> 82.8`). | **PASS** — Unlit arena control: `mon_web` stays **`81 -> 81`**, spider stays aggressive (`stalk`). |
| **B3c** | **Live MatterSim: Sanctity Corrosion & Undead/Spirit Repulsion** | **PASS** — `sanctified_water` + `sanctity_motes` corrodes live `mon_gravebone` integrity (`255 -> 32`) and forces both `skeleton` (`flee`, HP `70 -> 57.5`) and `restless_ghost` (`flee`, HP `100 -> 85.0`) to recoil. | **PASS** — Plain `water` control: `mon_gravebone` stays intact (`255`), `skeleton` advances (`telegraph`). |
| **B3d** | **Live MatterSim: Wolf Fire Repulsion + `famine_bold` Override** | **PASS** — Burning `wood` campfire (`> 200 C`) forces normal `wolf` to `flee`; cold wood control lets `wolf` `stalk`; `famine_bold` (`torch_repel_disabled = true`) overrides repulsion (`stalk`). | **PASS** — Cold unlit campfire control (`stalk`). |
| **B3e** | `mon_hide -> char`, Goblin torch vs `mon_web`, & all 8 AI states | **PASS** — `mon_hide` burns into **`8` live `char` cells**; `goblin_tribe` `exploit_matter` torch burns `mon_web` (`66 -> 29`); all **`8/8`** AI states exercised. | — |
| **B3f** | **Live MatterSim: `mon_ember_core` & `mon_ectoplasm`** | **PASS** — `mon_ember_core` self-heats to **`862.8 C`** and ignites adjacent `thatch` (`13` live fire cells); `mon_ectoplasm` registers **`-0.60`** sanctity and is corroded by live `sanctified_water` (`integrity 255 -> 165`). | **PASS** — Inert `stone` next to `mon_ember_core`: **`0` fire cells**; plain `water` under `mon_ectoplasm`: **`integrity = 255`**. |
| **B4** | **Lair Growth & Raiding Party Simulation (60 days)** | **PASS (2/2)** — Unchecked valley (`wolf_den`, `warren [goblin_warren]`, `web_hollow`): Wolf `4 -> 10` (`2` raids), Goblin `12 -> 90` (`3` raids), tier `4` (`overflowing`), notable promoted (`Grim-Fangs`, `Grim-Snarl`), settlement threat `3.60 / 2.61`, `3` active `threat` Situations, Millbrook palisade triggered. | **PASS** — Cleared lairs (Day 0) over 60 days: **`0` population**, **`0` raids dispatched**, **`0.000` settlement threat**. |
| **B5** | **2-Player Isolation (`MULTIPLAYER_READY.md`) & Static Lint** | **PASS (4/4)** — Forward & reverse 2-slot isolation across `MonsterAI` (aggro/HP/debuffs/damage) and `LairSim` (discovered/cleared lairs); `MatterSim.get_focus_points().size() == 2`; static regex lint over `core/` and `bestiary/` (`7` files): **`0` player singletons, `0` unseeded RNG calls**. | — |
| **B6** | **JSON Save/Load Round-Trip & Continuation Determinism** | **PASS (2/2)** — `LairSim` + `5` active/historical raiding Parties serialized at Day 30 -> restored -> stepped to Day 60 produces bit-identical mid (`1812388634777787077`) & Day-60 (`-1185580579611538383`) hashes; `MonsterAI` Tick-10 -> Tick-20 continuation reproduces bit-identical mid (`-5745709382241502250`) & Tick-20 (`6096630754218067062`) hashes. | — |
| **B7** | **Adversarial Input Hardening & Corrupt Save Recovery** | **PASS (4/4)** — `B7a`: unknown/empty palette groups, failed rig `spawn_rig`, `null` voxel audit, and INT64 extreme seeds safe (`0` floating voxels); `B7b`: `SimReactor` pre-create null guards, invalid arena rejection, bad focus filtering, and NaN/OOB/negative-radius ambient (`20.0 C`) sanitization; `B7c`: `MonsterAI` rejects failed species, negative slots, NaN positions, negative/NaN damage, dead/unjoined attackers, and recovers cleanly from corrupt/partial `from_dict`; `B7d`: `LairSim` rejects null `MonsterData`, NaN coords, negative slots, ghost lair discovery, clamps population/garrison/food, and recovers cleanly from corrupt/partial `from_dict`. | — |

---

## 4. Visual Contact Sheets (Windowed Forward+, Audited via `read_file`)

Generated via `spikes/m5_bestiary/tools/capture_bestiary.gd` (windowed Vulkan Forward+):

1. **`spikes/m5_bestiary/results/bestiary_6_species.png` (`2100 × 1264`)**:
   - 3×2 showcase of all 6 M5 Bestiary v1 species, each framed with Front-3/4 + Side/Rear-3/4 silhouettes alongside the `1.63 m` Barony Villager scale reference and `1.75 m` gold-ticked height gauge pole.
   - Visual check confirmed: distinct, grounded silhouettes across all 6 species (two-tone wolf with amber eyes; oversized-ear goblin raising glowing torch; open-ribbed skeleton with rusted sword/buckler; 8-legged chevron giant spider with 6 glowing crimson eyes; cat-sized crimson-and-gold winged hearth drake with magma jaw; hovering cyan-ecto restless ghost cradling a warm golden locket), zero overlapping limbs, zero floating voxels, and readable scale/MatterSim captions.
2. **`spikes/m5_bestiary/results/bestiary_mattersim_and_lair.png` (`1920 × 1080`)**:
   - **Top-Left**: Live 3D Forward+ `MatterSim` arena showing the `hearth_drake` igniting a thatched timber stall + `lamp_oil` pool (`900 C`, `189` live fire cells, `536` smoke puffs, `1,319` blame cells) with volumetric additive flames, rising smoke, and dynamic firelight.
   - **Bottom-Left**: Live 3D Forward+ `MatterSim` arena showing the `goblin_tribe` torch-bearer igniting the `giant_spider`'s live white `mon_web` silk curtain (`81 -> 53` voxels mid-burn between stone pillars, `139` active fire cells).
   - **Right Half**: Live Day-60 Valley Tactical Map (`Millbrook [PALISADE!]`, `Oakford`, expanding lair territory rings, notable labels, red `MonsterPack` raiding Party vectors) + Day 0–60 Unchecked vs Cleared Negative Control population & ecological pressure chart + summary telemetry box.
