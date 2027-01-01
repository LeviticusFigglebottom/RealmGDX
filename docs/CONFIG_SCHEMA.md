# REALM config schema

*Status: v2 (schema_version 2), 2026-12-10; changes in §15. Implements GAME_PLAN §5 (New Game flow, presets, schema, validation) and principle P7. Binding owner decisions (GAME_PLAN §8) are marked **[owner #n]** in the knob tables. The data lives in `data/config/`; this document explains it. The knob, stream and rule tables in §11–§13 are generated from `data/config/schema.json`, so they match the data.*

---

## 1. Decision: plain JSON plus a schema written in JSON

**Decision.** Every config file is plain UTF-8 JSON. The schema is itself a JSON document (`data/config/schema.json`) in a small dialect that resembles JSON Schema, described here. We do **not** use Godot `.tres`/`Resource` files.

| Option | Why not / why |
|---|---|
| Godot `.tres` | C++ Chronicle (`chronicle_cli`, headless CI soaks) would need Godot's resource loader or a second parser. Diffs are noisy and resource UIDs churn. Rejected. |
| Full JSON Schema (draft 2020-12) | Too general. We need `tier`, `read_by`, `supported_range`, `affects` and stream mapping, which are not validation keywords, and a full validator is heavy in both C++ and GDScript. Rejected. |
| **Plain JSON + our dialect** | `JSON.parse_string` in GDScript, a small single-header parser in C++ (json.hpp-class, vendored in `gdx/thirdparty`), `json` in Python tools. One file serves the UI generator, the sim, the save header and CI lint. **Chosen.** |

**Determinism note (§3.4).** The sim never reads a JSON float directly. At load, Chronicle converts every numeric knob from its **decimal text** to 16.16 fixed point with exact integer rounding (`round_half_even(decimal × 65536)`). It does not use `strtod` followed by a cast, so MinGW and MSVC builds read identical bits. GDScript-only knobs (UI, camera, combat feel) may use floats.

## 2. Files

```
data/config/schema.json                 every knob, group, system, RNG stream, derived value and validation rule
data/config/presets/<id>.json           6 presets (sparse overrides + inheritance)
data/config/examples/*.json             saved "Custom" configs (examples of the save-header format)
data/biomes/*.json                      biome registry (docs/BIOMES.md), referenced by biomes.* knobs
tools/config_lint.py                    lint: schema, presets, examples, biomes, RNG principle, raw-rand scan,
                                        schema <-> SIM_CONTRACT stream/knob cross-check (L10, L11), knob scope
                                        and enum presets (L12-L14), cross-file data rules (L15-L27, §6.1)
tools/config_docs.py                    regenerates §11-§13 of this file from schema.json (--check for CI)
```

GAME_PLAN §5.3 named the path `data/core/config_schema/`; `data/config/` replaces it (GAME_PLAN, SIM_CONTRACT and STYLE_RULES were updated to match in the M0 review).

Run the lint with `python -I tools/config_lint.py` from the repo root. It exits 1 on errors, and CI gates on it.

## 3. Knob declaration

Each entry in `schema.json → knobs[]`:

| Field | Req | Meaning |
|---|---|---|
| `key` | yes | `group.name`, unique. The first segment is a namespace; `group` is the UI group. They usually match, but e.g. `magic.fire_spread_in_towns` sits in the **fire** group and `content.*` sits in **tone**. |
| `type` | yes | `bool`, `int`, `float`, `enum`, `set`, `int_range`, `weights`, `biome_set`, `seed`, `macro` (see `schema.json → types`). |
| `default` | yes | Value used when no preset or override sets it. **The defaults are The Old Empire preset** (§8). |
| `range` | num/range/weights | Hard bounds. Out-of-range input is rejected and clamped in the UI. |
| `supported_range` | optional | The tested sub-range. Values outside it are allowed but get the **experimental** badge (GAME_PLAN §5.3 "honest scope"). Basic knobs are fuzzed only inside it. |
| `options` / `values` | enum/set | Allowed names. `values` maps a name to the number systems consume (e.g. `monsters.pressure: high → 1.6`). |
| `unavailable` | optional | Options declared for the future, shown greyed out and rejected by lint (e.g. `combat.style: arcade`, `politics.succession_laws: theocratic`). |
| `tier` | yes | `basic` (front screen, about 25 knobs), `advanced` (auto-generated tab), `hidden` (dev/perf). |
| `group` | yes | UI group id (`schema.json → groups`). |
| `read_by` | yes | Systems that read it (`schema.json → systems`). This is the "which system reads it" contract: a system may read only knobs that list it. |
| `doc` | yes | One line for the tooltip, the save page and the chronicle's "world settings" page. |
| `unit`, `step` | optional | UI formatting. |
| `owner_decision` | optional | GAME_PLAN §8 row number. The lint refuses to delete these knobs. |
| `theme_scoped` | optional | The value is interpreted by the theme pack (e.g. `people.name_style`). |
| `writes` | macro only | Stops `{at, set{}}`: moving the slider writes concrete knobs (see §5.3). |
| `milestone` | optional | The knob exists but its system arrives later; the UI shows a "coming in …" tag. |
| `live` | optional | `true` = may change during play (SIM_CONTRACT §13.1). Sim-affecting live knobs change through a journaled `SetKnob` command; all others are frozen at world creation. |
| `scope` | optional | v2. `world` (default): host-owned, frozen into the save and the sim's `KnobTable`, part of the hash. `player`: a per-player client preference (camera, combat style, gore, verbosity, crafting complexity…), stored per player slot in the save's `PLYR` chunk, never read by a sim system. `machine`: a performance budget of the machine running it (bubble and MatterSim radii, spell cell caps, quality preset), kept in the user profile. Lint L12/L13; SIM_CONTRACT §13.1 and MULTIPLAYER_READY rule 10. |
| `presets` | optional, `enum` | v2. `{option: {knob: value}}`: choosing that option writes the listed knobs, like a macro stop (e.g. `perf.quality`). Targets must not be `world` knobs (lint L14). An option with no entry (e.g. `custom`) writes nothing. |
| `reach` | yes (lane c-config) | What the player meets of it: `live` (the walkable world reads it: valley, inn, hamlet, combat, or the menu's own history page), `chronicle` (the Chronicle draws on it: the realm's history, map and people), `pending` (nothing yet). New Journey offers a knob only when its reach is `live` or `chronicle` and its tier is not `hidden` (`M6SchemaConfig.is_offered`). Not the same as `live` above, which means "may change during play". Gate: `tools/config_reach/config_reach.py check` (data_tools_ci). |
| `proof` | `reach: live` | `res://` headless tests that show two values of the knob giving two observable results; each must name the knob and be in the core headless list. |
| `reach_waits_on` | optional, `pending` | What the knob waits for before it can be offered (e.g. the paged world). |
| `divides` / `multiple_of` | optional, `int` | Extra integer constraints checked by lint L5: e.g. `time.days_per_season` must divide 360 (the calendar year) and `history.snapshot_interval_years` must be a multiple of 10 (golden decades). |

Validation of values by type: `int_range` is `[min,max]` with `min ≤ max`, both within `range`. `weights` keys must lie in the domain (a fixed list or `biome_registry`) and values within `range`. `set` items must be unique options. `seed` is `"random"` or a u64 written as a decimal or `0x` string, because JSON numbers lose precision above 2^53.

## 4. Reading knobs (API contract)

```
C++   const Knobs& k = chronicle.knobs();   k.fixed("politics.admin_capacity_mult")  -> fx16_16
                                            k.enum_value("monsters.pressure")         -> fx16_16 from values{}
                                            k.option("combat.style")                  -> interned string id
                                            k.range("politics.realm_count")           -> {min,max}
GDScript  Knobs.get("content.gore") -> Variant;   Knobs.value("monsters.pressure") -> float (from values{})
```

- Knob lookups are resolved once at load into a flat table indexed by interned key, so there are no string lookups in hot loops.
- An unknown key is a hard error in debug builds; there is no silent default.
- **A key read in code stands in the schema** (`tools/config_reach/config_reach.py check`, R12). The few that do not yet are in `tools/config_reach/off_schema_keys.json`, each with its reason: a new schema key changes `chronicle/src/knob_ids.h`, whose fingerprint the committed Windows libraries check, so they go in with the next Chronicle rebuild. The list may only shrink.
- `read_by` is enforced in debug builds: `Knobs.get` from a system not listed in `read_by` logs an error. This keeps the "which system reads it" column true.

## 5. Resolution: defaults, presets, Custom

### 5.1 Order

```
resolved = schema defaults  ◄  preset chain (root first)  ◄  player overrides (Custom)  ◄  auto-adjust rules (§7, severity "adjust")
```

- `weights` and `biome_set` overrides **replace** the whole value; they never merge key by key. `biomes.weights` is a multiplier table whose missing ids mean 1.0, so a preset that writes `{blighted_land: 2.5}` changes only that biome.
- Every preset file has `id`, `label`, `pitch`, `inherits` (a preset id or `null`) and `overrides{}`. The chain is at most 4 deep and must be acyclic (lint).
- Exactly one preset has `is_default: true` and **empty overrides**: `old_empire`. The schema defaults *are* the Old Empire, so a new knob's default automatically defines the default world, and there is no second place to forget.

### 5.2 Custom

"Custom" is not a preset file. When the player changes any knob, the setup screen keeps `{preset: <selected>, overrides: {...}}`. That object is the world's **config record**, saved verbatim in the save header (see `data/config/examples/*.json`):

```json
{ "format": "realm-config", "schema_version": 2, "theme": "fantasy", "preset": "daggerfall_classic",
  "overrides": { "world.size": "custom", "world.size_km": 24.0, "combat.style": "directional" } }
```

- The UI badges every overridden knob and offers "reset to preset".
- Switching preset keeps the overrides ("Custom from <preset>").
- Saving a custom config as a user preset writes `user://presets/<name>.json` in the same format, with `inherits` set to the base preset.

### 5.3 Macro knobs

`politics.realm_structure` is the Basic tab's "many small ↔ one empire" slider. It is a **UI-only macro**: moving it writes `politics.realm_count`, `politics.minor_realms` and `politics.max_realm_share` from the nearest `writes` stop at or below its value. Those concrete values are what get saved. The sim never reads a macro, and presets must not set one (lint). This avoids any precedence puzzle between the macro and the concrete knobs.

### 5.4 Schema versioning

`schema_version` goes into every preset, config record and save.
- When loading an older config, unknown keys are dropped with a warning in the load report, and missing keys take the current defaults.
- A knob whose meaning changes gets a **new key**; the old key goes into `schema.json → renamed{}` with a converter. Keys are never re-purposed.
- An **option** that is renamed goes into `schema.json → option_migrations{knob: {since_schema, map{old: new}}}`; loading an older record rewrites the old names (v2: `magic.schools` pyre → heat, rime → cold, tempest → charge, earthcraft → earth, litany → sanctity, so the options are the core substance ids and the theme names them). Old names may not remain options (lint L14).
- `schema.json → requested_aliases{}` records names that design docs asked for but that an existing knob already covers (v2: `start.season` → `time.start_season`). The loader accepts an alias in a config record and writes the target; the schema never declares the alias as a knob.
- v1 → v2 is additive apart from the `magic.schools` options and the `time.start_season` default (now `random`): every v2 knob is appended, so `KnobId`s of v1 knobs are unchanged (`tools/gen_knob_ids.py`), and v1 presets load unchanged. The six presets are stamped `schema_version: 2`; `examples/` stay at v1 on purpose, as migration fixtures.
- The world seed plus a resolved config fully determine worldgen (GAME_PLAN Invariant 1), so the save stores the **resolved** table as well as the record, and an old save keeps its world even after defaults change.

## 6. The "everything RNG is configurable" principle

GAME_PLAN P7/§5.3: *every random choice reads its parameters from one declared schema.* In practice:

1. **All randomness goes through named streams.** Draws use `rng(world_seed, entity_id, stream, tick, n)` (counter-based, §3.4). Data and UI name a stream by its **registry name** such as `worldgen.biome` or `fire.response`; C++ draws with the `Stream` constants (SIM_CONTRACT §4.3) that the registry entry lists in its `enum` field. Each registry entry also states its `side` (`sim`, `planner` or `local`). There is no global RNG.
2. **Every stream is declared in `schema.json → rng_streams[]` and maps to ≥ 1 knob** that shapes its distribution: rate, spread, weights or on/off. A stream with no knob is a hidden constant and is not allowed.
3. **Every biome-local random behaviour** (quirks, POI tables, flora placement, monster tables, weather specials) names its stream and knob in the biome file (`rng_stream`, `knob`). Biome quirks default to `biome.quirks` / `biomes.quirk_intensity`, so one slider can turn every quirk down to neutral.
4. **Local physics randomness** (MatterSim's own tick rng, combat hit variance) is outside the determinism contract (Invariant 2), but it is still a registered stream (`matter.local`, `combat.local`) with knobs, so it is configurable even though it is not reproducible.

### 6.1 Lint rules (`tools/config_lint.py`)

| Id | Rule | Level |
|---|---|---|
| L1 | Each `rng_streams[]` entry lists ≥ 1 knob, and each listed knob exists. | error |
| L2 | Each `rng.stream("…")` / `RngStream("…")` literal in `gdx/src/{chronicle,worldgen,content}` and `game/{sim,worldgen,content}` is registered. | error |
| L3 | No raw `randf()`, `randi()`, `randf_range()`, `randi_range()`, `rand()` or `std::rand` in those directories (GAME_PLAN §5.3). Builders that consume a frozen plan use `plan.seed` through `hash3`/`Flora.rnd`, which is pure hashing and allowed. | error |
| L4 | Each biome quirk's `rng_stream` is registered and its `knob` exists. Each biome's `rng_streams` are registered. | error |
| L5 | Each default, preset override, example override and rule suggestion type-checks against its knob. | error |
| L6 | Values outside `supported_range` produce a warning, which is the experimental badge. | warn |
| L7 | Presets: exactly one default, it has empty overrides, inheritance is acyclic and ≤ 4 deep, and no macro keys. | error |
| L8 | Rules reference only real knobs, `.min`/`.max` of `int_range` knobs, or declared `$derived` values. | error |
| L10 | Each `Stream` constant in SIM_CONTRACT §4.3 is listed in exactly one registry entry's `enum`; every `enum` item exists in §4.3; `chronicle/src/streams.h` declares only §4.3 constants; `sim`/`planner` entries must list constants. | error |
| L11 | Every knob and registry name in SIM_CONTRACT §13.3 exists in `schema.json`. | error |
| L12 | v2: `scope` is `world`, `player` or `machine`. | error |
| L13 | v2: a `player`/`machine` knob is not read by a sim system (`chronicle.*`, `worldgen`, `director`, `crafting`); only world knobs enter the `KnobTable` and the hash. | error |
| L14 | v2: enum `presets` name real options and type-check, and never write `world` knobs; `option_migrations` map old names (no longer options) onto real options; `requested_aliases` point at real knobs and are not knobs themselves. | error |
| L15 | Stream constants and values are unique in SIM_CONTRACT §4.3 (error); a data `constant`/`proposed_value` pair that disagrees with §4.3 (error); another doc quoting a constant with a different hex value (warn). | error / warn |
| L16 | Every stream reference in data (`stream`, `rng_stream`, `handoff_stream`, `reward_stream`, `exposure_stream`, `callback_stream`, `constant`, `rng_streams[]`, culture `rng.streams{}`) names a registry entry or a §4.3 constant. Monster `sim_responses` streams are `MON_*`. | error |
| L17 | Policy tags (`law.policy_bias` keys, structures `policy` lists, `_vocab.policy_surfaces` keys) are in `cultures/_shared.json → policy_tags`. (Guild-internal policies in `magic/guilds.json` are a different vocabulary.) | warn until the data debt in §15 is cleared, then error |
| L18 | No trait-weight `judges` map outside `dialogue/deed_surfacing.json → judgement`. | error |
| L19 | Deed kinds used in data (`deed.<Kind>`, `deed`/`deeds` values) are SIM_CONTRACT §10.1 `DeedKind`s and have a judgement row; every judgement row is a contract kind (error). Contract kinds with no row yet (except `BuildingDamaged`, `Death`) warn. | error / warn |
| L20 | Material definitions (`monsters/materials.json`, `magic/materials.json`, crafting `matter.props`) use only `MatterSim.define_material` keys (parsed from `gdx/src/matter_sim.cpp`), plus `doc`, `name`, `id`, `role_tags` and `_`-prefixed notes; density < 25 g/cm³. | error |
| L21 | `weak`/`resist` keys are substances, damage types (`cut`, `pierce`, `crush`) or `special_weakness_tags` / `bane_*`, never weapon families; every species has a biome `monsters[]` row or a `spawn_rows.json` row. | error |
| L22 | `request.beat.<id>` symbols name a story or dark template (warn: a miss falls back to `text_templates`); clock-ladder `request.*` surfaces are grammar symbols (error); `bark.*`/`rumour.*` surfaces without a symbol warn. | error / warn |
| L23 | Fragment floor: the frequently heard symbols (`bark.guard.patrol`, `bark.hawker`, `bark.idle.merchant`, `bark.idle.guard`, `request.offer`, `request.kind.{shortage, feud, threat, debt, missing_person}`) have ≥ 8 surface forms, counting `#symbol#` delegation. | error |
| L24 | Voice tags on grammar forms are in `dialogue/voice.json → tag_set`. | error |
| L25 | Defeat outcome tables only in `combat/defeat.json`; `situation_kind` values are contract kinds (error), `situation` prose that starts with a non-kind warns; `quests/situation_kinds.json` `core_index` matches SIM_CONTRACT §6.11; no `trait_means` or `proportions` in theme packs. | error / warn |
| L26 | Every `knob`/`knobs`/`rate_knob` reference in data exists in the schema. | error |
| L27 | `culture.enabled` options equal the `people` culture files in `data/cultures/`. | error |
| L9 | (CI, M6) Every knob must change something visible in a contact sheet or a 50-year soak, or it is demoted to `hidden` (§5.3). Implemented as a knob-sweep job that diffs soak metrics and captures. | warn |
| — | Contact-sheet gate (DESIGN_DATA_INDEX §7): no two settlement identity sentences in a generated valley match. Needs planner output; lands with the M4 settlement planner, not in this lint. | (M4) |

Current result (v2 integration pass, 2026-12-10: 275 knobs, 101 streams covering all 125 contract constants, 220 data files, 764 stream references, 41 deed kinds, 600 grammar symbols, 28 code files scanned): **0 errors, 23 warnings**. Warnings: the two deliberately experimental values in `examples/custom_massive.json`; six DeedKinds without a judgement row yet (Poison, Poach, Pickpocket, Plant, LockPicked, Dig); twelve clock-ladder surfaces without grammar symbols (`rumour.low/mid/high/whisper`, `bark.worried`, `bark.crowd_gathers`); and three data items listed in §15.

## 7. Validation: keeping worlds fun (GAME_PLAN §5.4)

There are four layers:
1. **Static rules**, the `schema.json → rules[]` table in §13. These run live as the player edits.
2. **The forecast run**: a 20-year headless preview on a sub-sampled map that reports dynamism, starvation, faction count and "stagnant"/"collapse" flags.
3. **CI soak metrics**: 20 seeds × each preset × 200 years.
4. **Runtime guards**: the dynamism meter, the situation director and admin capacity.

### 7.1 Rule format

```json
{ "id": "R02_town_inferno", "severity": "warn",
  "when": { "all": [ {"k":"magic.fire_spread_in_towns","op":"==","v":true},
                     {"k":"sim.fire_response","op":"==","v":"none"},
                     {"k":"sim.town_fire_rate","op":">=","v":1.0} ] },
  "message": "Towns can burn with nobody fighting the fire ...", "suggest": {"sim.fire_response":"basic"} }
```

- **Condition grammar:** `{"all":[c…]}`, `{"any":[c…]}`, `{"not":c}`, or a leaf `{"k":key,"op":op,"v":value}`.
  - `op` ∈ `== != < <= > >= in contains`.
  - `k` may be a knob, `<int_range knob>.min|.max`, or a `$derived` value (`schema.json → derived`, e.g. `$world.edge_km`, `$biomes.max_habitability`).
  - `v` may be a literal or another knob key or derived value (e.g. `perf.max_settlements`).
  - The grammar is small enough for a 60-line evaluator in both C++ and GDScript.
- **Severities:**
  - `info` shows a note;
  - `warn` shows a yellow forecast line with a one-click `suggest`;
  - `adjust` silently applies a named `auto` fix and records it in the load report;
  - `error` blocks Generate.

### 7.2 Sane-world invariants the rules encode

- **Something must happen:** R01, R11, R14.
- **Fires must not become a permanent inferno:** R02.
- **The world must not be empty:** R03, R05.
- **Massive worlds must stay cheap:** R04 and R05. Notables are capped by `perf.notable_budget` and settlements by `perf.max_settlements`. Beyond about 8 km, everything outside the player's province runs World tier only.
- **Biomes must exist, be habitable and match the climate:** R06–R09, R20, R24.
- **Clocks must allow travel:** R15.
- **Contradictory toggles get explained:** R12, R13, R17, R18, R21, R23.

## 8. Presets (GAME_PLAN §5.2)

| Preset | File | Inherits | Key overrides (beyond the defaults) |
|---|---|---|---|
| **The Old Empire** (default) | `old_empire.json` | – | none: one realm (+2 minor), max share 0.85, admin 0.6, plots high, wars low→rising, monsters low, magic common, epoch 100 |
| **Shattered Provinces** | `shattered_provinces.json` | old_empire | realms 10–14, share 0.25, admin 1.0, wars high/flat, monsters medium, density 1.2, quests 1.2, epoch 80, dynamism high, bandits many, more warscar and necropolis |
| **Free Cities** | `free_cities.json` | old_empire | small world, density 0.6 with few_large settlements up to metropolis, 4–6 city-states (free_city/council mix), share 0.3, admin 1.2, volatility high, caravans 1.6, guilds many, magic licensed, dungeons 0.6, epoch 120; delta, oasis and coast weighted up |
| **Frontier Colonies** | `frontier_colonies.json` | old_empire | 0 realms at start, colony_founding 2.0, arms level 1.5, independents colonies and free_holds, many_small up to town, wilderness 0.6, monsters high, magic rare, dungeons 1.2, ruins 1.6, epoch 40, younger buildings; deepwood, taiga and jungle weighted up |
| **Daggerfall Classic** | `daggerfall_classic.json` | old_empire | large world, 3–5 realms + 4–8 minor, share 0.45, dungeons 2.0 (depth 2–4), quests 1.5, guilds many, full journal hints, fast travel anywhere |
| **Dark Age** | `dark_age.json` | old_empire | density 0.5, arms level 1.5, 2–4 weak realms, monsters very_high, undead plentiful, magic rare and feared, dungeons 1.5, epoch 150, dynamism high, cold climate, dark places 1.6, dark events 1.5, cults many, fire response basic; blight, necropolis, warscar and witchwood weighted up, blossom vale down |
| **Custom** | (config record) | any | §5.2 |

Values match GAME_PLAN §5.2. Two cells there were prose and are now encoded explicitly. "Low then high" wars became `war_frequency: low` + `war_curve: rising`. "Rare, feared" magic became `magic.prevalence: rare` + `magic.legality: feared`.

## 9. Owner decisions in the schema

| # | Decision | Knobs |
|---|---|---|
| 2 | Camera: both | `camera.default` (first_person default; both are always available) |
| 3 | Whimsical visuals, dark places/events, gore setting | `content.gore` (off/**low**/full), `content.dark_places`, `content.dark_events`, `content.whimsy`. Every dark POI has off/low/full gore variants (BIOMES.md §5). |
| 4 | Game day ≈ 30 min | `time.day_length_min` = 30, `time.travel_compression`, `time.rest_compression` |
| 5 | No permadeath by default | `combat.permadeath` = false, `combat.defeat_outcomes` |
| 6 | Combat style is a player option | `combat.style` = simple \| directional (\| ~~arcade~~ later), `combat.directional_assist` |
| 7 | Size customisable to massive; dozens of biomes | `world.size` up to huge, plus `custom` with `world.size_km` 1–64 (tested 2–8, warn above). `biomes.enabled`, `biomes.weights`, `biomes.target_count` (0 = auto, up to 64), `biomes.patch_scale_km`, `biomes.climate_fidelity`, `biomes.overlay_rate`, `biomes.quirk_intensity`, `world.climate_spread`. The registry has 37 biomes. |
| 8 | Fire burns towns, with visible remediation, plus a setting | `magic.fire_spread_in_towns` (on), `magic.fire_spread_rate`, `sim.fire_response` none/basic/**organised**, `sim.fire_response_delay_s`, `sim.fire_brigade_share`, `sim.firebreak_demolition`, `sim.town_fire_rate`, `sim.rebuild_rate`, `settlement.firebreak_density` |

| 9 | Every gap is valid and is implemented | v2 GAPS knobs: `player.gather_yield`, `monsters.fauna_density`, `player.farm_variance`, `content.lock_rate`, `people.hardship_imprint`, `politics.election_volatility`, `people.disease_virulence`, `tone.audio_variety`, `player.gamble_luck`; `player.needs` gains `full` (hunger plus fatigue; never kills) |
| 10 | Multiplayer later, built for now | knob `scope` (§3): 11 `player` knobs (`camera.default`, `combat.style`, `combat.directional_assist`, `combat.hit_stop`, `combat.helmet_vision`, `content.gore`, `quests.journal_hints`, `dialogue.verbosity`, `monsters.harvest_display`, `crafting.complexity`, `tone.audio_variety`) and 10 `machine` knobs (`perf.*` radii and pools, `magic.cell_cap`, `magic.cells_per_second`, `magic.npc_cast_budget`, `magic.burning_cells_cap`, `perf.quality`). SIM_CONTRACT §20. |
| 11 | Structures, crafting and the friend's mechanics | v2 `crafting` group (15 knobs from `data/crafting/_index.json`, `crafting.complexity` is a player preference), `settlement.district_contrast`, `settlement.seat_grandeur`, `settlement.rural_spread`, `content.history_marks`, `settlement.identity_strength` |

### 9.1 What `sim.fire_response` means on screen

| Level | Visible behaviour (Bubble tier) | Off-screen (World tier) |
|---|---|---|
| `none` | People flee and scream; the owners weep in the ashes. | Abstract fire burns `fuel × spread_rate`; no mitigation. |
| `basic` | Neighbours within about 30 m grab buckets from the nearest well or water, throw water (MatterSim soak plus heat drop) and beat flames with sacks. Timid NPCs flee, Bold NPCs join. | Damage × 0.6. |
| `organised` | The alarm bell rings after `fire_response_delay_s`. A **bucket chain** of `fire_brigade_share` of residents forms from well or river to the fire (a visible line of NPCs passing buckets). Others **wet neighbouring roofs** (Tide casters if any). If the fire jumps twice, the reeve orders a **firebreak**: a building is pulled down with hooks (`sim.firebreak_demolition`). Afterwards a **rebuild drive** runs: scaffolds, a levy or donations, and new buildings in stone if wealth allows. This is history the town remembers (GAME_PLAN §4.11). | Damage × 0.35; a rebuild intent is queued at `sim.rebuild_rate`. |

Every response act is a Deed with a cause: the player can join the chain, which earns reputation, or sabotage the well, which is a crime.

## 10. Biome selection (summary; details in BIOMES.md §3)

1. Worldgen builds temperature and rainfall fields from `world.climate`, `world.climate_spread`, `world.climate_axis` and `world.rainfall`. Elevation comes from `worldgen.height`.
2. For each map cell it scores every enabled, non-overlay biome: envelope fit (temperature, rainfall, elevation, slope, coast, river) × `default_weight` × `biomes.weights[id]`. `biomes.climate_fidelity` blends this with a climate-blind storybook score.
3. Patches of about `biomes.patch_scale_km` are grown from seeds drawn on `worldgen.biome`, with adjacency `prefers`/`avoids` as a bonus or penalty. If `biomes.target_count` > 0, the least-weighted biomes are merged away, or rare enabled biomes are force-seeded, until the count matches.
4. Overlays (oasis, blighted_land, skyshard_reach) are stamped on hosts at `biomes.overlay_rate`. `warscar` appears only where Chronicle records a battle.
5. `underdeep` is the underground layer under every surface biome.

## 11. Knob reference (generated from `schema.json`)

Schema version 2. There are 339 knobs: 32 basic, 275 advanced and 32 hidden (53 flagged *live*, changeable during play). By scope: 292 world, 37 player, 10 machine (§3). Strikethrough options are declared but unavailable.

### How hard it is (`difficulty`)

Fighting, trade and deadlines, each set by itself.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `combat.difficulty` | enum | story \| easy \| normal \| hard \| brutal | `"normal"` | basic | combat, chronicle.monsters | combat.local | Damage/AI scale. *(live)* |
| `quests.clock_speed` | float | 0.25..3.0 | `1.0` | basic | chronicle.quests | quests.clocks | Situation clock speed. |
| `economy.trade_terms` | enum | generous \| usual \| hard | `"usual"` | basic | player | - | What a stall pays a seller, as a share of its own price (ValleySurfaces.TRADE_TERMS): generous 0.85, usual 0.75, hard 0.5. Whatever perks stand beside it, a stall never pays more than nine tenths of what the same buyer would pay it. Never read by the Chronicle. |

### World (`world`)

Map size, shape, terrain and climate.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `world.seed` | seed | `random` or u64 | `"random"` | basic | worldgen | - | Master seed (u64 as decimal or 0x-hex string; 'random' = drawn once at New Game and written into the save). Every RNG stream derives from it via rng(world_seed, entity_id, stream, tick, n). |
| `world.size` | enum | tiny \| small \| medium \| large \| huge \| custom (km) | `"medium"` | basic | worldgen, terrain_fn, perf | worldgen.height, worldgen.provinces | World edge length tier. 'custom' uses world.size_km. **[owner #7]** |
| `world.size_km` | float | 1.0..64.0 (tested 2.0..8.0) (km) | `4.0` | advanced | worldgen, terrain_fn, perf | worldgen.height | Edge length when world.size = custom. Tested 2-8 km; 8-16 km experimental; 16-64 km 'massive' (World-tier-only far away, auto-scaled notable density, performance warning). **[owner #7]** |
| `world.aspect` | enum | square \| wide \| tall | `"square"` | advanced | worldgen | worldgen.height | Map shape. |
| `world.landmass` | enum | continent \| coastline \| inland \| island \| archipelago | `"coastline"` | basic | worldgen | worldgen.height | Where the sea is: continent (sea on all edges), coastline (one long coast), inland (lakes only), island, archipelago. |
| `world.sea_level` | float | 0.0..0.8 (tested 0.05..0.45) | `0.18` | advanced | worldgen, terrain_fn | worldgen.height | Target share of the map under sea water (ignored for inland). |
| `world.mountainousness` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | basic | worldgen, terrain_fn | worldgen.height | Multiplier on biome relief and tectonic uplift. |
| `world.river_density` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | worldgen | worldgen.rivers | Flow-accumulation threshold scale; more = more rivers. |
| `world.lake_density` | float | 0.0..3.0 (tested 0.2..2.0) | `1.0` | advanced | worldgen | worldgen.rivers | Basin fill rate for lakes. |
| `world.climate` | enum | frozen \| cold \| temperate \| warm \| hot (C mean) | `"temperate"` | basic | worldgen, weather, matter | worldgen.climate | Mean temperature band; shifts every biome's placement test. |
| `world.climate_spread` | float | 0.0..3.0 (tested 0.4..2.0) | `1.0` | basic | worldgen | worldgen.climate | How far temperature/rainfall vary across the map. High spread = more distinct biomes; 2.0+ lets glaciers and jungles share a big world. |
| `world.climate_axis` | enum | north_south \| radial \| noise | `"north_south"` | advanced | worldgen | worldgen.climate | Direction of the temperature gradient. |
| `world.rainfall` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | worldgen, weather | worldgen.climate | Rainfall multiplier. |
| `world.resource_richness` | float | 0.25..3.0 (tested 0.5..2.0) | `1.0` | advanced | worldgen, chronicle.economy | worldgen.resources | Scale of resource fields (fertility, ore, fish, timber, stone). |
| `world.wilderness_share` | float | 0.0..0.95 (tested 0.1..0.7) | `0.35` | advanced | worldgen | worldgen.sites | Share of land kept free of founding sites. |
| `world.dungeon_density` | float | 0.0..4.0 (tested 0.3..2.5) | `1.0` | basic | worldgen, content.dungeon | worldgen.poi | Dungeons and lairs per km^2 relative to default (~3.75/km^2). |
| `world.poi_density` | float | 0.0..4.0 (tested 0.3..2.5) | `1.0` | advanced | worldgen, content.poi | worldgen.poi | Biome POI table draw rate (all POIs). |
| `world.province_scale` | float | 0.25..4.0 (tested 0.5..2.0) | `1.0` | advanced | worldgen, chronicle.politics | worldgen.provinces | Average province size multiplier (more = fewer, larger provinces). |
| `world.generator` | enum | classic \| v2 | `"classic"` | advanced | worldgen, terrain_fn | - | Which world generator Chronicle runs. classic = the M1 map (6 biome classes, fbm height, sea on one fixed side). v2 = the worldgen-lane map: landmass shaped from the seed, ridges and valleys, temperature and rainfall, rivers by flow and lakes, registry biomes chosen by climate envelopes (data/biomes), and everything built on it. The default flips to v2 once its pictures are approved (docs/prod/worldgen/AUDIT.md). |

### Biomes (`biomes`)

Which biomes exist and how they are mixed. Registry: data/biomes/.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `biomes.enabled` | biome_set | `all` or biome ids | `"all"` | advanced | worldgen | worldgen.biome | Biome ids allowed in this world ('all' or a list from data/biomes/). Overlay biomes need at least one host. **[owner #7]** |
| `biomes.weights` | weights | 0.0..10.0 | `{}` | advanced | worldgen | worldgen.biome | Per-biome weight multipliers (biome id -> 0..10) applied on top of each biome's default_weight. Missing = 1. **[owner #7]** |
| `biomes.target_count` | int | 0..64 (tested 0..24) | `0` | basic | worldgen | worldgen.biome | How many distinct biomes to aim for (0 = auto: clamp(area_km2 / (patch_scale_km^2 * 1.5), 5, enabled)). Massive worlds with high climate spread reach dozens. |
| `biomes.patch_scale_km` | float | 0.25..8.0 (tested 0.5..3.0) (km) | `1.0` | advanced | worldgen | worldgen.biome | Typical biome region size. |
| `biomes.climate_fidelity` | float | 0.0..1.0 | `0.75` | advanced | worldgen | worldgen.biome | 1 = biomes strictly follow their climate envelopes; 0 = storybook patchwork that ignores climate. |
| `biomes.edge_blend_m` | float | 8.0..256.0 (m) | `48.0` | advanced | terrain_fn, content.flora | worldgen.biome, content.flora | Transition width between biomes. |
| `biomes.overlay_rate` | float | 0.0..4.0 (tested 0.0..2.0) | `1.0` | advanced | worldgen | worldgen.biome | Frequency of overlay biomes (oasis, blight, skyshard anomaly; warscar is event-driven). |
| `biomes.quirk_intensity` | float | 0.0..2.0 | `1.0` | advanced | worldgen, matter, weather, player, chronicle.history | biome.quirks, matter.local | Scales every biome quirk's numeric params toward neutral (0 = quirks off, 2 = exaggerated). |
| `biomes.dynamic_overlays` | bool |  | `false` | advanced | chronicle.history, worldgen | - | Let the Chronicle grow/spread overlays during play (blight spread, warscar creation and healing). Deferred per GAME_PLAN 7.3 (sim-driven biome shift); epoch-time warscars are always on. *(arrives post-M10)* |

### Settlements (`settlement`)

How many places, how big, how they grow and how they are laid out.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `settlement.density` | float | 0.1..3.0 (tested 0.4..2.0) | `1.0` | basic | worldgen, chronicle.history | worldgen.sites | Founding sites per km^2 relative to default (~2.5/km^2 => ~40 on a 4 km world). |
| `settlement.size_distribution` | enum | many_small \| balanced \| few_large \| one_metropolis | `"balanced"` | advanced | worldgen, chronicle.economy | worldgen.sites | Shape of the settlement size curve. |
| `settlement.max_tier` | enum | hamlet \| village \| town \| city \| metropolis | `"city"` | advanced | chronicle.economy, content.settlement | - | Largest tier a settlement may grow to. |
| `settlement.growth_rate` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | chronicle.economy | settlement.growth | Growth/decline speed. |
| `settlement.walls_threshold` | float | 0.0..1.0 | `0.5` | advanced | chronicle.history, content.settlement | content.settlement_layout | Threat level at which a settlement starts building walls. |
| `settlement.firebreak_density` | float | 0.0..2.0 | `1.0` | advanced | content.settlement, fire_response | content.settlement_layout, fire.spread | Stone/plaster firebreaks, wells and open squares per block (also the NPC brigade's water sources). **[owner #8]** |
| `settlement.identity_strength` | float | 0.0..2.0 | `1.0` | advanced | content.settlement, dialogue, content.text | content.settlement_identity | Settlement identity layer: what a place is known for (0 = off; 2 = every slot filled and exaggerated). |
| `settlement.district_contrast` | float | 0.0..2.0 | `1.0` | advanced | content.settlement | content.settlement_layout | Wealth gap between districts (0 = every district looks the same, 2 = gilded palace quarter beside shanties). |
| `settlement.seat_grandeur` | float | 0.0..2.0 | `1.0` | advanced | chronicle.history, chronicle.economy, content.building | settlement.growth | Scale and upgrade speed of seats of power relative to treasury (0 = modest halls, 2 = castles and palaces early). |
| `settlement.rural_spread` | float | 0.0..2.0 | `1.0` | advanced | content.settlement | content.settlement_layout | Share of farm households in dispersed farmsteads vs nucleated villages. |

### People (`people`)

Notables, traits, quirks, rumours.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `people.notable_density` | float | 0.25..3.0 (tested 0.5..2.0) | `1.0` | advanced | chronicle.people, perf | - | Notables per settlement (auto-capped by perf.notable_budget on big worlds). |
| `people.trait_spread` | float | 0.25..2.0 | `1.0` | advanced | chronicle.people | people.traits, people.animals | Std-dev scale of the 8 trait axes (low = moderate people, high = extremes). |
| `people.talent_spread` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | chronicle.people, content.npc | people.talents, magic.aptitude | Spread of attributes and skills at birth. |
| `people.faith_diversity` | float | 0.0..3.0 (tested 0.0..2.0) | `1.0` | advanced | chronicle.people | people.faith, worldgen.lore | How often people hold a faith other than their culture's main one. |
| `people.quirk_count` | int_range | 0..5 | `[2, 3]` | advanced | chronicle.people, content.npc | people.quirks | Quirks per notable. |
| `people.rumor_speed` | float | 0.1..4.0 (tested 0.3..2.5) | `1.0` | advanced | chronicle.people | rumor.spread | Fact exchange rate per encounter. |
| `people.memory_cap` | int | 8..64 | `32` | hidden | chronicle.people, perf | people.opinion | Memories per notable. |
| `people.name_style` | enum | culture \| anglo \| norse \| latin \| fey \| mixed | `"culture"` | advanced | chronicle.people | people.names | Name grammar source. |
| `people.demography_rate` | float | 0.25..3.0 | `1.0` | advanced | chronicle.people | people.demography | Births/deaths speed. |
| `people.migration_rate` | float | 0.0..3.0 (tested 0.0..2.0) | `1.0` | advanced | chronicle.people | people.migration | Households moving away from hungry or war-torn settlements. |
| `people.opinion_volatility` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | chronicle.people, chronicle.politics | people.opinion | How fast opinions of rulers and neighbours drift. |
| `people.deceit_rate` | float | 0.0..2.0 | `1.0` | advanced | chronicle.people | people.deceit | How often people lie in dialogue and rumours (scaled by the Honest trait). |
| `people.schedule_jitter` | float | 0.0..2.0 | `1.0` | advanced | chronicle.people | people.schedules | Day-to-day variation in NPC routines and closed-form catch-up. |
| `people.uniqueness_strictness` | float | 0.0..1.0 | `1.0` | advanced | content.npc | people.looks | How hard the NpcAssembler re-rolls look collisions within a settlement. |
| `people.hardship_imprint` | float | 0.0..2.0 | `1.0` | advanced | chronicle.people | people.traits | Trait shift from a childhood in famine, war or plague (closed form at promotion, bounded; GAPS G-44). |
| `people.disease_virulence` | float | 0.0..3.0 | `1.0` | advanced | player, chronicle.player | player.disease | Personal disease catch and progression rate (PLR_Disease; GAPS G-11). World-tier plague stays sim.injector_*. |

### Cultures (`culture`)

Number and spread of cultures; biome adaptation of architecture.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `culture.count` | int | 1..16 (tested 2..8) | `5` | advanced | worldgen, content.building | worldgen.culture | Number of cultures seeded by region. |
| `culture.style_spread` | float | 0.0..2.0 | `1.0` | advanced | worldgen, content.building | worldgen.culture | How different cultures' proportions/motifs/colours are. |
| `culture.biome_adaptation` | float | 0.0..1.0 | `0.8` | advanced | content.building, content.settlement | content.building | How strongly a biome's settlement adaptations (materials, roofs, foundations) override culture defaults. |
| `culture.enabled` | set | canopy_kin \| clanfolk \| fenfolk \| fjordfolk \| forgefolk \| hearthfolk \| hedgefolk \| imperial \| steppe_riders \| wellfolk | `["canopy_kin", "clanfolk", "fenfolk", "fjordfolk", "forgefolk", "hearthfolk", "hedgefolk", "imperial", "steppe_riders", "wellfolk"]` | advanced | worldgen | - | Which people cultures can be seeded (data/cultures/, kind people). Monster-tribe cultures follow factions.monster_tribes. |
| `culture.weights` | weights | 0.0..8.0 | `{}` | advanced | worldgen | - | Seeding weight multipliers per culture; missing ids mean 1.0 (like biomes.weights). |
| `culture.lore_variety` | float | 0.0..2.0 | `1.0` | advanced | worldgen, chronicle.people | worldgen.lore | How far pantheons and myth retellings stray from the anchors (0 = canonical faiths, identical retellings). |
| `culture.holiday_density` | float | 0.0..2.0 | `1.0` | advanced | worldgen, chronicle.history | worldgen.lore | Share of non-core holidays kept (0 = core holidays only). |
| `culture.border_blend` | float | 0.0..1.0 | `0.25` | advanced | worldgen, chronicle.people, content.npc | people.names, people.looks | Share of border households with neighbour-culture names and looks. |
| `culture.minor_observances` | float | 0.0..2.0 | `1.0` | advanced | chronicle.history, content.settlement | worldgen.lore | How many weekly/fortnightly observances a settlement keeps and how big the crowd is (0 = none). |

### Economy (`economy`)

Goods, prices, caravans, roads.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `economy.goods_set` | enum | basic8 \| extended | `"basic8"` | advanced | chronicle.economy | - | Goods list size. |
| `economy.volatility` | enum | low \| medium \| high \| wild | `"medium"` | advanced | chronicle.economy | economy.shocks | Price shock size and frequency. |
| `economy.caravan_density` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | chronicle.economy | economy.caravans | Caravan Parties per trade route. |
| `economy.road_decay` | float | 0.0..3.0 | `1.0` | advanced | chronicle.economy, content.settlement | economy.roads | How fast unused roads fade. |
| `economy.price_band` | float | 2.0..8.0 | `4.0` | hidden | chronicle.economy | - | Max price multiple (clamp 1/x .. x). |
| `economy.starting_wealth` | float | 0.25..3.0 | `1.0` | advanced | chronicle.economy | - | Initial treasury/stock scale. |
| `economy.caravan_weather_delay` | float | 0.0..10.0 | `1.0` | advanced | chronicle.economy | - | Live caravan hazards: multiplier on a caravan's daily chance of being held up by the season's weather (mud, storms, snow; more in the hills) while a player slot is joined. 0 = off. Worlds without a player are the same at any value. Staged: enters KNOB only when set. *(live)* |
| `economy.caravan_war_delay` | float | 0.0..10.0 | `1.0` | advanced | chronicle.economy | - | Live caravan hazards: multiplier on a caravan's daily chance of a detour around a hostile host near the road while a player slot is joined. 0 = off. Staged: enters KNOB only when set. *(live)* |
| `economy.caravan_raid_rate` | float | 0.0..10.0 | `1.0` | advanced | chronicle.economy | - | Live caravan hazards: multiplier on a caravan's daily chance of being held up or plundered on a dangerous road (province danger, a lawless town, a lair near the road) while a player slot is joined. 0 = off. Staged: enters KNOB only when set. *(live)* |
| `economy.model` | enum | auto \| living | `"auto"` | advanced | chronicle.economy | - | How markets live over centuries. auto = follow world.generator (classic keeps the M1 economy bit-exact for its goldens; v2 holds the same stores as living and wears surplus down). living = a living economy on any map: each town holds a fair store of each good (a month of most goods; three months of timber, stone and tools, so burnt streets are rebuilt and a war's tools are on hand), prices read against that store, and goods past it wear, spoil or are sold off; each year about one household in five whose trade has sunk below 60% of its worth, while another trade in town pays three times as much, takes that trade up (farmers and herders keep the land, so food stays secure). Prices then keep moving instead of settling at the floor. New Journey starts every world with living (docs/VISION.md P8). |

### Politics (`politics`)

Realms, admin capacity, plots, war, succession, governments.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `politics.realm_structure` | macro | 0.0..1.0 | `0.85` | basic | ui | - | UI slider (many small 0 .. one empire 1). Moving it writes realm_count, minor_realms and max_realm_share using 'writes'; never read by the sim. |
| `politics.realm_count` | int_range | 0..64 (tested 0..20) | `[1, 1]` | advanced | worldgen, chronicle.politics | worldgen.factions | Major realms at year 0 (drawn uniformly in range). |
| `politics.minor_realms` | int_range | 0..32 | `[2, 2]` | advanced | worldgen, chronicle.politics | worldgen.factions | Small independent realms at year 0. |
| `politics.max_realm_share` | float | 0.1..1.0 (tested 0.12..0.9) | `0.85` | advanced | worldgen, chronicle.politics | worldgen.factions | Largest share of settlements one realm may hold at start. |
| `politics.admin_capacity_mult` | float | 0.2..3.0 (tested 0.4..2.0) | `0.6` | advanced | chronicle.politics | politics.admin | Admin capacity scale: low = big realms fracture sooner (Old Empire mutiny ~yr 60-120). |
| `politics.plot_rate` | enum | none \| low \| medium \| high \| rampant | `"high"` | advanced | chronicle.politics | politics.plots | Plot formation rate. |
| `politics.war_frequency` | enum | none \| low \| medium \| high \| constant | `"low"` | advanced | chronicle.politics | politics.war | Baseline war declaration rate. |
| `politics.war_curve` | enum | flat \| rising \| falling \| cyclic | `"rising"` | advanced | chronicle.politics | politics.war | How war_frequency changes over the epoch (Old Empire: 'low then high'). |
| `politics.diplomacy_rate` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | chronicle.politics | politics.diplomacy | Peace offers and peaceful annexation of weak neighbours. |
| `politics.revolt_response` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | chronicle.politics | politics.revolt_response | How readily a realm answers a revolt with war rather than accepting the loss. |
| `politics.policy_churn` | float | 0.0..3.0 | `1.0` | advanced | chronicle.politics | politics.policy | How often rulers change laws, taxes and edicts. |
| `politics.succession_crisis_rate` | float | 0.0..3.0 (tested 0.0..2.0) | `1.0` | advanced | chronicle.politics | - | Chance that a succession produces a rival claimant. |
| `politics.law_harshness` | float | 0.0..2.0 | `1.0` | advanced | chronicle.politics, content.poi, dialogue, content.text | politics.justice, magic.witch_hunts, crime.verdict | Weight of gallows, fines and exile in justice: plots uncovered, criminals executed. **[owner #3]** |
| `politics.succession_laws` | set | primogeniture \| elective \| ~~theocratic~~ \| ~~strongest_claim~~ | `["primogeniture", "elective"]` | advanced | chronicle.politics | politics.succession | Allowed succession laws (theocratic and strongest_claim are post-M10). |
| `politics.government_mix` | weights | 0.0..10.0 | `{"monarchy": 0.7, "council": 0.1, "theocracy": 0.1, "free_city": 0.05, "chiefdom": 0.05}` | advanced | worldgen, chronicle.politics | worldgen.factions | Weights for government types of new realms. |
| `politics.independents` | set | colonies \| city_states \| free_holds | `["free_holds"]` | advanced | worldgen, chronicle.politics | worldgen.factions | Kinds of independent polity allowed. |
| `politics.colony_founding` | float | 0.0..3.0 | `0.3` | advanced | chronicle.politics, chronicle.history | politics.colonies | Rate at which independent settlements band into colony factions (Frontier). |
| `politics.election_volatility` | float | 0.0..2.0 | `1.0` | advanced | chronicle.politics | politics.succession | Noise in elector votes and council elections (tie-breaks on POL_Succession; GAPS G-45). |
| `politics.news_floor_realm` | float | 0.0..1.0 | `0.15` | hidden | ui, content.text | - | Importance floor of realm news (war, peace, a new ruler, armies raised, battles) when the realm of the settlement the player stands in is involved; other news keeps the 0.3 notice floor. Lane M RealmWatch / LivingClock presentation (game/world/realm/realm_watch.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.watch_reach_km` | float | 0.1..20.0 (km) | `1.2` | hidden | ui, content.text | - | How far from the valley settlement a siege, a marching host, a capture or a famine is 'within reach' (heralds and refugees). The valley's own hamlets are always within reach. Lane M RealmWatch / LivingClock presentation (game/world/realm/realm_watch.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.levy_named_max` | int | 0..8 | `3` | hidden | ui, content.text | - | Most named valley residents who march with one levy (one familiar face per 8 levied; the levy is the army's troops over the realm's population times the town's people). Lane M RealmWatch / LivingClock presentation (game/world/realm/realm_watch.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.levy_fell_rate` | float | 0.0..0.9 | `0.15` | hidden | ui, content.text | - | Base chance that a levied resident does not come back (scaled by the army's losses: x(0.5 + loss share)). Lane M RealmWatch / LivingClock presentation (game/world/realm/realm_watch.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.levy_wounded_rate` | float | 0.0..0.9 | `0.25` | hidden | ui, content.text | - | Base chance that a levied resident comes back hurt (scaled like politics.levy_fell_rate). Lane M RealmWatch / LivingClock presentation (game/world/realm/realm_watch.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.recent_succession_days` | int | 0..3650 (days) | `90` | hidden | ui, content.text | - | At journey start, a ruler crowned within this many days is proclaimed by the herald. Lane M RealmWatch / LivingClock presentation (game/world/realm/realm_watch.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.directive_days` | int | 30..1080 | `180` | advanced | chronicle.politics | - | Days a leader's directive (raise or lower taxes, make peace, muster, build a wall) binds the realm before it lapses (P5). *(live)* |
| `politics.directive_tax_raise` | float | 1.0..3.0 | `1.5` | advanced | chronicle.politics | - | Raise taxes: multiplier on the realm's tax rate while the directive holds (income up). *(live)* |
| `politics.directive_tax_lower` | float | 0.0..1.0 | `0.5` | advanced | chronicle.politics | - | Lower taxes: multiplier on the realm's tax rate while the directive holds (income down). *(live)* |
| `politics.directive_unrest_raise` | float | 0.0..0.5 | `0.1` | advanced | chronicle.politics, chronicle.economy | - | Raise taxes: added to the unrest target of every town of the realm while the directive holds. *(live)* |
| `politics.directive_unrest_lower` | float | 0.0..0.5 | `0.05` | advanced | chronicle.politics, chronicle.economy | - | Lower taxes: taken off the unrest target of every town of the realm while the directive holds. *(live)* |
| `politics.directive_peace_bonus` | float | 0.0..1.0 | `0.15` | advanced | chronicle.politics | - | Make peace: added to the realm's monthly chance of ending each of its wars while the directive holds. *(live)* |
| `politics.directive_muster_levy` | float | 1.0..3.0 | `1.5` | advanced | chronicle.politics | - | Muster: multiplier on the levy; the host is raised at once, even in peace, and stays under arms while the directive holds. *(live)* |
| `politics.directive_wall_cost` | int | 0..30000 | `1000` | advanced | chronicle.politics | - | Build a wall: coin the realm's treasury pays at once to raise a town's walls by one level. *(live)* |
| `politics.directive_wall_max` | int | 1..8 | `3` | advanced | chronicle.politics | - | Build a wall: the highest wall level a town can be raised to. *(live)* |
| `politics.directive_min_fame` | float | 0.0..100.0 | `1.0` | advanced | chronicle.politics | - | Fame a sworn member of a realm needs to issue a directive without holding office, a noble rank or the crown. *(live)* |
| `politics.battle_troops_per_soldier` | int | 1..1000 | `28` | hidden | ui, content.text | - | Chronicle troops one real soldier stands for in an instanced battle: the slice is (troops of both armies) / this, between the min and max below, split between the sides by their troops (406 vs 310 -> 14 vs 11). Lane M instanced battle (game/world/realm/realm_battle.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.battle_slice_min` | int | 2..40 | `12` | hidden | ui, content.text | - | Fewest real soldiers (both sides together) in an instanced battle. Lane M instanced battle (game/world/realm/realm_battle.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.battle_slice_max` | int | 2..40 | `30` | hidden | ui, content.text | - | Most real soldiers (both sides together) in an instanced battle; the war band comes on top. Lane M instanced battle (game/world/realm/realm_battle.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.battle_meet_km` | float | 0.1..20.0 | `2.5` | hidden | ui, content.text | - | Two hostile armies within reach of the player and this close to each other (or bound for the same place) are about to fight: the battle is instanced around the player. Lane M instanced battle (game/world/realm/realm_battle.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.battle_leave_m` | float | 10.0..500.0 | `70.0` | hidden | ui, content.text | - | A player farther than this from the battle's field (with his war band) has left it: the slice is closed undecided with what it has done so far. Lane M instanced battle (game/world/realm/realm_battle.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.tithe_every_days` | int | 1..60 (days) | `7` | hidden | ui, content.text | - | Days between the realm's tax collector's visits to the valley (the first comes the morning after a journey starts). He walks in from the road to the notice board and asks each player there the realm's rate (Chronicle get_realm_policy tax_rate, plus politics.tithe_war_bp per war) on purse and holdings. Lane M RealmCollectors presentation (game/world/realm/realm_collectors.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.tithe_war_bp` | int | 0..2000 (bp) | `150` | hidden | ui, content.text | - | Basis points the collector adds to the realm's own tax rate for each war the realm fights (the war surcharge, shown with its reason). Lane M RealmCollectors presentation (game/world/realm/realm_collectors.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.toll_base_cp` | int | 0..200 (cp) | `3` | hidden | ui, content.text | - | The bridge toll in a realm with a full treasury at peace (copper); the realm's treasury pressure and each war raise it, up to politics.toll_max_cp. Sworn and above, or a lord of a manor in the realm, are waved through. Lane M RealmCollectors presentation (game/world/realm/realm_collectors.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.toll_max_cp` | int | 0..1000 (cp) | `30` | hidden | ui, content.text | - | The most the bridge toll asks (copper). Lane M RealmCollectors presentation (game/world/realm/realm_collectors.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.refugee_walkers_max` | int | 0..8 (people) | `3` | hidden | ui, content.text | - | Most named refugees who walk into the valley from one captured, sacked, besieged or starving place within reach (fewer from a small place); they stay by the green a few days and tell where they fled. Lane M RealmCollectors presentation (game/world/realm/realm_collectors.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.refugee_food_bp` | int | 0..3000 (bp) | `400` | hidden | ui, content.text | - | While refugees are in the valley, the valley market's food prices rise by this many basis points per group (GDScript market only; the Chronicle's prices are not touched). Lane M RealmCollectors presentation (game/world/realm/realm_collectors.gd); never read by the Chronicle, so it is kept out of the world KnobTable and hash (scope player; a shared valley uses the host's value). *(scope: player)* |
| `politics.live_war_boost` | float | 0.0..1000.0 | `1.0` | advanced | chronicle.politics | - | Multiplier on a realm's chance to declare war on a neighbour while a player slot is joined (1 = no change; with time.live_politics_days 1, 30 gives each game day the odds of a whole month). Staged: enters KNOB only when set. *(live)* |
| `politics.live_peace_boost` | float | 0.0..1000.0 | `1.0` | advanced | chronicle.politics | - | Multiplier on a realm's chance to make peace in each of its wars while a player slot is joined (1 = no change). Staged: enters KNOB only when set. *(live)* |
| `politics.army_speed` | float | 0.25..20.0 | `1.0` | advanced | chronicle.politics | - | Multiplier on how far a realm's host marches per hour while a player slot is joined (1 = no change: 600 m per game hour, 160 voxels a tick). Above ~1.6 two hosts marching head-on can pass each other between the hourly 1 km meeting checks. Staged: enters KNOB only when set. *(live)* |
| `politics.siege_rate` | float | 0.25..20.0 | `1.0` | advanced | chronicle.politics | - | Multiplier on hourly siege progress (and its cap: at least 10 days at 1) while a player slot is joined. Staged: enters KNOB only when set. *(live)* |
| `politics.tax_cp_per_coin` | int | 1..1000 | `10` | advanced | chronicle.politics | - | Tax at the collector (OP_P_TAX): copper pennies (the valley purse's unit) per coin of a realm's treasury; a paid tax of N cp adds N / this to the treasury (1 coin = 1 crown = 10 cp, as the market's prices). Staged: enters KNOB only when set. *(live)* |
| `politics.tax_refuse_unrest` | float | 0.0..1.0 | `0.05` | advanced | chronicle.politics | - | Tax at the collector (OP_P_TAX): unrest (0..1) a refusal adds at once to the town where the collector stood; it eases back toward its daily target like any unrest. Staged: enters KNOB only when set. *(live)* |
| `politics.tax_refuse_opinion` | int | 0..1000 | `80` | advanced | chronicle.politics | - | Tax at the collector (OP_P_TAX): opinion (of -1000..1000) a refusal costs the refuser with the realm's ruler, heir, office holders, nobles and officials. Staged: enters KNOB only when set. *(live)* |
| `politics.model` | enum | auto \| living | `"auto"` | advanced | chronicle.politics | - | How realms live and fall. auto = follow world.generator (classic keeps the M1 politics bit-exact for its goldens; v2 runs living politics). living = living politics on any map: towns of another culture, unquiet or far from the court may rise and stand free against an over-stretched crown, wars are fought for a few towns and end, no realm grows past politics.max_realm_share in play, small realms still call out their townsfolk and man their walls. New Journey starts every world with living (docs/VISION.md section 4). |
| `politics.war_upkeep` | float | 0.0..10.0 | `1.0` | advanced | chronicle.politics | - | A ruler's war: coin a day the treasury pays for each man of the host while a declared war lasts. An unpaid host melts away by a twentieth a day. *(live)* |
| `politics.war_feed_days` | int | 0..360 | `90` | advanced | chronicle.politics | - | A ruler's war: a realm already at war may declare another only while its treasury holds this many days of upkeep for every war. *(live)* |
| `politics.war_white_peace_days` | int | 0..90 | `7` | advanced | chronicle.politics | - | A ruler's war: days before an even war (as many battles won as lost) may end in a plain peace. *(live)* |
| `politics.war_march_hour` | int | 0..23 | `8` | advanced | chronicle.politics | - | A ruler's war: the hour of the next morning at which the hosts of a declared war march. Until then the crown may call its heralds back. *(live)* |
| `politics.war_tribute_share` | float | 0.0..0.3 | `0.1` | advanced | chronicle.politics | - | A ruler's war: the share of the payer's treasury a tribute takes for each point of the war's score, up to three. *(live)* |
| `politics.war_answer_max` | int | 0..6 | `2` | advanced | chronicle.politics | - | A ruler's war: at most this many neighbours who feel threatened answer a declaration together with the realm it names. 0: none do. *(live)* |
| `politics.war_answer_fear` | float | 1.0..10.0 | `1.5` | advanced | chronicle.politics | - | A ruler's war: a neighbour feels threatened when the declaring realm can put this many times its men in the field. *(live)* |
| `politics.war_siege_days` | int | 1..360 | `6` | advanced | chronicle.politics | - | A ruler's war: a town of a realm whose host is beaten and gone falls to a siege within this many days, in a declared war. *(live)* |
| `politics.war_levy_floor_share` | float | 0.0..0.3 | `0.0` | advanced | chronicle.politics | - | A ruler's war: the share of a realm's people a declared war calls out at the least, between 40 and 120 hands. 0: at least 40, whatever its size. *(live)* |
| `politics.war_league_max` | int | 0..6 | `3` | advanced | chronicle.politics | - | A ruler's war: at most this many realms answer when a small crown calls a league against a neighbour that outweighs it; their men join its host. 0: no such call. *(live)* |
| `politics.court_initiative` | float | 0..4 | `1.0` | advanced | chronicle.politics | - | How often a neighbour's court turns to a realm a player rules by itself: a strong one asks a tribute, a friendly or a threatened one offers a pact. 0: never. *(live)* |
| `politics.court_subjects` | float | 0..4 | `1.0` | advanced | chronicle.politics | - | How often, against politics.court_initiative, a strong neighbour asks a tribute of the ruler a player serves, so that his answer can be carried to the envoy by a common man. 0: never. *(live)* |

### Factions (`factions`)

Cross-cutting factions: guilds, cults, bandits, orders, monster tribes.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `factions.guilds` | enum | off \| few \| normal \| many | `"normal"` | advanced | worldgen, chronicle.politics | worldgen.factions | Craft/merchant/mage guilds. |
| `factions.cults` | enum | off \| few \| normal \| many | `"few"` | advanced | worldgen, chronicle.politics | worldgen.factions | Cults and heresies. |
| `factions.bandits` | enum | off \| few \| normal \| many | `"normal"` | advanced | worldgen, chronicle.politics | worldgen.factions | Bandit companies. |
| `factions.orders` | enum | off \| few \| normal \| many | `"few"` | advanced | worldgen, chronicle.politics | worldgen.factions | Knightly and holy orders. |
| `factions.monster_tribes` | enum | off \| few \| normal \| many | `"normal"` | advanced | worldgen, chronicle.politics | worldgen.factions | Intelligent monster factions (goblins, cultists). |

### History & Sim (`history`)

Epoch, dynamism, injectors, chronicle surfacing.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `history.epoch_years` | int | 0..300 (tested 0..150) (years) | `100` | basic | chronicle.history | - | Years simulated before play. |
| `history.start_mode` | enum | immerse \| watch | `"immerse"` | basic | ui, chronicle.history | - | Immerse now or Watch & jump. |
| `history.snapshot_interval_years` | int | 10..50 | `10` | hidden | chronicle.history | - | Save keyframe cadence (a multiple of 10). Golden hashes are always per decade (SIM_CONTRACT §16), independent of this. |
| `sim.dynamism` | enum | calm \| low \| medium \| high \| chaotic | `"medium"` | basic | chronicle.history, chronicle.people | people.decisions, history.injectors | 'Chaos': event volatility and decision noise. |
| `sim.injector_rate` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | advanced | chronicle.history | history.injectors | Pressure injector frequency. |
| `sim.injector_set` | set | plague \| drought \| monster_migration \| omen \| prophet \| ore_strike \| flood \| blight_spread | `["plague", "drought", "monster_migration", "omen", "prophet", "ore_strike", "flood"]` | advanced | chronicle.history | history.injectors | Shocks that strike a world by themselves: plague, drought, beasts driven from their ground, a prophet, a new vein of ore. |
| `sim.stagnation_guard` | bool |  | `true` | advanced | chronicle.history | - | Dynamism meter raises injector rate when borders freeze for 50 years. |
| `chronicle.importance_threshold` | float | 0.0..1.0 | `0.35` | advanced | chronicle.history, ui, dialogue, content.text | - | Event importance needed to show in the viewer/books. |
| `history.chronicler_bias` | float | 0.0..2.0 | `1.0` | advanced | chronicle.history, content.text, dialogue | history.eras, content.text | How strongly chroniclers' culture slants era names and book text (0 = neutral). The only chronicler knob (dialogue.chronicler_bias merged into it). |
| `history.era_min_years` | int | 1..30 | `5` | advanced | chronicle.history | history.eras | Shortest era that gets a name. |

### Fire & Remediation (`fire`)

Town fires and the visible NPC response (owner decision 8).

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `magic.fire_spread_in_towns` | bool |  | `true` | basic | matter, fire_response, chronicle.history | fire.town_ignition, fire.spread | Fire (any cause) can spread building to building in towns. Off = town fuel cells are fire-retardant (only the struck object burns). **[owner #8]** |
| `magic.fire_spread_rate` | float | 0.25..2.0 | `1.0` | advanced | matter, chronicle.history | fire.town_ignition, matter.local, fire.spread | Multiplier on fire spread between buildings in towns: MatterSim ignition/spread for built fuel (thatch, timber) inside the Bubble, and the abstract FIRE_Spread chance outside it. **[owner #8]** |
| `sim.fire_response` | enum | none \| basic \| organised | `"organised"` | basic | fire_response, content.npc, chronicle.history | fire.response | NPC remediation. none: flee only. basic: nearby residents throw water and beat flames. organised: alarm bell, bucket chains from wells/rivers, wetting neighbouring roofs, tearing down firebreaks, Tide casters, then a rebuild drive (scaffolds, levies, donations). **[owner #8]** |
| `sim.fire_response_delay_s` | float | 0.0..120.0 (s) | `20.0` | advanced | fire_response | fire.response | Real seconds from first flame to alarm (organised) or first responder (basic). |
| `sim.fire_brigade_share` | float | 0.0..0.6 | `0.25` | advanced | fire_response | fire.response | Share of able residents within 150 m who join the response (traits shift individuals: Bold joins, Timid flees). |
| `sim.firebreak_demolition` | bool |  | `true` | advanced | fire_response | fire.response | Organised brigades may pull down a building to stop spread (a visible, remembered sacrifice). |
| `sim.town_fire_rate` | float | 0.0..3.0 (tested 0.0..2.0) | `1.0` | advanced | chronicle.history, matter | fire.town_ignition | Accidental fires (hearths, lightning, drunk smiths) per settlement-year; also off-screen abstract fires. |
| `sim.rebuild_rate` | float | 0.0..3.0 | `1.0` | advanced | chronicle.economy, chronicle.history, content.building | fire.rebuild | Speed of rebuild intents after fire/siege; scorched districts stay readable until rebuilt. |
| `sim.fire_lethality` | float | 0.0..2.0 | `1.0` | advanced | chronicle.history, fire_response | fire.casualties | Deaths and injuries when a building burns with people inside (abstract and Bubble). **[owner #8]** |

### Time (`time`)

Day length, compression, seasons.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `time.day_length_min` | float | 10.0..120.0 (tested 15.0..60.0) (min) | `30.0` | basic | weather, chronicle.history, player | - | Real minutes per game day while walking around (time scale = 1440 / this). **[owner #4]** *(live)* |
| `time.travel_compression` | float | 1.0..1000.0 | `180.0` | advanced | player, chronicle.history | - | Extra compression during overland fast travel (default: 3-day trip ~30 s). |
| `time.rest_compression` | float | 1.0..1000.0 | `120.0` | advanced | player | - | Extra compression while sleeping/waiting. |
| `time.days_per_season` | int | 30..180 (days) | `90` | advanced | weather, chronicle.economy | - | Season length. Must divide the 360-day year (30, 36, 40, 45, 60, 72, 90, 120, 180); default 4 seasons of 3 months. |
| `time.start_season` | enum | spring \| summer \| autumn \| winter \| random | `"random"` | basic | weather, chronicle.history, director | player.backgrounds | Season at jump-in (random draws on GEN_Background key 1). This is the knob CULTURES/DESIGN_DATA_INDEX requested as start.season; the existing key is kept. |
| `start.near_holiday_days` | int | 0..10 | `2` | basic | chronicle.history, director | player.backgrounds | The game opens this many days before a core holiday of the start culture (0 = calendar start). Draws on GEN_Background key 1. |
| `time.live_politics_days` | int | 1..30 | `30` | advanced | chronicle.politics | - | Live politics cadence: while a player slot is joined, the realm (faction) and injector decision pass runs every this many days instead of only on the first of the month; each pass's war, peace, annexation, fealty, plot, injector and colony chances are divided by the passes per month (ceil(30 / this)) so the rate per month is kept. 30 = monthly only (the pre-knob scheduler). History before the first join and worlds without a player are the same at any value. Staged: enters KNOB only when set. *(live)* |

### Weather (`weather`)

Front variability, severity, biome specials.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `weather.variability` | float | 0.0..2.0 | `1.0` | advanced | weather | weather.fronts | Front change rate. |
| `weather.severity` | float | 0.0..2.0 | `1.0` | advanced | weather | weather.fronts | Shifts front weights toward downpour/storm. |
| `weather.biome_specials` | bool |  | `true` | advanced | weather | weather.fronts | Biome special weather (ashfall, sandstorm, aurora, spore bloom, mist banks...). |
| `weather.seasons` | bool |  | `true` | advanced | weather, content.flora, chronicle.economy | - | Seasonal cycle (off = eternal default season). |
| `weather.consequences` | float | 0.0..2.0 | `1.0` | advanced | weather | - | How hard the weather acts on fire, sight, arrows, roads and trade (0 = it is only seen and heard). Staged: enters KNOB only when set. |

### Monsters (`monsters`)

Pressure, species families, lairs, raids, undead.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `monsters.pressure` | enum | none \| low \| medium \| high \| very_high | `"low"` | basic | chronicle.monsters, worldgen | monsters.lairs | Monster population and growth. |
| `monsters.species_set` | set | beast \| undead \| goblinoid \| spirit \| fey \| aberration \| giant \| dragon \| elemental \| construct \| humanoid | `["beast", "undead", "goblinoid", "spirit", "fey", "aberration", "giant", "dragon", "elemental", "construct", "humanoid"]` | advanced | chronicle.monsters | monsters.lairs | Monster families allowed (filters biome monster tables). |
| `monsters.lair_growth` | float | 0.0..3.0 | `1.0` | advanced | chronicle.monsters | monsters.lairs | Lair breeding speed. |
| `monsters.raid_rate` | float | 0.0..3.0 | `1.0` | advanced | chronicle.monsters | monsters.raids | Raid frequency. |
| `monsters.undead` | enum | off \| rare \| normal \| plentiful | `"normal"` | advanced | chronicle.monsters | monsters.lairs | Undead share and rising rate. |
| `monsters.night_bonus` | float | 0.0..3.0 | `1.0` | advanced | chronicle.monsters | monsters.lairs | Night-only monster weight multiplier. |
| `monsters.migration_rate` | float | 0.0..3.0 | `1.0` | advanced | chronicle.monsters | monsters.raids | Scales MON_Migrate separately from raids. |
| `monsters.sim_coupling` | float | 0.0..2.0 | `1.0` | advanced | chronicle.monsters | monsters.responses | Multiplies every monster sim_responses magnitude (0 = monsters ignore famine, war and curses). |
| `monsters.recolonize_years` | float | 0.0..20.0 (years) | `3.0` | advanced | chronicle.monsters | monsters.lairs | How long a cleared lair stays empty before a new species may claim it. |
| `monsters.named_rate` | float | 0.0..3.0 | `1.0` | advanced | chronicle.monsters | monsters.lairs | Rate of notable-monster promotion at lair stage >= 3. |
| `monsters.brood_pulse` | bool |  | `true` | advanced | chronicle.monsters | monsters.lairs | Spring brood pulse for nest_brood species (P7 monthly lair slice). |
| `monsters.harvest_display` | enum | auto \| inventory_only | `"auto"` | advanced | content.npc, ui | - | auto shows carcass work at the gore level; inventory_only hides it even at gore=full. *(scope: player)* |
| `monsters.growth_cadence` | enum | yearly \| monthly \| session | `"monthly"` | advanced | chronicle.monsters | monsters.lairs | Lair growth slice: monthly (default; the 5 stages move inside play sessions), yearly (epoch-style), session (weekly stir pass for every lair). |
| `monsters.fauna_density` | float | 0.0..3.0 | `1.0` | advanced | bubble | bubble.fauna | Huntable game spawned around the player from biome fauna.game[] (bubble.fauna). |

### Magic (`magic`)

Prevalence, schools, NPC casters, legality, backlash, surges.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `magic.prevalence` | enum | none \| rare \| common \| everywhere | `"common"` | basic | worldgen, chronicle.people, magic | worldgen.ley, magic.aptitude, magic.lore, magic.guilds | How common magic users and magical sites are. |
| `magic.npc_casters` | enum | none \| law_abiding \| personality \| anyone | `"personality"` | advanced | chronicle.people, magic | magic.npc_casting | Who among NPCs casts in public. |
| `magic.backlash` | float | 0.0..2.0 | `1.0` | advanced | magic | magic.backlash | Overcast backlash strength. |
| `magic.schools` | set | heat \| cold \| charge \| water \| earth \| rot \| sanctity \| mind \| air | `["heat", "cold", "charge", "water", "earth", "sanctity"]` | advanced | magic, chronicle.people | - | Enabled schools, by core substance id (one school = one substance = one skill, MAGIC §2). Default: the 6 v1 schools; rot, mind and air come in at M9 (lead decision 2026-12-10). Theme names (Pyre, Rime, Tempest, Tide, Earthcraft, Litany...) live in the theme pack. |
| `magic.legality` | enum | culture \| free \| licensed \| feared \| banned | `"culture"` | advanced | chronicle.politics, chronicle.people | magic.npc_casting, magic.witch_hunts | Default legal status of magic ('culture' = each culture decides). |
| `magic.wild_surges` | float | 0.0..2.0 | `1.0` | advanced | magic | magic.surges, magic.local | Chance scale of wild-magic surges in arcane biomes. |
| `magic.cell_cap` | int | 1000..200000 | `20000` | hidden | matter, perf | - | Hard cap on MatterSim cells touched per cast. *(scope: machine)* |
| `magic.cost_scale` | float | 0.25..3.0 (tested 0.5..2.0) | `1.0` | advanced | magic | - | Global Will cost (a difficulty lever). |
| `magic.will_regen` | float | 0.25..4.0 | `1.0` | advanced | magic, player | - | Will regeneration multiplier. |
| `magic.learning_speed` | float | 0.25..4.0 | `1.0` | advanced | magic, player | - | Practice and lesson gains. |
| `magic.spellmaking` | enum | free \| tutor_only \| off | `"free"` | advanced | magic, ui | - | Daggerfall-style spell composer: free, only with a tutor, or off. |
| `magic.mind_spells` | bool |  | `true` | advanced | magic, chronicle.people | - | Mind magic allowed (school mind, M9+). |
| `magic.profane` | bool |  | `true` | advanced | magic, chronicle.people | - | Profane modifier and necromancy allowed. |
| `magic.lore_density` | float | 0.0..3.0 | `1.0` | advanced | magic, chronicle.people, content.loot | magic.lore | Tomes, tutors and shrine glyphs (scales magic.lore / MAG_Lore). |
| `magic.guild_politics` | float | 0.0..3.0 | `1.0` | advanced | chronicle.politics | magic.guilds | Rate of guild Situations: founding, schisms, licensing raids (MAG_Guild). |
| `magic.witch_hunts` | float | 0.0..3.0 | `1.0` | advanced | chronicle.politics, chronicle.quests | magic.witch_hunts | Witch-trial rate: witnessed spells under feared/banned law, plus scapegoating after misfortune under any regime but free. The ONLY witch-hunt knob (MAG_WitchHunt). |
| `magic.ley_density` | float | 0.0..3.0 | `1.0` | advanced | worldgen, magic | worldgen.ley | Ley nodes placed at worldgen (WG_Ley). |
| `magic.cast_variance` | float | 0.0..2.0 | `1.0` | advanced | magic | magic.local | Bolt spread and arc randomness (local, magic.local). |

### Combat (`combat`)

Style (simple/directional), difficulty, permadeath, destruction.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `combat.style` | enum | simple \| directional \| ~~arcade~~ | `"simple"` | basic | combat, ui | combat.local | simple = Barony/Minecraft immediacy (tap light, hold heavy, block, dodge, shove). directional = Mount & Blade swings from mouse direction. Weapon families, stances and timings are shared. **[owner #6]** *(live)* *(scope: player)* |
| `combat.directional_assist` | float | 0.0..1.0 | `0.5` | advanced | combat | - | Directional style only: snap-to-best-direction assist. **[owner #6]** *(live)* *(scope: player)* |
| `combat.friendly_fire` | enum | off \| reduced \| full | `"reduced"` | advanced | combat, magic | - | Damage to allies. |
| `combat.permadeath` | bool |  | `false` | basic | player, ui | combat.defeat | Off (default): defeat becomes a situation (robbed, in debt, captured, rescued). On: death ends the character. **[owner #5]** |
| `combat.defeat_outcomes` | set | robbed \| debt \| captured \| rescued | `["robbed", "debt", "captured", "rescued"]` | advanced | player, chronicle.quests | combat.defeat | Which defeat situations can happen when permadeath is off. |
| `combat.destruction` | enum | off \| light \| full | `"full"` | advanced | combat, matter | - | Breakable doors/crates/walls. |
| `combat.hit_stop` | float | 0.0..2.0 | `1.0` | advanced | combat | - | Hit-stop/feedback strength. *(live)* *(scope: player)* |
| `combat.autoresolve_variance` | float | 0.0..2.0 (tested 0.3..2.0) | `1.0` | advanced | chronicle.politics | combat.autoresolve | Luck in off-screen (autoresolved) battles; 0 = the bigger host always wins. |
| `combat.arms_level` | float | 0.0..2.0 | `1.0` | advanced | content.npc, combat | combat.loadout | How armed commoners are (frontier and Dark Age presets about 1.5). |
| `combat.wounds` | enum | off \| rare \| normal \| harsh | `"normal"` | advanced | player, chronicle.people | combat.defeat | Lasting-injury chance on defeat; harsh enables lost hands (Person.wounds bits, combat/hit_zones.json). |
| `combat.npc_mercy` | float | 0.0..2.0 | `1.0` | advanced | combat, chronicle.quests | combat.defeat | Scales NPC sparing; how often fights end in Situations instead of death. |
| `combat.max_attackers` | int | 0..8 | `0` | advanced | combat | - | Attack tokens per target (0 = from combat.difficulty). |
| `combat.durability` | enum | off \| light \| full | `"full"` | advanced | combat | - | Weapon and armour wear. |
| `combat.helmet_vision` | bool |  | `true` | advanced | combat, player | - | First-person great-helm view slit (combat feel). *(live)* *(scope: player)* |

### Tone & Content (`tone`)

Gore, dark places and events, whimsy, variety, ageing.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `content.gore` | enum | off \| low \| full | `"low"` | basic | combat, content.npc, content.poi, ui, dialogue, content.text | - | off: no blood, empty nooses, shrouded mounds, bloodless gibs (wood/cloth chips). low (the reference's level): dried stains, bones, hooded hanged figures cut down within a day, dry remains in gibbets, no flesh. full: fresh blood that dries into stains, voxel gibs, remains keep their clothing, bodies left at gallows and battlefields. Never on children; never in cosy interiors except as an event. Display only: the sim state and hash never depend on it (STYLE_RULES §7.2, SIM_CONTRACT §14.4). **[owner #3]** *(live)* *(scope: player)* |
| `content.gore_decay_days` | float | 0.5..30.0 (days) | `3.0` | advanced | content.poi, fire_response | - | Game days for event gore to be cleaned, buried or cut down by NPCs (visible remediation, STYLE_RULES §7.2). **[owner #3]** |
| `content.dark_places` | float | 0.0..3.0 (tested 0.25..2.0) | `1.0` | basic | worldgen, content.poi | worldgen.poi | Weight multiplier on dark POIs (gallows, crypts, plague pits, barrows, battlefields, witch huts). **[owner #3]** |
| `content.dark_events` | float | 0.0..3.0 | `1.0` | advanced | chronicle.history, chronicle.politics, worldgen, chronicle.quests | history.dark_events | Rate of public dark events (executions, plague carts, burnings, hangings) emitted by laws and injectors. **[owner #3]** |
| `content.whimsy` | float | 0.0..2.0 | `1.0` | advanced | content.flora, content.building, content.npc, dialogue | content.building, content.flora, bubble.local | Flower/critter density, painted bays, bunting, window boxes, quirky NPC props. |
| `content.variety` | float | 0.0..2.0 | `1.0` | advanced | content.building, content.npc, content.flora | people.looks, content.building, content.settlement_layout, content.flora, bubble.local, content.text, combat.loadout, monsters.looks, crafting.profiles, crafting.look | Master jitter range for content generation. |
| `content.flora_density` | float | 0.0..2.0 (tested 0.25..1.75) | `1.0` | advanced | content.flora, terrain_fn | content.flora | Multiplier on every biome flora[] and ground_cover[] density; 1.0 = the biome files (and the reference slice). |
| `content.clutter` | float | 0.0..2.0 | `1.0` | advanced | content.building | content.interior_clutter | Interior dressing density. |
| `content.age_bias` | float | -1.0..1.0 | `0.0` | advanced | content.building | content.building | -1 freshly built .. +1 ancient and patched. |
| `content.storeys_max` | int | 1..3 (tested 1..2) | `2` | advanced | content.building | content.building | Max storeys (3 is experimental). |
| `content.ruin_frequency` | float | 0.0..3.0 | `1.0` | advanced | chronicle.history, content.settlement | content.ruins | Abandoned/ruined sites kept and built over. |
| `content.history_marks` | float | 0.0..2.0 | `1.0` | advanced | content.building, content.settlement | content.ruins | How strongly sieges, fires, booms, plagues and conquests stay visible in buildings (0 = rebuilt seamlessly). |
| `content.lock_rate` | float | 0.0..3.0 | `1.0` | advanced | content.building | content.interior_clutter | Share and tier of locked doors and containers (drawn on CNT_Interior). |
| `tone.audio_variety` | float | 0.0..2.0 | `1.0` | advanced | audio | bubble.local | Sound variation: material sfx, bark voices, ambience (bubble.local). *(live)* *(scope: player)* |

### Dungeons (`dungeon`)

Depth, loops, set pieces, eras, traps, loot.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `dungeon.depth` | int_range | 1..6 | `[1, 3]` | advanced | content.dungeon | content.dungeon | Levels per dungeon. |
| `dungeon.loop_ratio` | float | 0.0..1.0 | `0.3` | advanced | content.dungeon | content.dungeon | Share of mission-graph edges that loop. |
| `dungeon.set_pieces` | int_range | 0..3 | `[1, 2]` | advanced | content.dungeon | content.dungeon | Hero rooms per dungeon. |
| `dungeon.era_layers` | int | 1..2 | `2` | advanced | content.dungeon | content.dungeon | Max era layers. |
| `dungeon.trap_rate` | float | 0.0..2.0 | `1.0` | advanced | content.dungeon | content.dungeon | Trap density. |
| `dungeon.loot_richness` | float | 0.0..3.0 | `1.0` | advanced | content.loot | content.loot, quests.rewards | Loot table quality/quantity. |
| `dungeon.delve_setting` | enum | lantern_lit \| wayfarer \| old_blood \| no_quarter | `"wayfarer"` | basic | player, combat | - | How the places below fight you and what they leave you (data/dungeons/db/delve_settings.json, docs/cloud/db/DIFFICULTY.md). Each setting changes the dwellers' wits (how far they notice you, whether they circle to your flank, call for help and fall back), their numbers (pack sizes, wanderers, a boss's escort; more for players who go down together, bounded), their damage, their tells (wind-up length, never under the telegraph floor, and a called heavy blow) and the supplies you find, never their health. lantern_lit = for a first delve; wayfarer = the places as they are; old_blood = for a veteran; no_quarter = they fight to the last. The reading at a dungeon's mouth and the nearest settlement's talk say how dangerous a place is for you; a fall below becomes a story (DelveDefeat). Never read by the Chronicle. *(live)* *(scope: player)* |

### Quests (`quests`)

Density, moot, clocks, twists, director, hints.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `quests.density` | float | 0.0..3.0 (tested 0.3..2.0) | `1.0` | basic | chronicle.quests | quests.templates | Situations surfaced as quests. |
| `quests.moot_enabled` | bool |  | `true` | advanced | chronicle.quests | - | Quests can be solved by others. |
| `quests.twist_rate` | float | 0.0..1.0 | `0.3` | advanced | chronicle.quests | quests.twists | Chance a quest gets a beat-template twist. |
| `quests.director_strength` | enum | off \| gentle \| normal \| insistent | `"normal"` | advanced | director | director.nudge | How hard the situation director nudges the sim near the player. |
| `quests.journal_hints` | enum | full \| light \| none | `"light"` | advanced | ui | - | Journal guidance. *(live)* *(scope: player)* |
| `quests.reward_scale` | float | 0.25..3.0 | `1.0` | advanced | chronicle.quests | quests.rewards | Quest reward size (scales QST_Reward; split from dungeon.loot_richness). |
| `quests.complication_rate` | float | 0.0..2.0 | `1.0` | advanced | chronicle.quests | quests.complications | How often a Situation spawns a complication (QST_Complication). 0 = none. |
| `quests.callback_rate` | float | 0.0..2.0 | `1.0` | advanced | chronicle.quests | quests.callbacks | Delayed consequence callbacks with real people (QST_Callback). 0 = consequences never come back to you. |
| `quests.lure_rate` | float | 0.0..2.0 | `1.0` | advanced | chronicle.quests, director | quests.templates | How often 'opportunity' Situations (treasure rumours, contests, ruins, pilgrimages, bounties) appear. |
| `quests.opening_hook` | bool |  | `true` | basic | director, chronicle.quests | director.nudge | Arrival start picker: the start guarantees a loud notable, a boiling Situation, a dark POI in sight, a physics toy and a personal tie (QST_Director key 0). |
| `quests.arrival_director_days` | int | 0..5 | `2` | advanced | director | director.nudge | Game days the director stays in arrival mode after jump-in. |

### Dialogue & Text (`dialogue`)

How people talk: verbosity, variety, quirks, barks, persuasion (DIALOGUE.md).

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `dialogue.verbosity` | enum | terse \| normal \| chatty | `"normal"` | basic | dialogue, ui | dialogue.lines | Optional clauses kept; terse suits fast players. *(live)* *(scope: player)* |
| `dialogue.variety` | float | 0.0..2.0 | `1.0` | advanced | dialogue | dialogue.lines | Flattens or sharpens line weights; 0 = each person repeats their most characteristic lines. |
| `dialogue.quirk_tics` | float | 0.0..2.0 | `1.0` | advanced | dialogue | dialogue.lines | How often quirks interrupt speech (the first-meeting tic stays guaranteed). |
| `dialogue.deed_talk` | float | 0.0..3.0 (tested 0.5..2.0) | `1.0` | advanced | dialogue | dialogue.lines | How readily people bring up your deeds. |
| `dialogue.bark_rate` | float | 0.0..3.0 | `1.0` | advanced | dialogue | bubble.local | Ambient bark frequency. *(live)* |
| `dialogue.persuasion_difficulty` | float | 0.25..3.0 | `1.0` | advanced | dialogue, player | dialogue.persuasion | Divides attitude success chances. |

### Crafting (`crafting`)

Forging, cooking and alchemy derived from materials; NPC CraftProfiles; bounded item promotion (CRAFTING.md).

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `crafting.complexity` | enum | simple \| standard \| deep | `"simple"` | advanced | player, ui | - | simple: process auto-optimal for your skill, 3 numbers on the card; standard: you choose fuel, quench and temper, hammer timing counts half; deep: exact numbers, every parameter. Per-player preference; the committed craft command carries the chosen parameters. Default revisited after the M7 playtest. *(scope: player)* |
| `crafting.variance` | float | 0.0..2.0 | `1.0` | advanced | crafting | crafting.variance, crafting.local | Craft variance (CRF_Variance spread). 0 = perfectly repeatable. |
| `crafting.discovery` | enum | open \| journal \| hidden | `"journal"` | advanced | crafting, ui | - | How material properties are revealed. |
| `crafting.spoilage` | float | 0.0..3.0 | `1.0` | advanced | crafting, player, chronicle.economy | crafting.feasts, crafting.local | Food and potion decay rate; 0 = never spoils. |
| `crafting.buff_strength` | float | 0.0..2.0 | `1.0` | advanced | crafting, player | - | Food and drink buff magnitudes. |
| `crafting.power_cap` | float | 0.7..1.3 (tested 0.9..1.1) | `1.0` | advanced | crafting, combat | - | Scales the 1.40 x base damage ceiling for crafted items. |
| `crafting.max_quirks` | int | 0..2 | `2` | advanced | crafting | - | Quirks per item. Capped at 2 by Item.quirks u8[2]. |
| `crafting.regional_spread` | float | 0.0..2.0 | `1.0` | advanced | crafting, content.npc, chronicle.economy | crafting.profiles | How strongly regional NPC goods differ (0 = everyone makes the same item). |
| `crafting.resource_personality` | float | 0.0..2.0 | `1.0` | advanced | chronicle.people | people.traits | How much local resources nudge trait means at genesis. |
| `crafting.lore_density` | float | 0.0..3.0 | `1.0` | advanced | crafting, content.loot | crafting.lore | Masters, notes and books that teach crafting. |
| `crafting.feast_impact` | float | 0.0..2.0 | `1.0` | advanced | chronicle.people, crafting | crafting.feasts | Opinion and fame from feasts. |
| `crafting.station_required` | bool |  | `true` | advanced | crafting | - | False = craft anywhere (relaxed). |
| `crafting.promoted_cap` | int | 16..256 | `64` | advanced | crafting, perf | - | Promoted Item entities per player before least-recently-referenced demotion (bounds entity growth). |
| `crafting.settlement_item_cap` | int | 0..32 | `8` | advanced | crafting, perf | - | Promoted Item entities held by NPCs per settlement (GAPS P8). |
| `crafting.cold_short` | bool |  | `true` | advanced | crafting | - | Bog iron's cold-short flaw (brittle in frost). Its own toggle (lead decision 2026-12-10) so taiga campaigns can drop it without crafting.max_quirks = 0. |

### Player (`player`)

Progression, needs, companions, camera, crime.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `camera.default` | enum | first_person \| third_person | `"first_person"` | basic | player | - | Starting camera; both are always available. **[owner #2]** *(live)* *(scope: player)* |
| `player.skill_rate` | float | 0.25..4.0 | `1.0` | advanced | player | - | Use-based skill gain speed. |
| `player.perk_pace` | float | 0.5..2.0 | `1.0` | advanced | player | - | Perk threshold scale. |
| `player.morphology` | enum | off \| tint \| ~~full~~ | `"tint"` | advanced | player, content.npc | - | Deeds marking the body. |
| `player.companion_cap` | int | 0..4 | `4` | advanced | player | - | Max travelling companions. |
| `player.companion_death` | bool |  | `true` | advanced | player | - | Companions can die permanently. |
| `player.needs` | enum | off \| wet_cold \| full | `"wet_cold"` | advanced | player, conditions, crafting | - | Survival needs (GAPS G-5). off: none. wet_cold: body temperature from MatterSim ambient + soak + clothing insulation; cold slows stamina regen then grip; hypothermia downs you (a 'rescued' defeat). full: wet_cold + hunger (one meal per game day restores; two missed meals give -25% stamina regen; never kills, it downs) + fatigue (sleep resets; 48 h awake blurs vision and slows Will regen). Cooked-food buffs apply at every setting (CRAFTING §9). full lands at M11. |
| `player.crime_witnesses` | enum | lenient \| realistic \| omniscient | `"realistic"` | advanced | player, chronicle.people | crime.witness | How crimes are noticed. |
| `player.property_upkeep` | float | 0.0..3.0 | `1.0` | advanced | player, chronicle.economy | - | Property costs. |
| `player.background_mode` | enum | generated \| preset \| custom | `"generated"` | advanced | ui, chronicle.people | player.backgrounds | Default background picker mode. |
| `player.gather_yield` | float | 0.0..3.0 | `1.0` | advanced | player, chronicle.player | player.gather | Yield of mining, foraging, hunting and fishing (PLR_Gather). |
| `player.farm_variance` | float | 0.0..2.0 | `1.0` | advanced | player, chronicle.player | player.farm | Spread of crop and livestock yields on the player's farm (PLR_Farm). |
| `player.gamble_luck` | float | 0.0..2.0 | `1.0` | advanced | chronicle.player | player.gamble | House edge in dice and card games (PLR_Gamble; 1 = the owner's Greed sets the edge). |
| `player.watch_shift_pay` | int | 0..500 | `18` | advanced | player | - | Copper the road watch pays a ranked member (Initiate and up) for one guard shift; doubled while the realm is at war (P5 rank verbs, data/progression/rank_privileges.json). *(live)* *(scope: player)* |
| `player.requisition_days` | int | 1..60 | `7` | advanced | player | - | Days between two requisitions of gear from the realm's stores at the drill ring (Sworn rank verb). *(live)* *(scope: player)* |
| `player.levy_days` | int | 1..60 | `7` | advanced | player | - | Days the realm's levy garrisons the player's estate when a Warden calls on it. *(live)* *(scope: player)* |
| `player.war_band_scale` | float | 0.25..3.0 | `1.0` | advanced | player | - | Multiplier on the war band a rank may lead (max_band_size: 0/2/4/8/12/20 fighters from Outsider to Councillor). *(live)* *(scope: player)* |
| `player.manor_raid_rate` | float | 0.0..4.0 | `1.0` | advanced | player | - | Multiplier on the daily raid risk of the player's estate (from hostile hosts near the town, its unrest and a siege). *(live)* *(scope: player)* |
| `player.manor_produce_scale` | float | 0.0..3.0 | `1.0` | advanced | player | - | Multiplier on the produce the estate's tenants deliver each week (sold at the valley market's price). *(live)* *(scope: player)* |
| `player.manor_war_tax` | int | 0..2000 | `150` | advanced | player | - | Basis points added to an estate's tax rate for each war its realm fights (when Chronicle does not expose the realm's own tax rate). *(live)* *(scope: player)* |
| `start.place` | enum | hub \| any \| hamlet_1 \| hamlet_2 \| hamlet_3 \| hamlet_4 \| hamlet_5 \| hamlet_6 \| hamlet_7 \| hamlet_8 | `"hub"` | hidden | player | - | Where this player's New Journey begins: hub = Belorgard (the hand-built village, the default), hamlet_N = that settlement of the region round it (only offered when the region is on and data/world/journey_starts.json opens the country; the New Journey page lists them by name), any = one of them chosen by the seed. The traveller arrives on the settlement's road at dusk with a bed waiting at its inn. Never read by the Chronicle. *(scope: player)* |

### Travel (`travel`)

Encounters, fast travel, mounts.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `travel.encounter_rate` | float | 0.0..3.0 | `1.0` | advanced | player, chronicle.history | travel.encounters | Encounter roll scale along fast-travel paths (encounters are real nearby Parties). |
| `travel.fast_travel` | enum | off \| roads \| anywhere | `"roads"` | advanced | player | - | Fast travel availability. |
| `travel.mounts` | bool |  | `true` | advanced | player | - | Mounts available. |

### System toggles (`systems`)

Whole systems on/off; every system must run with neighbours off.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `systems.magic` | bool |  | `true` | advanced | chronicle.history | - | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.religion` | bool |  | `true` | advanced | chronicle.history | people.faith | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.plague` | bool |  | `true` | advanced | chronicle.history | - | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.monsters` | bool |  | `true` | advanced | chronicle.history | - | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.migration` | bool |  | `true` | advanced | chronicle.history | people.migration | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.plots` | bool |  | `true` | advanced | chronicle.history | politics.plots | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.succession_crises` | bool |  | `true` | advanced | chronicle.history | politics.succession | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.dynamic_roads` | bool |  | `true` | advanced | chronicle.history | economy.roads | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.rumor_delay` | bool |  | `true` | advanced | chronicle.history | rumor.spread | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.weather` | bool |  | `true` | advanced | chronicle.history | - | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.fire_spread` | bool |  | `true` | advanced | chronicle.history | - | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |
| `systems.naval` | bool |  | `false` | advanced | chronicle.history | - | Whole-system toggle. Must run correctly with any neighbours off (toggle-matrix CI). |

### Performance budgets (`perf`)

Not RNG; budgets that keep huge worlds cheap.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `perf.bubble_radius_m` | float | 32.0..150.0 (m) | `48.0` | hidden | perf | - | Full-resolution bubble radius. *(scope: machine)* |
| `perf.notable_budget` | int | 500..20000 | `4000` | hidden | perf, chronicle.people | - | Max notables in the World tier; notable density auto-scales down to fit on huge worlds. |
| `perf.max_settlements` | int | 10..5000 (tested 10..400) | `400` | hidden | perf, worldgen | - | Hard cap on settlements; on massive worlds density is lowered to fit (warned). |
| `perf.matter_radius_m` | float | 8.0..64.0 | `24.0` | hidden | perf, matter | - | MatterSim focus radius. *(scope: machine)* |
| `magic.cells_per_second` | int | 10000..400000 | `60000` | hidden | matter, perf | - | Per-second Bubble budget of MatterSim cells touched by magic. *(scope: machine)* |
| `magic.npc_cast_budget` | int | 0..16 | `4` | hidden | magic, perf | - | NPC casts per second in the Bubble. *(scope: machine)* |
| `magic.burning_cells_cap` | int | 1000..40000 | `6000` | hidden | matter, perf | - | Hard cap on fire cells from magic ignitions. *(scope: machine)* |
| `perf.quality` | enum | low \| medium \| high \| ultra \| custom | `"high"` | advanced | perf, ui | - | Quality preset (auto-detected on first run). Choosing an option writes the perf knobs it lists; custom writes nothing. World-shaping budgets (perf.notable_budget, perf.max_settlements) are world config and NOT part of it. *(scope: machine)* *(arrives M8)* Presets: low = `perf.bubble_radius_m=32.0`, `perf.matter_radius_m=12.0`, `perf.lod_ring_m=96.0`, `perf.light_pool=8`, `perf.flora_draw_scale=0.5`, `magic.cells_per_second=20000`; medium = `perf.bubble_radius_m=40.0`, `perf.matter_radius_m=18.0`, `perf.lod_ring_m=128.0`, `perf.light_pool=16`, `perf.flora_draw_scale=0.75`, `magic.cells_per_second=40000`; high = `perf.bubble_radius_m=48.0`, `perf.matter_radius_m=24.0`, `perf.lod_ring_m=192.0`, `perf.light_pool=32`, `perf.flora_draw_scale=1.0`, `magic.cells_per_second=60000`; ultra = `perf.bubble_radius_m=64.0`, `perf.matter_radius_m=32.0`, `perf.lod_ring_m=256.0`, `perf.light_pool=64`, `perf.flora_draw_scale=1.0`, `magic.cells_per_second=120000`. |
| `perf.lod_ring_m` | float | 64.0..512.0 (m) | `192.0` | hidden | perf, terrain_fn | - | Outer edge of the 1/4 m LOD ring; heightfield beyond. *(scope: machine)* |
| `perf.light_pool` | int | 4..128 | `32` | hidden | perf | - | Dynamic light pool size (carried lights, spell lights, fires; STYLE_RULES light priority). *(scope: machine)* |
| `perf.flora_draw_scale` | float | 0.25..1.0 | `1.0` | hidden | perf, content.flora | - | Share of planned flora instances drawn (presentation only; the plan is unchanged). *(scope: machine)* |

### Randomness (`rng`)

Per-domain salts: reroll one domain (names, politics, terrain...) while keeping the rest of the world. SIM_CONTRACT §13.2.

| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |
|---|---|---|---|---|---|---|---|
| `rng.salt.sys` | int | 0..4294967295 | `0` | advanced | chronicle.history | system.structural | Salt mixed into every 'sys' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.wg` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'wg' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.gen` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'gen' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.dem` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'dem' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.eco` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'eco' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.ppl` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'ppl' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.pol` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'pol' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.inj` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'inj' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.fire` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'fire' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.mon` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'mon' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.qst` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'qst' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.cnt` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'cnt' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.trv` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'trv' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.mag` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'mag' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.crf` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'crf' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |
| `rng.salt.plr` | int | 0..4294967295 | `0` | advanced | chronicle.history | - | Salt mixed into every 'plr' stream (SIM_CONTRACT §4.1). Change it to reroll this domain only. |

### Option migrations and aliases

Old option names are rewritten on load (§5.4). Aliases are names other design docs requested; they resolve to the listed knob and are never written.

| Knob or alias | Since schema | Mapping |
|---|---|---|
| `magic.schools` | 2 | pyre → heat, rime → cold, tempest → charge, earthcraft → earth, litany → sanctity |
| `start.season` (alias) | - | → `time.start_season` |

## 12. RNG stream registry (generated)

`world.seed` is the root of every stream and is deliberately not listed against one. Each stream below maps to at least one knob (lint L1). **Side**: `sim` streams are drawn by Chronicle through the C++ `Stream` constants listed (SIM_CONTRACT §4.3; lint L10 checks the two lists agree); `planner` streams are drawn by content planners from a plan seed that Chronicle derives on the listed `CNT_*` constant; `local` streams are the Bubble's `LocalRng`, outside the determinism contract (Invariant 2) but still parameterised.

| Stream | Side | C++ `Stream` constants | Knobs that parameterise it | Note |
|---|---|---|---|---|
| `worldgen.height` | sim | WG_Height, WG_Warp | `world.size`, `world.size_km`, `world.aspect`, `world.landmass`, `world.sea_level`, `world.mountainousness` |  |
| `worldgen.rivers` | sim | WG_Rivers | `world.river_density`, `world.lake_density` |  |
| `worldgen.climate` | sim | WG_Climate | `world.climate`, `world.climate_spread`, `world.climate_axis`, `world.rainfall` |  |
| `worldgen.biome` | sim | WG_Biomes | `biomes.enabled`, `biomes.weights`, `biomes.target_count`, `biomes.patch_scale_km`, `biomes.climate_fidelity`, `biomes.overlay_rate`, `biomes.edge_blend_m` |  |
| `worldgen.resources` | sim | WG_Resources | `world.resource_richness` |  |
| `worldgen.sites` | sim | WG_SiteFounding | `settlement.density`, `settlement.size_distribution`, `world.wilderness_share` |  |
| `worldgen.poi` | sim | WG_POI, WG_Lairs, CNT_BiomePOI | `world.poi_density`, `world.dungeon_density`, `content.dark_places` |  |
| `worldgen.culture` | sim | WG_Cultures | `culture.count`, `culture.style_spread` |  |
| `worldgen.factions` | sim | WG_Factions | `politics.realm_count`, `politics.minor_realms`, `politics.max_realm_share`, `politics.government_mix`, `politics.independents`, `factions.guilds`, `factions.cults`, `factions.bandits`, `factions.orders`, `factions.monster_tribes` |  |
| `people.traits` | sim | GEN_Traits, GEN_Ambition | `people.trait_spread`, `people.hardship_imprint`, `crafting.resource_personality` |  |
| `people.quirks` | sim | GEN_Quirks | `people.quirk_count` |  |
| `people.names` | sim | GEN_Name | `people.name_style`, `culture.border_blend` |  |
| `people.looks` | sim | GEN_Look, CNT_NpcLook | `content.variety`, `people.uniqueness_strictness`, `culture.border_blend` |  |
| `people.decisions` | sim | PPL_Decision | `sim.dynamism` |  |
| `people.demography` | sim | DEM_Birth, DEM_Death, DEM_Marriage, DEM_Illness, DEM_Twins, DEM_NotableDeath | `people.demography_rate` |  |
| `rumor.spread` | sim | PPL_Rumour, TRV_News | `people.rumor_speed`, `systems.rumor_delay` |  |
| `economy.shocks` | sim | ECO_Production, ECO_Price | `economy.volatility` |  |
| `economy.caravans` | sim | ECO_Caravan, ECO_Trade | `economy.caravan_density` |  |
| `politics.plots` | sim | POL_Plot | `politics.plot_rate`, `systems.plots` |  |
| `politics.war` | sim | POL_War | `politics.war_frequency`, `politics.war_curve` |  |
| `politics.succession` | sim | POL_Succession | `politics.succession_laws`, `systems.succession_crises`, `politics.election_volatility` |  |
| `politics.colonies` | sim | POL_Colony | `politics.colony_founding` |  |
| `history.injectors` | sim | INJ_Roll, INJ_Plague, INJ_Drought, INJ_MonsterMigration, INJ_Omen, INJ_Prophet, INJ_OreStrike | `sim.injector_rate`, `sim.injector_set`, `sim.dynamism` |  |
| `history.dark_events` | sim | INJ_DarkEvent | `content.dark_events` |  |
| `monsters.lairs` | sim | MON_LairGrowth, MON_Spawn, MON_Bestiary | `monsters.pressure`, `monsters.lair_growth`, `monsters.species_set`, `monsters.undead`, `monsters.night_bonus`, `monsters.growth_cadence`, `monsters.brood_pulse`, `monsters.named_rate`, `monsters.recolonize_years` |  |
| `monsters.raids` | sim | MON_Raid, MON_Migrate, MON_Hunt | `monsters.raid_rate`, `monsters.migration_rate` |  |
| `weather.fronts` | sim | TRV_Weather | `weather.variability`, `weather.severity`, `weather.biome_specials` |  |
| `quests.templates` | sim | QST_Detect, QST_Beat | `quests.density`, `quests.lure_rate` |  |
| `quests.twists` | sim | QST_Twist | `quests.twist_rate` |  |
| `quests.clocks` | sim | QST_Moot | `quests.clock_speed` |  |
| `director.nudge` | sim | QST_Director | `quests.director_strength`, `quests.opening_hook`, `quests.arrival_director_days` |  |
| `content.building` | planner | CNT_BuildingPlan | `content.variety`, `content.age_bias`, `content.storeys_max`, `culture.biome_adaptation`, `content.whimsy` |  |
| `content.settlement_layout` | planner | CNT_SettlementPlan | `settlement.firebreak_density`, `content.variety`, `settlement.walls_threshold`, `settlement.district_contrast`, `settlement.rural_spread` |  |
| `content.interior_clutter` | planner | CNT_Interior | `content.clutter`, `content.lock_rate` |  |
| `content.flora` | planner | CNT_Flora | `content.flora_density`, `content.whimsy`, `content.variety`, `biomes.edge_blend_m` |  |
| `content.ruins` | planner | CNT_Ageing | `content.ruin_frequency`, `content.history_marks` |  |
| `content.dungeon` | planner | CNT_DungeonPlan | `dungeon.depth`, `dungeon.loop_ratio`, `dungeon.set_pieces`, `dungeon.era_layers`, `dungeon.trap_rate` |  |
| `content.loot` | sim | CNT_Loot | `dungeon.loot_richness` |  |
| `fire.town_ignition` | sim | FIRE_Ignite | `sim.town_fire_rate`, `magic.fire_spread_in_towns`, `magic.fire_spread_rate` |  |
| `fire.response` | sim | FIRE_Response | `sim.fire_response`, `sim.fire_brigade_share`, `sim.fire_response_delay_s`, `sim.firebreak_demolition` |  |
| `fire.rebuild` | sim | FIRE_Rebuild | `sim.rebuild_rate` |  |
| `biome.quirks` | planner | CNT_BiomeQuirk | `biomes.quirk_intensity` |  |
| `travel.encounters` | sim | TRV_Encounter | `travel.encounter_rate` |  |
| `player.backgrounds` | sim | GEN_Background | `player.background_mode`, `start.near_holiday_days`, `time.start_season` |  |
| `combat.local` | local | - | `combat.difficulty`, `combat.style` | Local tier, not in the determinism contract (Invariant 2); still parameterised. |
| `magic.surges` | sim | MAG_Surge | `magic.wild_surges` |  |
| `magic.backlash` | sim | MAG_Backlash | `magic.backlash` |  |
| `crime.witness` | sim | PPL_Witness | `player.crime_witnesses` |  |
| `matter.local` | local | - | `magic.fire_spread_rate`, `biomes.quirk_intensity` | MatterSim's own per-tick rng (non-deterministic by contract); parameterised by fire/biome knobs. |
| `system.structural` | sim | SYS_ApplyOrder, SYS_IdSalt, SYS_Diag | `rng.salt.sys` | Structural: apply-order shuffle, ID-hash salt, diagnostics. No intensity; salt only (SIM_CONTRACT §13.3). |
| `worldgen.provinces` | sim | WG_Provinces | `world.province_scale`, `world.size` |  |
| `economy.roads` | sim | WG_Roads, ECO_RoadDecay | `economy.road_decay`, `systems.dynamic_roads` |  |
| `settlement.growth` | sim | ECO_Growth | `settlement.growth_rate`, `settlement.seat_grandeur` |  |
| `people.talents` | sim | GEN_Attributes, GEN_Skills | `people.talent_spread` |  |
| `people.faith` | sim | GEN_Faith | `people.faith_diversity`, `systems.religion` |  |
| `people.migration` | sim | DEM_Migration | `people.migration_rate`, `systems.migration` |  |
| `people.opinion` | sim | PPL_Opinion, PPL_Memory | `people.opinion_volatility`, `people.memory_cap` |  |
| `people.deceit` | sim | PPL_Lie | `people.deceit_rate` |  |
| `people.schedules` | sim | PPL_Schedule, PPL_CatchUp | `people.schedule_jitter` |  |
| `politics.diplomacy` | sim | POL_Diplomacy | `politics.diplomacy_rate` | Peace and peaceful annexation. |
| `politics.revolt_response` | sim | POL_RevoltResponse | `politics.revolt_response` |  |
| `politics.policy` | sim | POL_Policy | `politics.policy_churn` |  |
| `politics.admin` | sim | POL_Admin | `politics.admin_capacity_mult` |  |
| `politics.justice` | sim | POL_Justice | `politics.law_harshness` |  |
| `combat.autoresolve` | sim | POL_Battle | `combat.autoresolve_variance` | Off-screen battles (World tier). Bubble fights use combat.local. |
| `fire.spread` | sim | FIRE_Spread | `magic.fire_spread_rate`, `magic.fire_spread_in_towns`, `settlement.firebreak_density` | Abstract spread outside the Bubble (SIM_CONTRACT §12). |
| `fire.casualties` | sim | FIRE_Casualty | `sim.fire_lethality` |  |
| `combat.defeat` | sim | TRV_Defeat | `combat.defeat_outcomes`, `combat.permadeath`, `combat.wounds`, `combat.npc_mercy` |  |
| `magic.npc_casting` | sim | MAG_NpcCaster | `magic.npc_casters`, `magic.legality` |  |
| `bubble.local` | local | - | `content.whimsy`, `content.variety`, `dialogue.bark_rate`, `tone.audio_variety` | Bubble LocalRng: critter wander, particles, bark choice. Non-deterministic by contract; never reaches the sim except through a journaled Deed. |
| `worldgen.lore` | sim | WG_Faiths, WG_Myth, WG_Calendar | `culture.lore_variety`, `people.faith_diversity`, `culture.holiday_density`, `culture.minor_observances` | Pantheons, world myth, non-core holidays and per-settlement observances (CULTURES). |
| `worldgen.ley` | sim | WG_Ley | `magic.ley_density`, `magic.prevalence` | Ley-node placement at worldgen (MAGIC). |
| `history.eras` | sim | GEN_EraName | `history.era_min_years`, `history.chronicler_bias` | Era names (CULTURES). |
| `monsters.responses` | sim | MON_Response | `monsters.sim_coupling` | Every non-spawn monster sim_responses roll; the other system's stream stays as handoff_stream (MONSTERS). |
| `quests.complications` | sim | QST_Complication | `quests.complication_rate` | Complications spawned by Situations (QUESTS). |
| `quests.callbacks` | sim | QST_Callback | `quests.callback_rate` | Delayed consequence callbacks; separate from QST_Beat so callbacks never shift frame draws (QUESTS). |
| `quests.rewards` | sim | QST_Reward | `quests.reward_scale`, `dungeon.loot_richness` | Quest rewards (split from content.loot, QUESTS §12). |
| `content.text` | planner | CNT_Text | `history.chronicler_bias`, `content.variety` | Books, notices, ballads, epitaphs (DIALOGUE). |
| `combat.loadout` | planner | CNT_Loadout | `combat.arms_level`, `content.variety` | NPC weapons and armour, separate from CNT_NpcLook (COMBAT). |
| `monsters.looks` | planner | CNT_MonsterLook | `content.variety` | Per-individual monster jitter and marks (MONSTERS). |
| `content.settlement_identity` | planner | CNT_SettlementIdentity | `settlement.identity_strength` | Identity-slot tie-breaks (CULTURES settlement identity layer). |
| `magic.aptitude` | sim | MAG_Aptitude | `magic.prevalence`, `people.talent_spread` | Who is a caster and in which schools, at genesis or promotion (entity = person, key 0). |
| `magic.lore` | sim | MAG_Lore | `magic.lore_density`, `magic.prevalence` | Tutor and tome contents. |
| `magic.guilds` | sim | MAG_Guild | `magic.guild_politics`, `magic.prevalence` | Guild founding, schisms, licensing raids, successions. |
| `magic.witch_hunts` | sim | MAG_WitchHunt | `magic.witch_hunts`, `magic.legality`, `politics.law_harshness` | The only witch-trial source (false accusations use PPL_Lie). |
| `dialogue.lines` | local | - | `dialogue.variety`, `dialogue.verbosity`, `dialogue.quirk_tics`, `dialogue.deed_talk` | Line choice (Bubble LocalRng). |
| `dialogue.persuasion` | local | - | `dialogue.persuasion_difficulty` | Attitude checks (Bubble LocalRng); the outcome reaches the sim as a Deed. |
| `magic.local` | local | - | `magic.cast_variance`, `magic.wild_surges` | Bolt spread, arc jitter, rune glyph look (Bubble only). |
| `crafting.variance` | sim | CRF_Variance | `crafting.variance` | The only randomness in a craft: bell() on quality. Entity = crafter, key = craft serial. |
| `crafting.profiles` | sim | CRF_Profile | `crafting.regional_spread`, `content.variety` | CraftProfile tie-breaks and representative skill. Entity = settlement, key = profile rev. |
| `crafting.lore` | sim | CRF_Repertoire | `crafting.lore_density` | Masters' techniques; book contents. Entity = person, key 0. |
| `crafting.feasts` | sim | CRF_Feast | `crafting.feast_impact`, `crafting.spoilage` | Food sickness for any eater; lean holiday feasts. Entity = eater, key = meal serial. |
| `crafting.look` | planner | CNT_ItemLook | `content.variety` | Item shape-score jitter; flecks and veins use hash3(look_seed). |
| `crafting.local` | local | - | `crafting.variance`, `crafting.spoilage` | Cosmetic only: sparks, sizzle, steam puffs. Never changes committed state. |
| `player.gather` | sim | PLR_Gather | `player.gather_yield` | Ore drops, catches, foraging yields of a player's gather command. Entity = player Person, key = the player's gather serial. |
| `player.farm` | sim | PLR_Farm | `player.farm_variance` | Player farm yields (closed form while away). Entity = plot Building, key = harvest day. |
| `player.disease` | sim | PLR_Disease | `people.disease_virulence` | Personal disease catch and stages. Entity = player Person, key = exposure tick. |
| `player.gamble` | sim | PLR_Gamble | `player.gamble_luck` | Dice and cards (the stake changes state, so not LocalRng). Entity = player Person, key = hand serial. |
| `bubble.fauna` | local | - | `monsters.fauna_density` | Huntable game spawns around a player (Bubble LocalRng); a kill reaches the sim as a Deed. |
| `people.animals` | sim | GEN_AnimalTraits | `people.trait_spread` | Animal genesis (mount and pet temper). Entity = Animal id, key 0. |
| `crime.verdict` | sim | POL_Verdict | `politics.law_harshness` | Trial verdicts from the culture's punishments table (GAPS G-19). |

## 13. Validation rules (generated)

| Id | Severity | Fires when | Message / action |
|---|---|---|---|
| R01_stagnant_empire | warn | `politics.realm_count.max <= 1` AND `politics.max_realm_share >= 0.9` AND `politics.admin_capacity_mult >= 1.5` | One realm with huge admin capacity never fractures: nothing will happen. Suggest: `politics.admin_capacity_mult=0.8` |
| R02_town_inferno | warn | `magic.fire_spread_in_towns == true` AND `sim.fire_response == "none"` AND `sim.town_fire_rate >= 1.0` | Towns can burn with nobody fighting the fire: expect most towns to be ruins by year 50. Suggest: `sim.fire_response="basic"` |
| R03_empty_world | warn | `settlement.density < 0.4` AND `monsters.pressure in ["high", "very_high"]` AND `quests.director_strength in ["off", "gentle"]` | Sparse settlements, strong monsters and a weak director: long empty walks and early collapse. Suggest: `quests.director_strength="normal"` |
| R04_massive_world | warn | `$world.edge_km > 8` | Above the tested size: World tier only far away; notable density auto-scaled to perf.notable_budget; first generation can take minutes. Auto: `scale_notables_to_budget`. |
| R05_massive_settlements | adjust | `$settlements.expected > "perf.max_settlements"` | Expected settlements exceed perf.max_settlements; settlement.density is lowered to fit. Auto: `clamp_settlement_density`. |
| R06_too_few_biomes | error | `$biomes.enabled_surface_count < 3` | Enable at least 3 non-overlay surface biomes. |
| R07_no_habitable_biome | error | `$biomes.max_habitability < 0.5` | No enabled biome has habitability >= 0.5: settlements cannot be founded. |
| R08_climate_mismatch | warn | `$biomes.climate_coverage < 0.6` | Enabled biomes cover < 60% of this world's climate range; unmatched cells fall back to the nearest envelope (looks patchy). Suggest: `biomes.climate_fidelity=0.4` |
| R09_weights_zero | error | `$biomes.weight_sum <= 0` | All enabled biome weights are zero. |
| R10_realm_range | error | (`politics.realm_count.min > "politics.realm_count.max"` OR `politics.minor_realms.min > "politics.minor_realms.max"`) | Range minimum is above maximum. |
| R11_no_factions_ever | error | `politics.realm_count.max == 0` AND `politics.minor_realms.max == 0` AND `politics.colony_founding <= 0` | No realms and no colony founding: no faction can ever exist. Suggest: `politics.colony_founding=1.0` |
| R12_magic_off_but_configured | info | (`magic.prevalence == "none"` OR `systems.magic == false`) | Magic is off: schools, NPC casters, surges and legality are ignored (fire still spreads from hearths and lightning). |
| R13_monsters_off | info | (`systems.monsters == false` OR `monsters.pressure == "none"`) | No monsters: lair POIs become ruins; threat Situations come from bandits and wars only. |
| R14_stagnation | warn | `sim.dynamism in ["calm", "low"]` AND `sim.injector_rate < 0.3` AND `sim.stagnation_guard == false` | Low dynamism, almost no injectors and no stagnation guard: the forecast will likely say 'stagnant'. |
| R15_quest_clocks_vs_travel | warn | `quests.clock_speed >= 2.0` AND `time.travel_compression < 60` | Fast quest clocks with slow travel: most quests go moot before you arrive. Suggest: `quests.clock_speed=1.0` |
| R16_short_days_full_needs | warn | `time.day_length_min < 15` AND `player.needs == "full"` | Very short days with full needs: eating and sleeping every few minutes. |
| R17_no_epoch_ruins | info | `history.epoch_years == 0` AND `content.ruin_frequency > 0` | No history: ruins, warscars and burned districts come only from worldgen seeds, not events. |
| R18_gore_off_dark_places | info | `content.gore == "off"` AND `content.dark_places > 0` | Dark places still appear with their gore 'off' variants (empty nooses, sealed coffins). |
| R19_permadeath_brutal | info | `combat.permadeath == true` AND `combat.difficulty in ["hard", "brutal"]` | Permadeath with hard combat: expect short lives. |
| R20_overlay_without_hosts | warn | `$biomes.overlays_without_host > 0` | An enabled overlay biome has no enabled host biome; it will never appear. |
| R21_fire_off_but_response | info | `magic.fire_spread_in_towns == false` AND `sim.fire_response != "none"` | Town fire spread is off; brigades still answer single-building fires. |
| R22_dark_age_blight | warn | `biomes.dynamic_overlays == true` AND `sim.injector_set contains "blight_spread"` AND `magic.prevalence in ["none", "rare"]` | Blight can spread but Sanctity is rare: the blight may swallow whole provinces. Suggest: `magic.prevalence="common"` |
| R23_directional_assist | info | `combat.style == "simple"` AND `combat.directional_assist != 0.5` | combat.directional_assist only applies to the directional style. |
| R24_target_biomes_vs_area | info | `biomes.target_count > "$biomes.area_cap"` | More biomes requested than the world area fits at this patch scale; lower biomes.patch_scale_km or grow the world. |

## 14. Open items

- **C++ loader** (M1 Track S): a vendored JSON parser plus decimal→16.16 conversion, `Knobs` table, rule evaluator and `chronicle_cli --config <record.json>`.
- **GDScript `Knobs` autoload and schema-driven setup UI** (M6). The UI is generated from `groups`, `tier`, `type`, `options`, `range` and `doc`.
- **Knob-sweep CI (L9)** and **toggle-matrix CI** (§5.3) need the M1 Chronicle.
- **Theme packs** may add knobs under `theme.<pack>.*` with the same declaration format. `theme_scoped` knobs read their meaning from the pack.
- **`player`-scope storage** (M4 with the PlayerSlot table): per-slot values in `PLYR`; until then the single player's values sit in the config record like any knob.
- **`knob_ids.h`** is stale until Chronicle regenerates it from schema v2 (SIM_CONTRACT §19.1 item 2); `KnobId`s of v1 knobs do not move.

## 15. Change log

| Version | Date | Change |
|---|---|---|
| v1 | 2026-12-10 | M0 schema: 192 knobs, 70 streams, 24 rules, 6 presets; M0 review added `live`, `divides`/`multiple_of`, stream `side`/`enum`, L10/L11. |
| v2 | 2026-12-10 | Registry integration pass (DESIGN_DATA_INDEX §5/§6a, STRUCTURES, CRAFTING, GAPS, MULTIPLAYER_READY; SIM_CONTRACT v0.3). **275 knobs** (83 appended, none removed or reordered): quests (reward_scale, complication_rate, callback_rate, lure_rate, opening_hook, arrival_director_days), new `dialogue` group (6), history (chronicler_bias, era_min_years), cultures (culture.enabled/weights over 10 people cultures, lore_variety, holiday_density, border_blend, minor_observances), settlement identity and districts, 14 magic, 6 combat, 7 monsters, new `crafting` group (15), 9 GAPS knobs, `perf.quality` + 3 perf budgets, `rng.salt.crf`, `rng.salt.plr`. New systems `dialogue`, `content.text`, `crafting`, `chronicle.player`, `bubble`, `audio`. **101 streams** (31 new registry entries, 16 changed; `QST_Reward` split into `quests.rewards`). New fields `scope`, enum `presets`; new top-level `option_migrations`, `requested_aliases`. `magic.schools` options renamed to substance ids; `time.start_season` default `random`; `player.needs` gains `full`. Presets stamped `schema_version: 2`; Frontier Colonies and Dark Age set `combat.arms_level: 1.5`. Lint L12–L27. `config_docs` shows scope, milestone and presets and a migrations table. |

**Data debt found by the v2 lint** (warnings; the owning area fixes the data, then L17/L22 become errors):
- `data/cultures/imperial.json → law.policy_bias.census`: `census` is not a policy tag (add it to `_shared.json policy_tags` or drop it).
- `data/themes/fantasy/dialogue/request.json → request.beat.contest`: no template `contest` (the template is `contest_champion`).
- `data/structures/types/dark.json` type 3 `requires.situation: "plague"`: not a Situation kind (use `site.dark` plague or an Event condition).
- `docs/MONSTERS.md` and others still quote the stream numbers they requested; §4.3 of SIM_CONTRACT is canonical (L15 warns only when a doc quotes a different value).
