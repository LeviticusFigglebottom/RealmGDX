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
- **Fixed in JOB-026 (`chronicle/tools/gen_knob_ids.py`, `chronicle/src/knob_ids.h`, `chronicle/src/knobs.cpp`):**
  The CLI previously did not check knob values (`Knobs::assign` rejected only unknown knob names, allowing
  out-of-range numbers, wrong types, unknown or `unavailable` enum options like `combat.style: "arcade"`,
  non-divisors like `time.days_per_season: 7`, `requested_aliases`, and pre-migration `option_migrations`
  names to load and run). `gen_knob_ids.py` now emits deterministic `KnobValidation` metadata into
  `knob_ids.h` and `Knobs::assign` enforces schema types, exact decimal bounds, `divides`/`multiple_of`,
  allowed options (excluding `unavailable` and pre-migration names), biome/static weight domains, valid
  seeds, ordered `int_range` endpoints, and rejection of `requested_aliases`. Re-running seed 1 reports
  **0** `cli accepts a value config_lint rejects` findings across all negative fixtures.
- **Fixed in JOB-026 (`chronicle/src/knobs.cpp`):** Exponent spelling (`5e-1`, `1E+2`, `-2.5e-2`, etc.)
  previously split the twins (`combat.directional_assist: 5e-1` caused R23 to fire in C++ while Python read
  `0.5`). `parse_decimal_fx` now parses standard JSON scientific notation using exact integer/fixed-point
  arithmetic (no `float`, `double`, or `<cmath>`), and `Knobs::assign` normalizes exponent-spelled numeric
  knobs to plain decimal text for rule evaluation and canonical `KNOB` storage while leaving non-exponent
  configs byte-identical. Re-running seed 1 reports **0** twin disagreements on the exponent fixture (and
  0 golden changes).
- The job text names `death.permadeath`; the schema's knob is `combat.permadeath`, which the matrix uses. The
  schema has 275 knobs (274 fuzzed; the one `macro` knob is a UI slider, never stored), not 192.
