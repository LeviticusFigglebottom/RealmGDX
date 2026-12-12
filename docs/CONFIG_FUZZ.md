# Config fuzz matrix (`tools/config_fuzz`)

JOB-024, the foundation for the M6 toggle-matrix and fuzz CI in `docs/GAME_PLAN.md` §6. One command builds
config records from `data/config/schema.json` and checks that the Python side and the C++ Chronicle side agree
on them, then runs a few as short headless sims.

```bash
python3 -m pytest -q tools/config_fuzz/tests            # run on its own (tool conftests clash in one call)
cd chronicle && make -j"$(nproc)" build/linux/chronicle_cli && cd ..
python3 tools/config_fuzz/fuzz_configs.py --seed 1 --samples 100 --sim-samples 12 --sim-years 10 \
    --cli chronicle/build/linux/chronicle_cli --out /tmp/fuzz_report.json
```

Exit 0 = every check passed, 1 = a mismatch, crash or violation (listed in the report and on stdout), 2 = bad
arguments. The default run takes about 13 s on a 4-core Linux box; the unit tests take about 8 s and do not need
the CLI built. Standard library only, Python 3.11+.

## What is checked

| Check | Python side | C++ side | Must hold |
|---|---|---|---|
| Rule twin | `chronicle/tools/rules_ref.py` (`hits_for`) | `chronicle_cli --config R --schema S --rules` | same hits (`id:severity`, schema order) and CLI exit 1 iff an error rule fires, on every twin-lane case |
| Lint | `tools/config_lint.py` (one run over all records) | | valid-lane records lint clean; every negative fixture is flagged |
| Sims | | `chronicle_cli --seed S --years Y --quiet --hash --site all`, at `--threads 1` and `--threads 4` | exit 0, `invariant violations 0`, `lot overlaps 0`, ruined counters in step (`off by 0`), identical hash lines |
| Robustness | | every negative fixture the CLI accepts, run as a 1-thread sim | no crash, no site invariant violation |

`tools/config_lint.py` validates knob values (types, ranges, options, `divides`, `multiple_of`) but does not
evaluate `rules[]`; the Python rule evaluator is the twin `rules_ref.py` that `chronicle/tests/rules.sh` already
uses. So "config_lint vs CLI" is two checks here: the twin agreement above, and the value checks in the
negative lane below.

Records are dropped into a scratch copy of the repo (`data/` copied, everything else symlinked) as
`data/config/examples/zz_fuzz_*.json`, so the real `config_lint.py` lints them unchanged and the CLI resolves
their `preset` the normal way. Nothing in the checkout is written; `--keep-scratch` keeps the scratch root.

## Lanes

| Lane | Cases (seed 1, 100 samples) | What it is |
|---|---|---|
| `preset` | 6 | every shipped preset file as is |
| `example` | 2 | every shipped example record as is |
| `fuzz` | `--samples` | a random preset plus 3 to 40 overrides, half from rule-referenced knobs; values in range, never exponent spelling |
| `matrix` | 174 | one factor at a time on every preset: `world.size`, `combat.style`, `content.gore`, `magic.fire_spread_in_towns`, `sim.fire_response`, `combat.permadeath`, `sim.dynamism` (every option), `sim.injector_rate`, `sim.town_fire_rate` (range ends), `sim.stagnation_guard` |
| `corner` | 12 | per preset, a "chaos" corner (huge world, chaotic dynamism, fire everywhere, nobody fighting it, permadeath, max injectors) and a "calm" corner |
| `single` | 613 | the default preset with one knob changed: every numeric range end, every enum option, both bools, int_range ends |
| `threshold` | 57 | each rule forced to fire, then every numeric leaf stepped to `v - d`, `v`, `v + d` (d = 1 or 0.0001), where Q47.16 rounding and exact fractions could split |
| `derived` | 16 | rules on `$derived` values: biome selections for R06/R07/R09/R20, the R04 edge at 8 km, R05 at `perf.max_settlements` = expected - 1, expected, + 1, R24 at the area cap |
| `negative` | 14 | fixtures `config_lint` must reject (out of range, wrong type, unknown or unavailable option, reversed int_range, unknown knob, alias, migrated option) plus one exponent-spelled value it must accept |

The twin lanes are everything except `negative`. With `--lanes a,b` a run keeps only those lanes.

## Report

`--out` writes sorted JSON with no timings or paths, so the same seed gives a byte-identical file (a unit test
checks this). Keys: `params`, `schema` (counts), `notes` (substitutions such as the matrix knob below),
`configs_digest` (sha256 of every generated record), `lanes` (cases, agreements, lint errors and warnings per lane),
`twin.mismatches`, `lint.failures`, `negative` (per fixture: lint diagnostics, Python hits, CLI exit/hits, how
the two sides treated it), `rules_fired` / `rules_never_fired`, `sims`, `negative_sims`, `summary`.

## Findings on `main` at 9940aec (seed 1 and a 3,000-sample soak)

- Rule twin: 100% agreement on every twin-lane case, and every one of the 24 rules fires at least once.
- Sims: all clean (0 crashes, 0 site invariant violations, 0 lot overlaps, hashes equal at 1 and 4 threads).
- The CLI does not check knob values. `Knobs::assign` rejects only unknown knob names; out-of-range numbers,
  wrong types (`"yes"` for a bool, `0.5` for an int), unknown or `unavailable` enum options (`combat.style:
  "arcade"`), non-divisors (`time.days_per_season: 7`) and option names from `requested_aliases` /
  `option_migrations` all load and run. `config_lint` rejects every one of them. The sim survives all of them
  (it clamps internally), so this is a gate gap, not a crash. The only negative fixture both sides reject is the
  unknown knob (and a reversed `politics.realm_count`, which the CLI rejects through rule R10).
- Exponent spelling splits the twins. `combat.directional_assist: 5e-1` is read as 0.5 by `config_lint` and
  `rules_ref.py` (R23 does not fire) but as "no value" by the C++ fixed-point parser (R23 fires; a knob the sim
  reads through `Knobs::fixed` would fall back to its default with a "note: ... unparsable" line). `chronicle/src/knobs.cpp` says exponents are not used in config files; nothing
  enforces that on the writing side.
- The job text names `death.permadeath`; the schema's knob is `combat.permadeath`, which the matrix uses. The
  schema has 275 knobs (274 fuzzed; the one `macro` knob is a UI slider, never stored), not 192.
