# Chronicle (M1 Track S: Chronicle core + watch)

World-tier history sim per `docs/SIM_CONTRACT.md` v0.3 (`src/contract.h`; conformance notes in §19.1). It is a float-free C++20 library (`src/`) with three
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
| `src/knob_ids.h` | GENERATED from `data/config/schema.json` (v2) by `tools/gen_knob_ids.py`: `KnobId`, keys, types, scopes (world/player/machine), a key-sorted index, rule ids. `Knobs` stores values in a table indexed by `KnobId`. Text keys become ids only at the config boundary (schema, presets, `--set`, save header, rule expressions), which is also where the schema's `requested_aliases` and `option_migrations` apply. Only world-scope knobs enter KNOB and the hash |
| `src/rules.h rules.cpp` | C++ evaluator for the 24 validation rules (S14); Python twin `tools/rules_ref.py` |
| `src/players.cpp` | PlayerSlot table, the P0 Inbox (journal sorted by arrival, slot, seq), PlayerCommand validation (slot owns actor, client_seq = last + 1), join/leave, focus provinces, compression requests, Deeds (§10.1, §20), player directives (rule, enactment, lapse; §20.8) |
| `src/sites.h sites.cpp` | M3: Site rows (one per settlement) and Building rows (cottage, farmstead, barn, wayside_shrine, well) with per-building history driven by the sim's own outcomes (founding, growth, fire, firebreak, rebuild, abandonment, conversion); plot spiral and roads; the SiteDescriptor (JSON for the CLI, Dictionary for Godot) |
| `src/save.cpp` | ONE serialiser for save/load, the state hash and the delta encoders (§15, §16, §19.1); chunks KNOB PERS HOUS SETL BLDG PROV FCTN PRTY SITE EVNT INFO RELN SITU ANML PSLT DIRV SCHD (+JRNL), each with its own version (DIRV only while a directive is active); a pre-M3 save (no BLDG/SITE) loads and is migrated |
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
                  [--players script.txt] [--players-reverse] [--delta-check base_year]
                  [--site <settlement>|hamlet|all [--json] [--site-out file]] [--ignite <settlement>@<tick>[:intensity[:delay_h]]]
`--config` takes a preset or a saved Custom record (`format: realm-config`, `preset` + `overrides`). Every create
evaluates the validation rules: `error` rules refuse the config, `adjust` rules apply their fix (R05 trims
`settlement.density`), `warn` rules are printed. `--rules` prints the hits and every `$derived` value, then exits.
`--players` plays a script of player inputs (format: `tests/players/two_players.txt`). `--delta-check Y` encodes
the delta from the year-Y snapshot to the end state, applies it to a fresh load of that snapshot, and requires
the result to be byte-identical. `--site s4 --json` prints settlement #4's SiteDescriptor at the end of the run
(one line, the same bytes as the GDExtension's `get_site_descriptor_json`); `--site all` prints a summary per
settlement and a world line with the building-table invariants. `--ignite s4@y20:200:6` journals a debug fire (an id that is not a settlement of the world is ignored). `--stream-scale 0x0903` prints a stream's resolved §13.3 chance/spread scale after worldgen and exits (`tests/streams_bind.sh`). Each table in a delta carries its chunk version, and the gate also checks that
a delta whose chunk version this build does not read is refused (§19.1 item 17).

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
- Commands: `nudge(target, trait, delta)` and `debug_ignite(settlement_id, intensity, delay_hours)`, journaled for the next tick.
- Sites (M3): `get_site_descriptor(settlement_id) -> Dictionary` (footprint, roads, buildings with type, role, lot,
  storeys, condition, flags, owner, plan_seed and history) and `get_site_descriptor_json(settlement_id)`.
- Players (§20). Every call is journaled for the next tick and applied in P0:
  - `player_join(slot, settlement_id, adopt_person)` and `player_leave(slot, client_seq)`;
  - `submit(actor_id, slot, op, args, client_seq)`, where op is 0 travel, 1 buy, 2 sell, 3 pay or 4 rest;
  - `set_focus_province(slot, province_id, client_seq)` and `request_compression(slot, factor, client_seq)`;
  - reads: `players()`, `region_provinces()` (the union of every active slot's focus area) and `compression_factor()`.
- Directives (P5 leader verbs, SIM_CONTRACT §20.8): `submit_directive(actor_id, slot, kind, settlement_id, client_seq)`
  (kind 1 raise taxes, 2 lower taxes, 3 make peace, 4 muster, 5 build a wall; the faction is the actor's liege),
  `directive_check(actor_id, kind, settlement_id)` (the whole rule, with the refusal token), `get_directives()`,
  `get_realm_policy(faction_id)` (treasury, tax rate, host, wars, capital walls, the directive in force),
  `directive_rejections(since)` and `directive_kinds()`. `get_settlements()` carries `walls` and `garrison`.

## Tests
`powershell -File chronicle\tests\run_tests.ps1` runs `tests/run_m1.sh` in WSL, then the MinGW .exe and the MinGW DLL
through Godot (it imports the project first, deletes the old hash file, times Godot out, and fails on any
mismatch; `spikes/chronicle_view/hash_check.gd` + `tests/compare_dll.sh`). The exit code is non-zero if any gate fails:
- lint, C++17 syntax and MinGW build; `knob_ids.h` up to date and C++ rules == Python rules (`tests/rules.sh`);
- threads 1 vs 6 (forced parallel);
- save/load round-trip; `--verify-replay` with a journal entry arriving between keyframe and snapshot (plus a
  control); save with a truly PENDING journal entry (arrives y2, saved y1);
- goldens (`tests/goldens.sh`, 6 presets × seed 1 × 50 y) and goldens-long (`tests/goldens_long.sh`, 6 presets ×
  seeds 1–3 × 100 y); re-bless with `--bless`, then log in `tests/goldens/CHANGELOG.md`;
- divergence (§16.3 v0.3, `tests/divergence.sh`). The nudge is +10 Bold on the ruler of realm #1 at tick 0. It
  must change the date-free major-history sequence (Succession, WarDeclared, Peace, SettlementCaptured, Annexed,
  RealmFell, Revolt) on ≥ 10 of 20 seeds and the year-100 hash on 20 of 20. The +0 control must change the
  sequence on 0 of 20. Last run: 19/20, 20/20 and 0/20;
- two players (`tests/two_players.sh`, §20.7). Two slots join, set focus, travel, buy, pay and file a deed. The
  script also sends a duplicate seq, a seq gap and a forged actor, and all three must be rejected. The hash must
  match across reversed submission order of same-tick inputs, threads 1 vs 6, save/reload and `--verify-replay`.
  Both delta round trips (the small world y3 → y10 and Old Empire y30 → y100) must be byte-identical;
- player directives (`tests/directives.sh`, `tests/directives_test.cpp`): validation and refusals, raise/lower taxes
  against a twin of the same seed (treasury and unrest), muster in peace, build a wall, lapse after
  `politics.directive_days`, save/load and `DLT2` round trips with an active directive, and hash neutrality (no `DIRV`
  and no staged knob line in a world without directives; every golden unchanged);
- tax at the collector (`tests/tax.sh`, `tests/tax_test.cpp`, SIM_CONTRACT §20.10): `OP_P_TAX` paid cp reach the
  treasury as cp / `politics.tax_cp_per_coin` coin, a refusal raises the town's unrest and lowers the officers'
  opinion of the refuser, rejections (300 + code), staged knobs neutral, save/load and `DLT2` round trips;
- a player's place (`tests/places.sh`, `tests/places_test.cpp`, SIM_CONTRACT §20.13): validation (500 + code), a founded
  settlement in its realm, province and road net while the old towns' streets stay, settlers one household at a time with
  a reason true of the town they left, leaving, the monthly levy, raids, help, threads 1 = 4, save/load and `DLT2`; 22
  planted faults, each caught by its check;
- roads up for a small realm (`tests/rise.sh`, `tests/rise_test.cpp`, `politics.model=living` only): classic politics
  never forms a league, claim or union; `OP_LEAGUE` binds the members (`TK_LEAGUE`, `EK_ALLIANCE_CALL` naming the
  threat and caused by its war), survives save/load, takes a third member and disbands; a capture's momentum
  (treasury share, legitimacy, a breakaway's claim, spent at peace); claims and unions by marriage (`EK_INHERITANCE`
  caused by the succession and the pact); an able ruler's wider court; rich towns' hired swords; leagues and their
  wars in a 300-year living world, each with its why() chain;
- live caravan hazards (`tests/caravan_delay.sh`, `tests/caravan_delay_test.cpp`, §20.11): no player = every chunk but
  `KNOB` unchanged at any `economy.caravan_*` value; with a player, weather / war / road hold-ups move arrivals by
  whole days and caravans land no earlier, road raids name a town, threads 1 = 6, save/load and delta mid-hazard, a
  leave stops them;
- fire outcome distribution (`tests/fire_stats.sh`, report only);
- perf at 40 and 400 settlements with a regression guard (`tests/perf_m1.sh`); `tests/perf_2000.sh` profiles 2,000.

Nightly, not in the suite: `tests/practrand.sh` (S13). PractRand is not vendored. The WSL build used is 0.94 at
`~/practrand_build/RNG_test`, which is the default path (override it with `PRACTRAND=`). To build it, unzip
PractRand into `~/practrand_build` and compile `tools/RNG_test.cpp` together with `src/*.cpp`, `src/RNGs/*.cpp` and
`src/RNGs/other/*.cpp` (`g++ -O3 -pthread -Iinclude`). With a recent GCC (13 here), 0.94's RNG_test segfaults right
after its first checkpoint, because `show_checkpoint()` in `tools/RNG_test.cpp` falls off the end without a
`return`; add `return biggest_decimal_suspicion;` as its last line before building. The script reports such a
crash as INCOMPLETE, not as a pass.
The script runs each mode to `TLMAX` (default 1 GB) with doubling checkpoints from `TLMIN` (default 128 MB, or
`TLMAX/8` when that is smaller), so a flag can be followed as the length grows. `run.log` is timestamped and counts
the flagged result lines of each mode by level (FAIL, very suspicious, suspicious, mildly suspicious, unusual),
then lists every one. Only FAIL, or a mode with no checkpoint, fails the script.
Results on 2026-12-10, run 18:10–18:20 (`TLMAX=64GB bash tests/practrand.sh`; per-mode outputs and the
timestamped `run.log` in `tests/out/practrand/`; an independent verifier re-run gave the same verdicts):
- keys, entities, streams and seeds pass to 64 GB with no failures and no suspicious lines; seeds has one
  "unusual" line (`[Low4/64]FPF-14+6/16:cross`, p = 1−4.6e-4), which PractRand does not count as an anomaly;
- cursor passes to 32 GB with no anomalies.
Cursor fails past 32 GB because a single cursor has a u32 draw counter and repeats after 2^32 draws. That is a
limit of the test harness, not of the generator, so the script caps cursor mode at 32 GB.
Other helpers: `tests/seeds_m1.sh`, `tests/presets_m1.sh`.
Outputs go to `tests/out/`.

## Scope and known gaps
- **World tier only.** There is no Region or Bubble tier, so promoted IDs (§5.3) are used for notable replacement and caravan masters only.
- **The Map is immutable in M1.** It regenerates from seed and knobs at load, and there is no MAP_ chunk.
- **Frontier Colonies** starts with no realms; colonies are chartered by free notables (`politics.colony_founding`)
  and take in free holds by fealty. Free folk replace their dead headmen.
- **Perf still misses the M1 S11 target** (400 settlements × 100 y in under 4 s). After S11 round 2
  (2026-12-11, bit-identical) the best runs are 12.3–12.5 s at 1 thread and 8.6–8.9 s at 6 threads for the
  Linux CLI. Against round 1 that is **1.10–1.17× at 1 thread and 1.37–1.44× at 6** (independent verifier, four
  methods: paired concurrent, full-run paired, sequential interleaved best of 3, a second seed). The builder's
  first claim of 1.22× and 1.50× was not reproduced by any method and is withdrawn. Peak memory of the 400 world
  rose about 5 % (max RSS 111–113 → 117–118 MB), mostly from the inline relation and fact lists in each `Person`
  row. The MinGW exe takes 21.0 s and 12.9 s on a heavily loaded desktop (1.08–1.14× and 1.67×). Round 2:
  - prefetches each hourly notable slice in bulk;
  - lays out Person, Household and Building rows hot/cold, with relations and facts inline in the Person row;
  - hoists the caravan route sums;
  - partitions parallel passes by contiguous issuer chunks;
  - lets more notable slots go parallel;
  - rebuilds the touched-settlement caches in parallel.
  `tests/perf_m1.sh` gates the parallel coverage.
  Round 3 (JOB-020, 2026-12-12, bit-identical, measured on a 4-vCPU cloud runner) does less work per issuer:
  lazy RNG prefixes and sort keys, caravans that skip goods without surplus and skip the army scan at peace, the
  plot noise drawn only where used, and the economy's bell spreads scaled once. It is 1.065× at 1 thread
  (17.3 → 16.3 s on that runner) and 6.2 % fewer instructions; `docs/M1_TRACK_S.md` §2 has the details.
  The fix pass after round 2 makes worlds under 100 settlements run serial at the default `--par-min` (at 40
  settlements 6 threads were 3–8 % slower than 1; `--par-min 1` still forces every pass parallel) and adds a
  gate that a save with an over-cap relation or fact list fails to load (`tests/overcap.sh`).
- After the S11 pass of 2026-12-11 (round 1) the sim took 13.0 s (1 thread) and 11.1 s (6 threads) for the
  Linux CLI, and 15.4 s and 11.2 s for the MinGW exe on Windows (best of 3 on a busy desktop; 1.20–1.28× faster
  on Linux, 1.42–1.51× on Windows).
  That pass made person lookups single-probe, sped up the 64-bit fixed-point and isqrt paths, replaced the
  command merge sort with a bucketed span sort, rewrote the thread pool, and removed apply-side allocations.
  `docs/M1_TRACK_S.md` §2 has the details. On 2026-12-10 the sim took 15.4–17.8 s on 1 thread and 14.3–16.9 s
  on 6 threads; before the first optimisation pass it took 36.1 s and 28.3 s. Every optimisation in the first
  pass was checked bit-identical:
  - a hashed-person index;
  - live-person, army and caravan lists;
  - cached route distances;
  - squared-distance checks;
  - a cached per-issuer entity hash.
  The rest is dominated by the serial hourly notable slices (contract-fixed slicing, about 45 %) and by the
  economy RNG; see `docs/M1_TRACK_S.md` §2.
- **v0.3 items not done yet:**
  - the genesis `resource_nudge` and `hardship` terms (§6.2). Chronicle has no per-settlement resource-token
    layer yet (a province has 5 abstract resource scalars), and the G-44 hardship table is not in `data/`;
  - lair passes: the P5 monthly pass (a lair runs on day `mix64(id) % 30`) and the P6 weekly stir (hour of the
    144-hour week) exist but get no rows until the monster tables land, and the yearly growth pass for
    `monsters.growth_cadence = yearly` is not written yet;
  - player ops sell, craft, eat, dig and build_piece are reserved, and their applier ignores them;
  - SetKnob and Demote journal kinds are logged as rejected.
- **Balance is first-pass.** Famines are frequent (~1 per settlement per 40 y), and fare workers overshoot their land.
