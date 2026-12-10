# Chronicle (M1 Track S: Chronicle core + watch)

World-tier history sim per `docs/SIM_CONTRACT.md` v0.2. It is a float-free C++20 library (`src/`) with three
hosts:
- `cli/chronicle_cli`, the headless runner;
- `gdx/`, its own GDExtension DLL (class `Chronicle`);
- `spikes/chronicle_view/`, the Godot 2D watch-mode viewer.

`theme/` turns name seeds, core tokens and events into words and colours, and is shared by the CLI and the DLL.
The library never sees theme nouns (`make lint`). Design notes, numbers and deviations: `docs/M1_TRACK_S.md`.

## Layout
| file | what |
|---|---|
| `src/fixed.h rng.h ids.h sim_time.h streams.h core_tokens.h` | fixed point, counter RNG, IDs (§5.3 `promoted_id`), calendar, streams, core tokens (8 goods, biome classes, events, ops) |
| `src/world.h world.cpp` | tables, person/household helpers (spawn, promote, kill + succession of office, marriage, rumours/Facts, opinions) |
| `src/map.h map.cpp` | Map grid (16 m cells): height, moisture, biome class, nearest settlement, province per cell |
| `src/worldgen.cpp` | knob resolution, year-0 world: map, settlements on resources, households by trade, routes, provinces, realms, notables, caravans |
| `src/sys_economy.cpp` | 8-good economy, caravans (Parties), abstract settlement fire + rebuild |
| `src/sys_people.cpp` | notables (life, marriage, births, rumours, opinions, plots), household demography |
| `src/sys_politics.cpp` | factions (tax, war, peace, levy, annex, plot discovery), injectors, armies, reactions (succession) |
| `src/apply.cpp` | serial appliers for the political/military ops; economy/people ops are applied in their own files |
| `src/chronicle.cpp` | scheduler: phases P0–P9, two-phase passes (parallel intent → sorted commands → serial apply) |
| `src/knob_ids.h` | GENERATED from `data/config/schema.json` by `tools/gen_knob_ids.py` (S14): `KnobId`, keys, types, rule ids; `Knobs` lookups use it, so a key missing from the schema does not compile |
| `src/rules.h rules.cpp` | C++ evaluator for the 24 validation rules (S14); Python twin `tools/rules_ref.py` |
| `src/save.cpp` | ONE serialiser for save/load and the state hash (§15, §16); chunks KNOB PERS HOUS SETL PROV FCTN PRTY EVNT INFO RELN SITU SCHD (+JRNL) |
| `theme/theme.*` | fantasy names, event sentences, realm/biome colours |
| `tools/` | `gen_knob_ids.py`, `rules_ref.py`, `rng_stream.cpp` (raw RNG output for PractRand, S13) |
| `gdx/` | `build.sh` (WSL, MinGW, private godot-cpp copy), `SConstruct`, `src/chronicle_gd.*` binding |

## Build (WSL `hymn`)
    make -j8          # build/linux/chronicle_cli
    make -j8 mingw    # build/mingw/chronicle_cli.exe (static)
    make lint cxx17   # forbidden-token lint; C++17 syntax check
    bash gdx/build.sh # build/gdx/chronicle.windows.template_debug.x86_64.dll (+ copy into spikes/chronicle_view/bin)

## Run
    chronicle_cli --preset ../data/config/presets/old_empire.json --seed 1 --years 100 [--hash] [--threads T]
                  [--nudge "ruler:bold:+10@y1"] [--set key=value]... [--summary] [--trace] [--profile] [--quiet]
                  [--save-at Y:file.sav]... [--load file.sav --schema ../data/config/schema.json]
                  [--verify-replay keyframe.sav snapshot.sav]
                  [--config record.json] [--rules] [--no-rules]
`--config` takes a preset or a saved Custom record (`format: realm-config`, `preset` + `overrides`). Every create
evaluates the validation rules: `error` rules refuse the config, `adjust` rules apply their fix (R05 trims
`settlement.density`), `warn` rules are printed. `--rules` prints the hits and every `$derived` value, then exits.

## Watch mode
    Godot_v4.8-beta5_win64_console.exe --path spikes/chronicle_view
Watch mode shows:
- the map: biomes, provinces, realm tint and borders;
- settlements sized by population, with markers for fire, famine and siege;
- armies (triangles) and moving caravans (dots);
- the realm panel and the event ticker;
- controls: pause / 1x (1 day per frame) / fast (30 days per frame), preset and seed pickers, and jump to year.

Capture mode (windowed, because headless does not render):

    ... --path spikes/chronicle_view --fixed-fps 60 --resolution 1440x900 -- --capture=<dir> --preset=old_empire --seeds=1,2,3 --years=0,50,100

## GDExtension API (`Chronicle`, RefCounted)
These are read-only views plus journaled commands. Godot never writes World.
- Lifecycle: `create(preset, seed, schema)`, `create_with(..., {key: value})` (both run the validation rules;
  `get_rule_report()` returns the hits), `set_threads`, `save_snapshot`,
  `load_snapshot(path, schema)`.
- Time: `advance_days`, `run_years`, `run_to_tick`, `get_tick/get_year/get_date/get_seed`.
- Hashes: `state_hash`, `hash_line` (same text as `--hash`).
- Views: `get_realms`, `get_settlements`, `get_provinces`, `get_notables(limit)`, `get_parties`, `event_count`,
  `events_since(index, min_importance, major_only)`, `why(event_id)` (the cause chain), `get_summary`.
- Map: `map_size`, `cell_vox`, `world_size_vox`, `render_map(mode)` (0 political, 1 terrain, 2 provinces),
  `biome_raster`, `province_raster`.
- Commands: `nudge(target, trait, delta)`, journaled for the next tick.

## Tests
`powershell -File chronicle	estsun_tests.ps1` runs `tests/run_m1.sh` in WSL, then the MinGW .exe and the MinGW DLL
through Godot (it imports the project first, deletes the old hash file, times Godot out, and fails on any
mismatch; `spikes/chronicle_view/hash_check.gd` + `tests/compare_dll.sh`). The exit code is non-zero if any gate fails:
- lint, C++17 syntax and MinGW build; `knob_ids.h` up to date and C++ rules == Python rules (`tests/rules.sh`);
- threads 1 vs 6 (forced parallel);
- save/load round-trip; `--verify-replay` with a journal entry arriving between keyframe and snapshot (plus a
  control); save with a truly PENDING journal entry (arrives y2, saved y1);
- goldens (`tests/goldens.sh`, 6 presets × seed 1 × 50 y) and goldens-long (`tests/goldens_long.sh`, 6 presets ×
  seeds 1–3 × 100 y); re-bless with `--bless`, then log in `tests/goldens/CHANGELOG.md`;
- divergence over 20 seeds (≥ 10) plus a +0 control (must be 0) and a border/lineup proxy (`tests/divergence.sh`);
- fire outcome distribution (`tests/fire_stats.sh`, report only);
- perf at 40 and 400 settlements with a regression guard (`tests/perf_m1.sh`); `tests/perf_2000.sh` profiles 2,000.

Nightly, not in the suite: `tests/practrand.sh` (S13). PractRand 0.95 is not vendored: build `RNG_test` outside
the repo and set `PRACTRAND=/path/to/RNG_test`. Other helpers: `tests/seeds_m1.sh`, `tests/presets_m1.sh`.
Outputs go to `tests/out/`.

## Scope and known gaps
- **World tier only.** There is no Region or Bubble tier, so promoted IDs (§5.3) are used for notable replacement and caravan masters only.
- **The Map is immutable in M1.** It regenerates from seed and knobs at load, and there is no MAP_ chunk.
- **Frontier Colonies** starts with no realms; colonies are chartered by free notables (`politics.colony_founding`)
  and take in free holds by fealty. Free folk replace their dead headmen.
- **Perf misses the M1 S11 target** (400 settlements × 100 y < 4 s); see `docs/M1_TRACK_S.md` §2.
- **Balance is first-pass.** Famines are frequent (~1 per settlement per 40 y), and fare workers overshoot their land.
