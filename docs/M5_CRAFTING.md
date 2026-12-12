# M5 Track 1 — Crafting, `CraftProfiles`, Items With History & Per-Player Item Ledger (`spikes/m5_crafting/`)

*Status: verified spike on branch `m5/crafting-and-ledger`. Covers `GAME_PLAN.md` §4.14 & §6 M5 ("Loot tables; items with history: CRAFTING CraftProfiles, the item model and its per-player ledger"), `docs/CRAFTING.md` (v1.1), and `docs/MULTIPLAYER_READY.md`.*

---

## 1. Architecture Overview

The spike lives self-contained inside `spikes/m5_crafting/` (zero edits outside `spikes/m5_crafting/**` and `docs/M5_CRAFTING.md`) and implements five cohesive, multiplayer-ready GDScript modules driven directly from `data/crafting/*.json` (`16/16` files), `data/themes/fantasy/crafting/*.json` (`6/6` files), `data/monsters/loot.json`, `data/monsters/materials.json`, `data/magic/materials.json`, and `data/combat/{weapons,armour_pieces}.json`:

### 1.1 Portable Data Loader & Integrity Validator (`core/data_root.gd`, `crafting/crafting_data.gd`)
- **`core/data_root.gd`**: Portable data-root resolver checking `<exe_dir>/data` (exported builds), `res://../data`, and `res://../../data`, with `reset(override_dir)` for isolated test overrides.
- **`CraftingData`** (`crafting/crafting_data.gd`):
  - Loads all 16 `data/crafting/*.json` registries (`_index`, `properties`, `materials`, `ingredients`, `processes`, `derivation`, `quirks`, `parts`, `palettes`, `cooking`, `cuisines`, `alchemy`, `knowledge`, `npc_profiles`, `inventory`, `examples`), all 6 fantasy theme noun files, `data/monsters/loot.json` (`121` items, `45` hoards), `data/monsters/materials.json`, `data/magic/materials.json`, `data/combat/weapons.json`, and `data/combat/armour_pieces.json`.
  - **`validate_integrity() -> Dictionary`**: Cross-checks every `matter.ref`, `corrode_into`, `burn_into`, `palette.ramp`, `quench_media[].material`, `alchemy.bases[].material`, `(station, heat_source)` pair (rule C1), `examples.json`, `npc_profiles.json` (37 biomes), `loot.json` hoards/items, and all 5 R104 MatterSim materials (`verdigris`, `tarnish`, `milk`, `tallow`, `char`) against `data/magic/materials.json`.
  - **`validate_forge_spec(spec) -> Dictionary`**: Rejects unknown materials/bases/parts/techniques/cultures/constructions, fuel/liquid inputs, duplicate material IDs, shares not summing to `1.0` (`16/16`), zero/negative/NaN/Inf numbers, `>5` inputs, out-of-range folds/skill/tool quality/soak/measured telemetry, hot metals at cold stations, and illegal `(station, heat_source)` pairs cleanly before derivation.

### 1.2 Deterministic Counter-Based RNG & Canonical Hasher (`crafting/craft_rng.gd`)
- **`CraftRng`**: SplitMix64 counter-based RNG (`draw_u64`, `draw_float01`, `draw_int_range`, `draw_bell`, `draw_u32`) keyed on `(world_seed, entity_id, stream, key, n)` with stream constants from `data/crafting/_index.json` (`CRF_Variance 0x0E01`, `CRF_Profile 0x0E02`, `CRF_Repertoire 0x0E03`, `CRF_Feast 0x0E04`, `CNT_Loot 0x0B06`, `CNT_ItemLook 0x0B0F`).
- Canonical 64-bit sorted-key Variant hasher (`hash_variant`) with JSON-lossless `to_hex64` / `from_hex64` encoding so all 64-bit IDs (`item_id`, `craft_key`, `person_id`, `state_hash`) survive JSON round-trips bit-for-bit (avoiding IEEE-754 53-bit float truncation).
- Zero global RNG state; zero `randf()` / `randi()` / `RandomNumberGenerator` calls anywhere in the spike.

### 1.3 `CraftProfile` Derivation Engine (`crafting/craft_profile.gd`)
Pure, data-driven derivation with zero hardcoded per-item tables:
- **`CraftProfile.derive_forge(data, spec) -> Dictionary`**:
  - Implements all 17 steps of `data/crafting/derivation.json` in exact contract order: `1 quantise` (1/16 shares) -> `2 mix` (`mean`, `weakest_link`, `taint`, `min_share`, `max_share`, `lustre`, `mean_plus_pair`) -> `3 alloy` (`alloy.carburised`, `alloy.bronze`, `alloy.electrum`, `alloy.crucible`) -> `4 additives` (saturation + overdose `-0.08 purity` / `+0.05 brittle` per 1/16 past `max_share`) -> `5 heat` (work window including disjoint-window penalties, cold methods skipping 5–9, control overshoot, working factor `W`) -> `6 fuel` (impurity minus flux + heat-source transfers × uptake) -> `7 folds` (mass `× 0.97^f`, purity/edge or `work_hammer` gated to non-hardenable metals `hardenability <= 0.15`) -> `8 quench` (`hg`, brittle `× sev^2`, medium transfers including `q.fat` tallow & `q.blood` creature essence) -> `9 temper` -> `10 technique` (`pattern_weld` checking `|Δhardenability| >= 0.1`, `differential`, `inlay`, `etch`, `work_hammer`) -> `11 precision` -> `12 clamp` (including `essence_soft(x) = 0.6x/(x+0.6)`) -> `13–14 quality & CRF_Variance` (with `fit` formulas for `blade`/`short`/`heavy`/`blunt`/`polearm`/`ranged`/`armour`) -> `15 stats & matter_props` (melee, ranged `bow_draw_mult`, thrown `dmg`, armour `armour_mult`/`cut_reduce`/`pierce_reduce`/`crush_reduce`/`poise`, `1.40x` damage cap & `3.0x` durability cap) -> `16 quirks & near_misses` (all 22 quirks, max 2, exclusive `sanctity` group) -> `17 look` (`ItemLook` plan with curated `palettes.json` swatches, `parts.json` layout including `ranged` bow staves, culture `shape_weights`, `craft_key`, `look_seed`).
- **`CraftProfile.derive_settlement_profile(data, settlement_spec) -> Dictionary`**:
  - Evaluates the cached 8-product regional `CraftProfile` (`blade`, `heavy`, `polearm`, `armour_metal`, `armour_soft`, `bow`, `staple_dish`, `remedy`) plus `cuisine_quality` from `data/crafting/npc_profiles.json` and `cuisines.json`.
- **`CraftProfile.derive_cook(data, spec) -> Dictionary`** & **`compute_freshness(...) -> Dictionary`**:
  - Evaluates dish/drink templates, 11 cooking methods, smoke fuel flavours (`hs.peat` bitter +0.10 / pungent +0.15), `cook.boil` 50% flavour blending, doneness (`underdone`/`done`/`overdone`/`burnt`), cuisine harmony (`1 - dist / sqrt(6)`), 9 buffs (`buff.fed`, `buff.warming`, `buff.cooling`, `buff.hearty`, `buff.fortified`, `buff.clear_head`, `buff.bracing`, `buff.soothing`, `buff.visions`), and closed-form spoilage decay across containers (`open`, `crock`, `salt_box`, `cellar`, `ice_house`).
- **`CraftProfile.derive_alchemy(data, spec) -> Dictionary`**:
  - Evaluates all 5 bases (`base.water`, `base.spirit`, `base.oil`, `base.holy_water`, `base.milk` resolving to `data/magic/materials.json#milk`), 6 processes (`alch.steep`, `alch.decoct`, `alch.distil`, `alch.calcine`, `alch.ferment`, `alch.sublime`), 1..4 reagent inputs, holy-water curdling on profane/rot inputs, volatile boil-off in decoction, bitter-herb toxicity cutting, shelf life (`30 + 330 × stability`), volatility burst (`>= 0.6 -> 1.5x` radius), and delivery ops (`drink`/`throw`/`coat`/`burn`).

### 1.4 Item Model With History & Loot Table Generator (`crafting/item_model.gd`, `crafting/loot_roller.gd`)
- **`ItemModel`**:
  - Deterministic item record storing `item_id`, `craft_key`, `look_seed`, `template_kind`, `base_id`, `parts`, `craft_profile`, `maker_id`, `maker_name`, `origin_settlement`, `crafted_year`, `owner_of_record`, `holder_id`, `promoted`, `process_summary`, `quirks`, `condition` (`durability_hits`, `state`: `sound`/`worn`/`damaged`/`broken`, `corrosion_steps`, `corrosion_material`, `dents`, `soak`, `burned`, `freshness`), `weight_kg` (plus soaked porosity rule `effective_weight_kg()`), `volume_l`, `bulky` (`reach_m > 1.2`), and chronological `history: Array[Dictionary]` (`forged`, `quenched`, `cooked`, `brewed`, `named`, `slayed`, `repaired`, `looted`, `traded`, `corroded`, `damaged`, `promoted`, `stolen`).
  - Enforces `inventory.json` rules: broken (`0` hits) items reject repair (`must be reforged`); corrosion uses MatterSim `corrode_into` (`rust`, `verdigris`, `tarnish`) with `rusts_fast` / `rust_proof` / `green_patina` modifiers; artifact display names prioritize `custom_name` -> `slayed` history -> fantasy theme `[quirk] [material] [base]`.
- **`LootRoller`**:
  - **`roll_hoard(data, hoard_id, world_seed, lair_id, biome, origin_settlement, year, tick, options)`**: Deterministically rolls `data/monsters/loot.json` hoards on `CNT_Loot`, spawning regional forged heirloom `ItemModel`s with `owner_of_record` and provenance history (promoting >30-year heirlooms) plus resolved commodity stacks.
  - **`roll_npc_weapon(data, biome, settlement_name, npc_id, npc_name, wealth_tier, world_seed, year, tick, base_weapon_id)`**: Rolls regional NPC kit scaled by wealth tier (`poor`/`middling`/`rich`/`noble`) from `npc_profiles.json`.

### 1.5 Per-Player Item Ledger & Inventory (`crafting/item_ledger.gd`)
- **`ItemLedger`**: Strictly `MULTIPLAYER_READY.md`-compliant (zero player singletons; all state keyed by `player_slot: int`).
  - Lifecycle: `join_player(...)` (rejects negative slot/coin or wiping an already-active slot), `leave_player(player_slot)`, `active_slots()`, `slot_state(player_slot)`, `get_item(player_slot, item_id)`, `list_items(player_slot)`.
  - Authoritative command surface: `submit_command(player_slot, kind, args)` supporting `forge_item`, `cook_dish`, `brew_potion`, `add_loot_hoard`, `equip_item`, `unequip_item`, `add_container`, `store_in_container`, `remove_from_container`, `wear_item`, `corrode_item`, `repair_item`, `name_item`, `record_slay`, `transfer_item`, `observe_npc_craft`, `assay_material`, `save_pattern`, `set_discovery_mode` — atomic on failure (rejected commands leave `current_tick`, `_next_item_seq`, and `state_hash()` untouched).
  - Inventory & containers (`inventory.json`): per-slot equipment (`main_hand`, `off_hand`, `back_0..1`, `belt_0..1`, `ring_0..1`, `neck`, armour slot/layer keys), containers (`ct.belt_pouch`, `ct.pack`, `ct.salt_box`, etc.) with volume/weight limits, bulky (`>1.2 m`) pack rejection, and max container nesting depth `2`.
  - Knowledge (`knowledge.json`): per-slot experimentation journal with automatic near-miss hints, discovery XP (`+2` skill on first quirk discovery), material axis reveal (`handle`/`touchstone`/`lodestone`/`candle`/`master_lesson`), and pattern unlock after 3 NPC craft observations.
  - Bounded promotion (`crafting.promoted_cap`, default `64`): LRU demotion back to unpromoted record while retaining provenance history.
  - Deterministic persistence: `slot_hash(slot)`, `state_hash()`, `save_snapshot()`, `save_json()`, `ItemLedger.load_snapshot(data, snap)`, `ItemLedger.load_json(data, raw_json)` with embedded 64-bit `state_hash_hex` checksum and structural invariant validation (acyclic container parent graph, depth `< 2`, non-negative coin/weight/count, unique item keys, valid equipment/container references).

---

## 2. Automated Headless Gate Results (`tests/test_m5_crafting.gd`)

Executed **twice** in separate Godot 4.8-beta5 headless processes (`godot --headless --path spikes/m5_crafting --script res://tests/test_m5_crafting.gd`):
- **Run 1**: `38/38 PASS` (`exit 0`), `LEDGER_STATE_HASH=9b3f5a775b5a647b`
- **Run 2**: `38/38 PASS` (`exit 0`), `LEDGER_STATE_HASH=9b3f5a775b5a647b` (cross-process bit-identical)
- **`python tools/datalint/datalint.py data`**: `229 files; 0 errors, 0 warnings, 0 info` (`exit 0`)
- **`python tools/m4_check/check_m4.py --strict`**: `0 errors` (`3 warnings, 8 info`, unchanged baseline, `exit 0`)

| Gate | Checks | Result | What Was Verified (+ Negative Controls) |
|---|---|---|---|
| **C1** | 6 / 6 | **PASS** | 16/16 `data/crafting/*.json` + 6 theme files + `loot.json` (121 items, 45 hoards) load with 0 missing refs; R104 materials (`verdigris`, `tarnish`, `milk`, `tallow`, `char`) resolved in `data/magic/materials.json`; **7/7 `examples.json` parity exact** (heat, precision, 15 axes, essences, stats, quirks); **37/37 `npc_profiles.json` biomes exact (333/333 fields)**; 8-product Settlement `CraftProfile`; neg controls: corrupt material, corrupt base, corrupt part material & illegal `(st.forge, hs.peat)` fail cleanly. |
| **C2** | 6 / 6 | **PASS** | Physics ordering `steel > bloom > bog > copper` on hardness (`1.258 > 1.061 > 0.947 > 0.550`), edge & `dmg_mult`; mass ordering `gold (2.07 kg) > copper (1.13 kg) > steel (1.04 kg) > bone (0.40 kg)`; quench monotonicity `air < fat(tallow) < oil < water < brine` on hardness (`1.178 < 1.262 < 1.276 < 1.374 < 1.416`) & brittle; additive overdose (`purity 0.662 -> 0.530`, `brittle 0.147 -> 0.226`); armour ordering (`steel 0.827 > bronze 0.793 > leather 0.327`); repeatable `CRF_Variance` (`q=162`, delta `+4`, quirks untouched); neg controls: zero/negative shares, unknown quench/heat source & `folds=99` rejected. |
| **C3** | 6 / 6 | **PASS** | Fenfolk peat-smoked eel (`harmony 0.795` vs wellfolk `0.676`, `600 d`, `smoked_peat`); pepper stew (`buff.fed` + `buff.warming`, underdone `tox 0.20`, burnt `bitter 0.45`); spoilage ordering `open(0) < crock(99) < salt_box(203) < ice_house(248)`; R104 `base.milk` folk remedy (`Healing draught (milk)`, `milk` liquid `d=1.03`, `pot 0.097`, `tox 0.023`, `141 d`); Fire flask (`heat pot 0.226`, `1.5x` burst) & R104 `q.fat` tallow quench (`melt 45 C -> lamp_oil`); neg controls: `base.holy_water` curdles on `reagent.grave`, `>4` inputs, unknown base/ingredient rejected. |
| **C4** | 6 / 6 | **PASS** | Full 9-event chronological provenance (`forged -> quenched -> named -> slayed -> promoted -> damaged -> corroded -> repaired -> traded`, `hash=2c4b7734350a59f4`); R104 corrosion targets (`copper -> verdigris`, `silver -> tarnish`); neg control: `broken` (`0` hits) item rejects repair; `LootRoller` bit-identical `dragon_hoard` (`3` heirlooms, `444 cp`) & `goblin_hoard`, bad hoard rejected; NPC loadout wealth scaling (`alpine poor q=150 < noble q=172`); bounded promotion cap (`cap=3` LRU demotes oldest while keeping history). |
| **C5** | 5 / 5 | **PASS** | Slot 0 forging/cooking/alchemy/looting/equipment/containers (bulky greatsword rejected from `ct.pack`, nesting depth `>2` rejected, 3× NPC craft observation unlocks pattern) leaves **Slot 1 & Slot 2 hashes 100% untouched** (`s1=b9a5f6a9bf658fb8`); Slot 0 -> Slot 1 transfer preserves Slot 2 isolation; `leave_player(1)` blocks further commands; static lint reports **0 player-singleton hits** and **0 unseeded RNG hits** across `core/`, `crafting/`, `tools/`. |
| **C6** | 2 / 2 | **PASS** | Full 2-slot JSON save/load round-trip into fresh `ItemLedger` reproduces bit-identical `state_hash` (`9b3f5a775b5a647b`), `slot_hash(0)` (`d1c0ebd0e8a4377e`), `slot_hash(1)` (`d43817f85172a919`), and every item's `item_hash()` + chronological history; neg controls: malformed JSON, tampered checksum, tampered coin value, bad `schema_version`, and corrupt item record all rejected cleanly. |
| **C7** | 7 / 7 | **PASS** | Non-example formulas (`alloy.electrum`, `alloy.crucible`, `differential`, `inlay`, `etch`, `work_hammer` non-hardenable gating, ranged `wood.yew` longbow `bow_draw_mult=1.14x` & `supple`, thrown javelin, polearm `compute_fit`, disjoint `work_c` penalty); adversarial hardening across Forge/Cook/Alchemy (`shares != 16`, duplicates, `NaN`/`Inf`, `-20 C` cooking = `underdone`, non-Dictionary crash guards, cold-station bypass, fuel blade, illegal station/method); Ledger command atomicity (failed cmds keep tick & hash untouched), duplicate-join & negative-coin guards, equipped transfer clearing `main_hand`, structural snapshot rejection of circular containers / negative coin / wrong types, empty `"none"` hoard & distinct `CraftRng` `NaN`/`Inf` hashes. |

*Note on `examples.json` `value_mult` for Examples A & B:* In `data/crafting/materials.json`, `add.silver_dust` carries `tier: 1`, so `max(tier) = 1` matches all 37 `npc_profiles.json` biome rows (`alpine`: `value_mult = 0.97` exact). `examples.json` Examples A & B authored `value_mult` (`1.458` / `1.566`) using `tier_mult = 1.8` (reflecting `noble.silver` tier 2) before `npc_profiles.json` was regenerated for v1.1; all other fields across all 7 examples (heat, precision, all 15 property axes, essences, `dmg_mult`, `durability_mult`, `mass_mult`, `mass_kg`, `quality`, `band`, `light_damage`, `durability_hits`, and `quirks`) match 100% identically with zero special cases.

---

## 3. Sample Derived `CraftProfile` Outputs

### 3.1 Forged Weapons (Verified Parity Against `examples.json` & `npc_profiles.json`)

| Case | Inputs & Process | Heat / `W` / `p` | Hard / Edge / Brit / Sanc | Quality | Stats (`dmg`, `dur`, `mass`) | Quirks |
|---|---|---|---|---|---|---|
| **Ex A** (Fen Arming Sword) | `ferrous.bog` 15/16 + `add.silver_dust` 1/16 · charcoal, oil, straw, 3 folds | `1140 C` / `0.880` / `0.516` | `0.947` / `0.511` / `0.220` / `+0.100` | `158` (`common`) | `18.7` (`x1.040`), `357` hits, `1.01 kg` | `cold_short`, `rusts_fast` (+ `holy_edge` near-miss) |
| **Ex B** (Hallowed Fen Sword) | `ferrous.bog` 14/16 + `add.silver_dust` 2/16 · charcoal, `q.holy_water`, blue, 3 folds | `1140 C` / `0.880` / `0.516` | `0.969` / `0.511` / `0.187` / `+0.356` | `158` (`common`) | `18.7` (`x1.042`), `372` hits, `1.01 kg` | `holy_edge`, `rusts_fast` |
| **Ex D** (Guild Carburised Longsword) | `bloom` 11/16 + `deep` 2/16 + `carbon` 2/16 + `lime` 1/16 · coal, brine, straw, 8 folds | `1220 C` / `0.840` / `0.848` | `1.323` / `0.788` / `0.322` / `0.000` | `219` (`fine`) | `26.3` (`x1.159`), `638` hits, `1.27 kg` | `pattern_bloom` |
| **Ex E** (Star-Iron Dragonfire Greatsword) | `ferrous.meteoric` 15/16 + `add.ember_dust` 1/16 · dragonfire (`1590 C`), drake blood, blue | `1590 C` / `0.768` / `0.714` | `1.331` / `0.755` / `0.099` / `+0.036` | `190` (`fine`) | `34.8` (`x1.151`), `911` hits, `2.60 kg` | `ember_veined`, `pattern_bloom` |
| **Ex F** (Knapped Obsidian Knife) | `glassy.obsidian` 16/16 · `st.knapping_stone` (cold method) | `null` / `1.000` / `0.600` | `1.600` / `0.990` / `0.920` / `0.000` | `186` (`fine`) | `11.8` (`x1.212`), `143` hits, `0.13 kg` | `brittle_warning`, `razor` |
| **Ex G** (Bronze Spearhead) | `cuprous.copper` 14/16 + `cuprous.tin` 2/16 · wood fire, water, 4 folds | `840 C` / `0.780` / `0.526` | `0.864` / `0.535` / `0.133` / `0.000` | `166` (`fine`) | `22.5` (`x1.042`), `531` hits, `1.80 kg` | *(none)* |
| **Steppe Tallow Sabre (R104)** | `ferrous.bloom` 16/16 · `hs.dung`, `q.fat` (`tallow`), straw, 1 fold, `st.bloomery` | `921 C` / `0.800` / `0.530` | `1.041` / `0.548` / `0.145` / `0.000` | `149` (`common`) | `19.6` (`x1.033`), `405` hits, `0.98 kg` | *(none)* |

### 3.2 Cooking & Alchemy Derived Outputs

| Domain | Recipe | Key Derived Properties | Buffs / Effects / Quirks |
|---|---|---|---|
| **Cooking** | Fenfolk Smoked Eel (`dish.cured`, `cook.smoke`, `fish.fatty` + `salt`, `hs.peat`, `st.smokehouse`) | `q=205 (fine)`, `harmony=0.795` (`fenfolk`) vs `0.676` (`wellfolk`), `spoil_days=600`, `nutr=0.70`, `fat=0.61` | `smoked_peat` (`bitter 0.15`, `pungent 0.19`, `savoury 0.91`) |
| **Cooking** | Clanfolk Pepper Stew (`dish.stew`, `cook.boil`, `meat.game` + `root_veg` + `spice.hot`, `98 C`) | `q=205 (fine)`, `doneness=done`, `harmony=0.787`, spoilage after 6d @ 20 C: `open 0` < `crock 99` < `salt_box 203` < `ice_house 248` | `buff.fed` (`stam x1.12`), `buff.warming` (`-11.3 C` cold offset) |
| **Alchemy (R104)** | Folk Remedy (`base.milk` + `herb.bitter` + `honey`, `alch.steep`, `drink`) | `milk` resolved (`liquid`, `d=1.03`), `dominant=healing`, `potency=0.097`, `toxicity=0.023`, `stability=0.338`, `shelf=141 d` | `healing` regen + bleed stop; `milk_soothing`, `folk_remedy_milk_base` |
| **Alchemy** | Fire Flask (`base.oil` + `reagent.ember` + `spice.hot`, `alch.distil`, `throw`) | `dominant=heat`, `potency=0.226`, `volatility=0.60`, `burst_radius_mult=1.5x`, `shelf=230 d`, `legality=utility` | Throw op: `paints lamp_oil r2 + add_heat 400 C (fire flask)` |

---

## 4. Windowed UI Capture Verification (`crafting_ledger_capture.png`)

- **Command**: `godot --path spikes/m5_crafting --fixed-fps 30 --script res://tools/capture_crafting_ui.gd`
- **Output**: `spikes/m5_crafting/results/crafting_ledger_capture.png` (`1600 × 900` RGB8 PNG).
- **Visual inspection summary**:
  - Verified directly via image inspection across all three columns and top header bar.
  - Zero overlapping text, zero clipped borders, cleanly aligned tabular columns, crisp high-contrast typography on dark slate panels.
  - Displays 100% live derived data (zero hardcoded display strings): Forged Fenfolk arming sword `CraftProfile` with real curated `palettes.json` swatches, 5-pip bars, combat/MatterSim stats & quirks; 4 regional `npc_profiles.json` biome swatches; 9-event chronological provenance timeline (`FORGED -> QUENCHED -> NAMED -> SLAYED -> PROMOTED -> DAMAGED -> CORRODED -> REPAIRED -> TRADED`); Cooking dishes with 6-flavour bars, harmony & closed-form spoilage; Alchemy cards highlighting R104 `base.milk` & `q.fat` (`tallow`); deterministic `dragon_hoard` / `goblin_hoard` loot rolls; Slot 0 inventory (all 7 items visible), equipment, containers & journal; and Slot 1 / Slot 2 multiplayer isolation, live `7/7` example & `37/37` biome parity badge, and bit-identical JSON save/load checksum badge (`52fad6faab76a38f`).
