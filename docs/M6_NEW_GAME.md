# M6 Track 1 — New Game UI, Live Forecast Validation, Watch Mode & Jump-In Spawn Picker

*Branch: `m6/new-game-and-watch` | Spike: `spikes/m6_new_game/` | Contract: `docs/GAME_PLAN.md` (§5, §6 M6), `docs/MULTIPLAYER_READY.md`, `docs/SIM_CONTRACT.md` v0.4*

---

## 1. Overview

M6 Track 1 (`M6_NEW_GAME_WATCH`) proves the complete pre-play and spectate-to-jump-in loop directly against the live `Chronicle` + `ChronicleView` C++ GDExtension DLL (`spikes/m6_new_game/bin/`):

1. **Schema-Generated New Game Config & Live Forecast Validator (`spikes/m6_new_game/new_game/schema_config.gd`)**:
   - Dynamically parses `data/config/schema.json` (**275** knobs across **25** groups, **3** tiers, **10** schema types: `bool`, `int`, `float`, `enum`, `set`, `int_range`, `weights`, `biome_set`, `seed`, `macro`, plus **24** validation rules) and `data/biomes/_index.json` (**37** biomes).
   - Loads all **6** canonical presets from `data/config/presets/*.json` (`old_empire`, `shattered_provinces`, `free_cities`, `frontier_colonies`, `daggerfall_classic`, `dark_age`) resolving `inherits` chains cleanly.
   - Generates the complete New Game UI widget tree dynamically from the parsed schema with **zero hardcoded knob lists** (verified in Gate N1 by registering a synthetic 276th knob and observing automatic 276/276 widget generation).
   - Provides preset switcher, tier/group/search filters, live override diff counter, `[MOD]` & `[EXPERIMENTAL]` badges when values fall outside `supported_range` (or `world.size = "custom"` with experimental `world.size_km`), UI `macro` expansion (`politics.realm_structure`) without leaking macro keys into Chronicle overrides, and atomic JSON export/import (`format: "realm-config"`).
   - Runs **Live Forecast Validation** via `Chronicle.create_with(preset_path, seed, schema_path, sets)` + `Chronicle.get_rule_report()`, surfacing real fired rules (`error`, `warn`, `adjust`, `info`), auto-clamps (`R05_massive_settlements`), derived metrics (`$world.edge_km`, `$world.area_km2`, `$settlements.expected`, `$biomes.enabled_surface_count`, `$biomes.climate_coverage`), and experimental warnings.

2. **Watch Mode Engine, Event Cards & 3-Preset Story Analyzer (`spikes/m6_new_game/new_game/watch_mode.gd`)**:
   - Connects directly to the live `Chronicle` DLL, rendering all three live map modes from `Chronicle.render_map(mode)` into `ImageTexture`:
     - `mode = 0`: **Political** (realm-tinted borders + terrain)
     - `mode = 1`: **Terrain** (biome elevation raster)
     - `mode = 2`: **Provinces** (province partitions)
   - Draws live armies, moving caravans, population-scaled settlement markers with fire/famine/siege indicators, collision-free town labels, and a sorted Living Realms legend.
   - Provides timeline step controls (`Pause/Play`, `+1y`, `+5y`, `+10y`) and live **Chronicle Event Cards** (`events_since`) with formatted calendar dates, `why()` causal chains, and deterministically rendered **96×64 procedural voxel biome/settlement heraldic postcards** (pure integer math, zero external assets, zero unseeded RNG).
   - Implements the **M6 3-Preset Story Differentiation Analyzer** (`compare_presets`) comparing `old_empire`, `dark_age`, and `free_cities` over 40 simulated years from the same seed.

3. **Multiplayer-Ready Jump-In Spawn Picker (`spikes/m6_new_game/new_game/spawn_picker.gd`)**:
   - Strictly obeys `docs/MULTIPLAYER_READY.md`: **zero player singletons**; all settlement selections, generated backgrounds, and join receipts are keyed per `player_slot` (`0..254`).
   - Inspects the live watched world via `Chronicle` + read-only `ChronicleView` (`get_settlements`, `get_provinces`, `get_realms`, `get_site_descriptor`, `view().prices()`, `view().get_active_situations()`, `get_notables`, `events_since`) to produce a rich settlement dossier (biome, culture, population, food security, unrest, active situations, 8-good market prices, recent history).
   - Deterministically generates **4–5 rich character backgrounds** per `(settlement_id, player_slot)` — History-Forged, Market/Craft (live 8-good prices), Culture/Biome Kin (real local notables), Local Calling (live unrest/prosperity), plus optional **Adopt Existing Notable** (`adopt_person != 0`) — with unique character names per slot column, starting coin/gear/skills, social ties to real notables, zero unseeded RNG, and zero unresolved template tokens.
   - Executes `Chronicle.player_join(slot, settlement_id, adopt_person)` cleanly and commits via P0 tick verification for independent Slot 0 and Slot 1 spawns with zero cross-slot leakage.

---

## 2. M6 3-Preset Story Differentiation Proof (Seed 1, 40 Simulated Years)

All three worlds run from the exact same seed (`1`) for `40` simulated years via live `Chronicle.create_with()` + `run_years(40)` + `render_map(0)`:

| Metric | `old_empire` (The Old Empire) | `dark_age` (Dark Age) | `free_cities` (Free Cities) |
|---|---|---|---|
| **Year-40 State Hash** | `0x17f794c2ec8e110f` | `0x991ca8df4f20c745` | `0xa6dc90a785f6313d` |
| **Political Map (`render_map(0)`)** | `250×250` (`1f9385ed21735930`) | `250×250` (`eecd4d5337820439`) | `188×188` (`faa8f3cac0c94050`) |
| **Realms (Start → Year 40)** | `3 → 1` (Empire of Zanilstead) | `2 → 1` (Empire of Zanilstead) | `4 → 1` (Kingdom of Bramoias) |
| **Settlements / Total Pop (Avg)** | `40` towns / `27,881` (avg `697`) | `20` towns / `9,748` (avg `487`) | `14` towns / `15,327` (avg `1,095`) |
| **Total / Major Chronicle Events** | `8,896` total (`26` major) | `4,615` total (`82` major) | `3,803` total (`42` major) |
| **War & Battle Events** | `13` | `69` | `118` |
| **Fire / Disaster Events** | `182` | `167` | `115` |
| **Famine & Plague Events** | `43` | `38` | `24` |
| **Trade & Growth Events** | `435` | `224` | `206` |
| **Diplomacy & Peace Events** | `313` | `165` | `156` |
| **Succession & Crown Events** | `921` | `496` | `394` |

### Pairwise Divergence Matrix (+ Identical-Twin Negative Control)

| Comparison | Hash Distinct | `render_map(0)` Pixel Diff | Profile Distance | Distinct Story |
|---|---|---|---|---|
| `old_empire` vs `dark_age` | `true` | `3,596 px` (`5.75%`) | `1.2470` | **PASS (`true`)** |
| `old_empire` vs `free_cities` | `true` | `60,842 px` (`97.35%`) | `1.2244` | **PASS (`true`)** |
| `dark_age` vs `free_cities` | `true` | `60,842 px` (`97.35%`) | `0.7169` | **PASS (`true`)** |
| *Negative Control:* `old_empire` vs `old_empire` | `false` | `0 px` (`0.00%`) | `0.0000` | **PASS (`false`, bit-exact)** |

---

## 3. Automated Headless Gate Suite (`N1–N5`)

Result: **26 / 26 PASS** across two independent headless OS processes with identical deterministic digest **`c6bae03445aa6fa5`**.

| Gate | Checks | Scope & Negative Controls |
|---|---|---|
| **N1** | `8 / 8` | Dynamic parse of all 275 knobs / 25 groups / 24 rules / 37 biomes / 6 presets; 100% (275/275) schema-generated UI widget coverage + 276th synthetic knob zero-hardcode dynamism proof (including dynamic `Basic (30)` tier count); `[EXPERIMENTAL]` badge trigger & clear; UI macro expansion; 28/28 invalid knob/type/NaN/Inf/boundary-epsilon/range/option/preset/dynamic-knob mutations + malformed schema/biomes JSON + reordered weights equality verified cleanly. |
| **N2** | `5 / 5` | Live `Chronicle` + `ChronicleView` registration; all 6/6 presets pass `create_with()` + `get_rule_report()` with 0 errors and populated derived metrics; live `warn` rules (`R01_stagnant_empire`, `R02_town_inferno`), live `adjust` auto-clamp (`R04_massive_world` + `R05_massive_settlements`), blocking `error` negative controls (`R06_too_few_biomes` including empty `biomes.enabled = []`, `R11_no_factions_ever`), empty `set` handling (`politics.succession_laws = []`), and negative seed / invalid `preview_years` guards. |
| **N3** | `5 / 5` | All 3 Watch Mode map modes (`Political`, `Terrain`, `Provinces`) distinct & non-empty; 3-preset 40y exit gate (`old_empire` vs `dark_age` vs `free_cities`) with 3 distinct hashes, map textures, and event/economy profiles; non-empty event cards with `why()` chains and 96×64 voxel postcards; identical-preset negative control (`0` pixel diff, `0.0` distance, `distinct=false`); 20/20 Watch Mode adversarial guards (preset path traversal `../schema`, non-Chronicle/uninitialized attach, negative/zero/huge/int64-overflow `step_years` & `step_days`, invalid `render_map` modes, non-square & empty-byte map diff safety). |
| **N4** | `6 / 6` | Live settlement roster with all 296/296 living notables (`get_notables(0)`) & 8-good prices; 5 backgrounds generated for Slot 0 (`Galormar`) and 5 for Slot 1 (`Selomar`) with 0 unresolved tokens and 0 cross-slot leakage; 2-player `Chronicle.player_join` isolation verified; bit-exact deterministic background generation across 2 independent runs (`865046977e55a2d3`); Adopt-Notable (`adopt_person != 0`) join verified (`Odo of Caeliven`, `person_id=118622009727903658`) + 9/9 invalid/already-adopted/nonexistent `adopt_person`, non-Chronicle/uninitialized object, and pending double-join (`advance_sim=false`) attacks rejected cleanly; static lint across all 7 GDScript files (`0` player singletons, `0` unseeded global RNG). |
| **N5** | `2 / 2` | Bit-identical JSON export/import round-trip across 6 multi-type overrides (`world hash = 0xe395d6d7c79515d9`); 31/31 adversarial inputs (malformed JSON, incompatible `schema_version`, huge/float/bool/negative seeds, macro overrides, `int_range` `lo > hi`, unknown presets/knobs, negative/out-of-range slots, invalid settlement IDs, duplicate joins, invalid map modes, null Chronicle, empty event line) rejected cleanly with 0 state corruption and 0 script errors. |

---

## 4. Windowed Forward+ UI Captures (`1600×900`)

Both screenshots were captured under Vulkan Forward+ via native `1600×900` `SubViewport` (`spikes/m6_new_game/tools/capture_m6_ui.gd`) and visually verified:

- `spikes/m6_new_game/results/m6_new_game_and_watch.png`: Schema-generated New Game panel (6 presets, 275-knob dynamic widget list with `[MOD]` & `[EXPERIMENTAL]` badges, live Chronicle `create_with()` + `get_rule_report()` Forecast panel firing `R02_town_inferno`, `R04_massive_world`, and `R05_massive_settlements` auto-clamp) paired with live Watch Mode (`shattered_provinces` Year 12 Political map with realm borders, armies, sieges, non-overlapping settlement labels, Living Realms legend, 5 Chronicle Event Cards with 96×64 voxel postcards & `why()` causes) and the full-width M6 3-Preset Story Comparison strip.
- `spikes/m6_new_game/results/m6_spawn_picker.png`: Jump-In Spawn Picker on the watched 40-year `old_empire` world showing the Live Settlement Roster (biome, culture, pop, food security, unrest, dearest/cheapest prices, `SLOT 0 SPAWN` / `SLOT 1 SPAWN` tags), independent side-by-side **Player Slot 0 (Host) @ Galormar** and **Player Slot 1 (Co-op) @ Ashilwyn** background pickers with committed `Chronicle.player_join` receipts and live 8-good market comparison strip.

---

## 5. Reproduction Commands

### Prerequisite on a fresh checkout (without `.godot/`)
```powershell
& "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe" --headless --path spikes/m6_new_game --import
```
*(Required once so Godot builds `.godot/extension_list.cfg` and registers the `Chronicle` + `ChronicleView` GDExtension classes.)*

### Run Automated Headless Gate Suite (`N1–N5`)
```powershell
& "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe" --headless --path spikes/m6_new_game --script res://tests/test_m6_new_game.gd
```

### Render Windowed Forward+ `1600×900` UI Captures
```powershell
& "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe" --path spikes/m6_new_game --fixed-fps 30 --script res://tools/capture_m6_ui.gd
```

### Repo Validation Lints
```powershell
python tools/config_lint.py .
python tools/datalint/datalint.py data
python tools/m4_check/check_m4.py --strict
```
