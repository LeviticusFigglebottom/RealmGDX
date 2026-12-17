# datalint

`tools/datalint/datalint.py` checks every JSON file under `data/` for parse errors, the shape each area must
have, references that point at nothing, duplicates, and RNG stream or knob names that the contract or the
config schema does not know. It prints a report ranked by severity and exits non-zero when there are errors.
Warnings and info never fail a run.

It only reads. Fixing a finding is the data owner's job.

## Running it

```
python3 -m pip install -r tools/datalint/requirements.txt     # pytest, for the tests only
python3 -m pytest -q tools/datalint/tests
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json
```

Python 3.11 or newer, standard library only. A full run over `data/` takes about a second.

| Option | Meaning |
|---|---|
| `--contract PATH` | `docs/SIM_CONTRACT.md`. Turns on the kind checks (R106) and Stream-constant checks (K301). |
| `--schema PATH` | `data/config/schema.json`. Turns on knob (K302) and RNG registry (K301) checks. Defaults to `data/config/schema.json` when it exists. |
| `--baseline PATH` | Errors whose keys are listed in this file are hidden and do not fail the run. |
| `--write-baseline PATH` | Writes the current errors as a new baseline and exits 0. |
| `--json PATH` | Also writes every finding (baselined ones included) as JSON. |
| `--rules R101,K302` | Runs only these rules. |
| `--no-info` | Hides info findings. |

Exit codes: 0 no errors, 1 errors, 2 bad usage (missing data root, contract or schema file).

## Severities

- **error**: the data is wrong. Something reads a name that is not defined, a file does not parse, or a required key is missing.
- **warn**: probably wrong, or a known gap that a doc says is expected for now. Examples are text with no theme noun yet, a name marked requested that is still missing, or a palette ramp that should be shared.
- **info**: housekeeping. A name is still marked "requested" or "proposed" although the contract or schema already has it, so the marker can go.

## Rules

| Rule | Severity | What it checks |
|---|---|---|
| S001 | error (BOM: warn) | Every `data/**/*.json` parses as UTF-8 JSON. A byte-order mark is a warning if the file still parses. |
| S002 | error | No key appears twice in one JSON object. JSON keeps only the last one. |
| S003 | error | Required keys per area. A biome needs `id`, `name`, `family`, `rollout`, `tagline`, `placement`, `terrain`, `palette.groups`, `palette.roles`, `flora`, `pois`, `settlement.special_buildings`, `settlement.max_tier`, `quirks`, `distinct_from` and `rng_streams`. A palette group needs `hex`, `sway`, `glow` and `surface`. Quirks, POI rows, cultures, theme cultures, structure types, quest templates and species each have their own lists; see `lintlib/rules_shape.py`. |
| S004 | error | A biome's or culture's `id` (a theme culture's `culture`) matches its file name. |
| S005 | error | `biomes/_index.json`, `cultures/_index.json` and `structures/_index.json` list exactly the entries that exist, each once. |
| R101 | error | Biome ids and biome families named anywhere exist. That covers `homeland_biomes`, `biome_variants`, `habitat`, `top_biomes`, adjacency `prefers`/`avoids`, `tolerated_families` and similar keys. |
| R102 | error | Culture ids named anywhere exist, and every core culture has exactly one theme culture file. |
| R103 | error / warn | Special buildings, structure types, variants and POIs. Each biome special building has a mapping in `structures/variation_matrix.json`. Each culture special building maps to a type, variant or exterior feature. Each mapping names a real type and a themed variant (a missing theme name is a warning). Burial, execution and plague customs have rows. Role variants are bound, and POIs exist. |
| R104 | error / warn | Materials. A `data/x.json#id` `ref` resolves (error). `gear.*` and `gear_class` tokens are combat gear materials, and `resource_to_material` targets are crafting materials (error). `material`, `*_material` and `*_into` names are MatterSim materials from magic, monsters or crafting. Unknown crafting-shaped ids in crafting files are warnings. |
| R105 | error / warn | Each `request.beat.<id>` dialogue symbol and each theme text template names a quest template (error). A quest template with neither has no giver line (warning). |
| R106 | error / warn | Kinds against SIM_CONTRACT.md. `deed.X` keys, `deed_kind`, `deeds` and `deed_kinds_append` must be DeedKinds (§10.1). `event.X` keys and `events[].kind` must be EventKinds or aliases (§6.12). `request.kind.x`, `situation_kind` and `quests/situation_kinds.json` `core_index` must match SituationKind (§6.11). A wrong-case spelling is a warning, and so is a DeedKind with no row in `dialogue/deed_surfacing.json`. |
| R107 | error / warn | Theme-pack coverage. Every core species, loot item, lair, weapon/ammo/shield/improvised token and structure type has a noun in `data/themes/fantasy/**` (error). A theme noun with no core token is an orphan (warning). |
| R108 | error / warn | Content tokens used anywhere outside theme files must be defined. `wpn.*`, `ammo.*`, `shd.*` and `kit.*` tokens (wildcards allowed), species keys, lair keys, and item keys inside `monsters/` (warning) are all checked. |
| R109 | error | The POI ↔ Situation link, both ways (QUESTS.md §3). A POI that lists situation `s` in its `situations` (`biomes/_pois.json`) must be in kind `s`'s `pois` list (`quests/situation_kinds.json`), and every POI in a kind's `pois` must list that kind back. An unknown situation id on the POI side, or an unknown POI id on the kind side, is an error too. A kind with no `pois` key counts as an empty list. |
| R110 | error / warn | Policy tags. Every `PolicyEnacted` or `PolicyRepealed` event anywhere in `data/` carries its policy tag as `subkind` (SIM_CONTRACT §6.12), and that tag must be declared in `cultures/_shared.json` → `policy_tags` (error). A policy event with no `subkind` is a warning. Culture `law/policy_bias` tags are checked by `config_lint` L17. |
| R111 | error / warn | Natural-attack references. Every species' `archetype` in `monsters/species.json` must be an archetype in `monsters/archetypes.json` (error). Any `attack`, `attack_id` or `attack_ids` key inside a species entry (today the `throws` hook, see `hook_kinds.throws`) must name an id in that species' own archetype's `attacks[]`; an attack that only another archetype has is still an error, and the message names who has it. A `throws` hook with no `attack` is a warning. Words in other hook fields, such as `emits` → `via`, are not checked. |
| R112 | error | Situation ids are bare. Every key named `situation` or `situations` anywhere in `data/` (`requires.situation`, `sim_responses[].situation`, POI `situations` and so on) must hold SituationKind ids from SIM_CONTRACT §6.11 (without a contract, the ids in `quests/situation_kinds.json`): a string is one id, a list holds only ids, and a dict is a table keyed by kind (the theme lexicon's `situations`). Prose such as `threat (plague: …)`, an unknown id (with a did-you-mean hint) and a number, bool or null are errors. Free text goes in a sibling `situation_doc`; `*_doc` keys are never read. **Skipped on purpose**, because they are not kind fields: `dialogue/topics.json` → `topics[].symbols.situation` (a text symbol name, `rumour.situation`) and `dialogue/context.json` → `variables.situation` (the variable's declaration). **Prose allowed, but it must start with a kind id or `none`**, because people read these as sentences: `combat/defeat.json` → `outcomes[].situation` (the machine field is `situation_kind`, R106) and `quests/*_templates.json` → `templates[].preconditions…situation` (written as predicates, like `filter`). The lists live in `lintlib/rules_situations.py` (`SKIP`, `LEAD`). R106 used to check `situations` lists too; R112 owns them now. |
| U201 | error | An `id` twice in one list, and an id defined in two files of one registry. The registries checked are structure types, quest templates, combat items, and MatterSim materials across magic and monsters. |
| U202 | warn | Near-duplicates at 90% or more (Jaccard). The checks cover biome palettes (hex sets) and biome settlement blocks, plus culture architecture and settlement blocks, compared as flattened leaves. |
| U203 | warn | The same hex ramp declared as a palette group by two biomes should move to `biomes/_shared_palette.json` (BIOMES.md §4). |
| K301 | error / warn / info | RNG streams. A Stream constant (`MON_Hunt`) must be in SIM_CONTRACT §4.3, and a dotted registry name (`biome.quirks`) must be a `schema.json` `rng_streams[].stream`. A miss is a warning when the same `;` segment says requested, proposed or pending. A segment that says the request was withdrawn is skipped. A registered name still marked requested is info. |
| K302 | error / warn / info | Knob names (`knob`, `knobs`, `*_knob`, `knobs_requested`, `knob_multipliers` and similar keys) are `schema.json` knobs, `<knob>.min`/`.max`, or `requested_aliases`. Files under `data/config/` are skipped. |

`data/config/schema.json` is skipped by the reference rules because its strings describe types rather than
name things.

## Baseline

`tools/datalint/baseline.json` lists the error keys (`rule|file|subject`) that were already in the data when
the linter landed. CI passes `--baseline`, so it fails only on new errors. Hidden errors are still counted in the
summary line. When a listed error is fixed, the run prints "baseline entry no longer found". Then regenerate:

```
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json \
  --write-baseline tools/datalint/baseline.json
```

Only regenerate to remove fixed entries or after the lead accepts a finding; never add keys by hand. When the
baseline is empty it can be deleted and CI then fails on any error.

## Doc counts (tools/doccounts)

`tools/doccounts/doccounts.py` checks numbers that the design docs state about the data. A count is tagged with
an HTML comment pair that Markdown does not render, for example in STRUCTURES.md:

```
**<!-- count: structures.types -->132<!-- /count --> building types**
```

The value is digits or a number word ("nine"). The tool finds every tagged count in `docs/**/*.md` (code spans and
fenced blocks are skipped), computes the key from `data/`, and exits 1 when a value is stale, a key is unknown or a
marker is not closed on its line. CI runs it after datalint. When you change the data, update the tagged number in
the same commit.

```
python3 tools/doccounts/doccounts.py            # 0 stale = exit 0
python3 tools/doccounts/doccounts.py --list     # every key and its current value
python3 -m pytest -q tools/doccounts/tests
```

| Key | Counts |
|---|---|
| `structures.types` | building types across every `structures/types/*.json` |
| `structures.types.<group>` | building types in `structures/types/<group>.json` |
| `biomes` | biomes in `biomes/_index.json` |
| `biomes.pois`, `biomes.pois.dark` | POIs in `biomes/_pois.json`, and those with `dark: true` |
| `quests.templates.story`, `quests.templates.dark` | templates in `quests/story_templates.json` and `quests/dark_templates.json` |

New keys go in `COUNTS` in `doccounts.py`, with a test.

## Overlap with tools/config_lint.py

`tools/config_lint.py` (L1 to L27) is the config schema's own linter and stays the authority for knobs, presets,
streams.h and the contract stream table. Some of its cross-file data rules overlap datalint:

| config_lint | datalint | Difference |
|---|---|---|
| L16 stream refs in data | K301 | datalint also downgrades names marked requested and reports stale markers as info. |
| L18/L19 deed kinds and judgement rows | R106 | datalint also checks event kinds, Situation kinds, `core_index` and key spelling. |
| L20 material keys | R104 | datalint follows `ref`, `*_into`, gear and crafting tokens across files. |
| L25 theme packs, situation kinds | R107, R106 | datalint checks noun coverage in both directions for five token families. |
| L26 knob refs | K302 | Same check; datalint adds the requested marker handling. |

Both can run; they read the same files and do not write anything.

## Tests

`tools/datalint/tests/fixtures/clean/` is a tiny, valid data tree with its own `contract.md` and
`schema.json`. Each `fixtures/cases/<RULE>.json` lists cases that patch the clean tree (a dict merge in which
`null` deletes a key, or raw file text for parse errors). Each case names the findings it must produce, and an
empty list means the rule must stay silent. Every rule has at least one positive case and runs on the clean tree
as its negative case. `test_cli.py` covers exit codes, the baseline, the JSON report and the contract parser.

To add a rule: write it in `lintlib/`, register it in `runner.RULES`, add `fixtures/cases/<RULE>.json`, and add a
row to the table above.

## Data tools CI (tools/ci/data_tools_ci.sh)

`.github/workflows/data_tools.yml` runs the other Python data gates on pushes to `main`, on pull requests and by
hand (`gh workflow run data_tools --ref <branch>`), through `tools/ci/data_tools_ci.sh`; lane branches run it
locally instead of on every push. Run the same thing locally (Python 3.11+, about 25 seconds):

```
python3 -m pip install -r tools/biome_sheets/requirements.txt -r tools/textgen_preview/requirements.txt -r tools/m4_check/requirements.txt
bash tools/ci/data_tools_ci.sh
```

| Gate | Fails when |
|---|---|
| `tools/config_lint.py` | any error, or more than 2 warnings |
| `tools/config_docs.py --check` | `docs/CONFIG_SCHEMA.md` §11 to §13 differ from `data/config/schema.json` |
| `tools/biome_sheets` tests, then `render.py` audit | a test fails; any look-alike or feature-twin pair, more than 2 palette-twin pairs, any contradicted `distinct_from` claim, cross-biome ramp duplicate or unused biome-local group (unresolved groups are printed, not gated) |
| `tools/textgen_preview` tests, then `preview.py` seed 1 | a test fails; any error-level finding or fragment-floor miss |
| `preview.py --only dialogue`, seeds 1 to 20 | any error or floor miss, or the neutral speaker's greeting, refusal or threat lines below 70% unique on any seed |
| `tools/m4_check` tests, then `check_m4.py --strict` | a test fails; any error-level M4 readiness finding (`m4_readiness.md` and `m4_readiness.json` are saved in `$DATA_TOOLS_CI_OUT`) |
| `tools/fork_drift` tests, then `--no-git --check docs/FORK_DRIFT.md` | a test fails; summary counts in `docs/FORK_DRIFT.md` are stale |
| `tools/integration_map` tests, then `--check docs/INTEGRATION_PLAN.md` | a test fails; a `spikes/*` project or `class_name` is unmapped or duplicated in `docs/INTEGRATION_PLAN.md` |
| `tools/surfacing_lint` tests, then `surfacing_lint.py --strict` | a test fails; any DeedKind, Situation stage or EventKind in `data/surfacing/channels.json` lacks a non-dialogue channel or has an error (`surfacing.md` / `surfacing.json` saved in `$DATA_TOOLS_CI_OUT`) |
| `tools/save_audit` tests, then `save_audit.py --check docs/SAVES.md` | a test fails; any persistence entry point under `game/` or `spikes/` is unmapped or has a stale row in `docs/SAVES.md` (`saves.md` / `saves.json` saved in `$DATA_TOOLS_CI_OUT`) |
| `tools/ui_skin_lint` tests, then `ui_skin_lint.py --strict` | a test fails; any culture/neutral/dark UI skin fails WCAG 4.5:1 contrast, palette membership, register or margin rules |
| `tools/input_lint` tests, then `input_lint.py` | a test fails; `data/input/actions.json` has schema errors or same-context default key collisions (reports raw-key call sites) |
| `tools/client_prefs` tests, then `client_prefs.py --actions --check-docs` | a test fails; `data/config/client_prefs.json` collides with world `schema.json`, references an unknown hold action, or `docs/CLIENT_PREFS.md` is stale |
| `tools/audio_audit` tests, then `audio_audit.py --strict` | a test fails; `data/audio/sound_requests.json` duplicates an existing cue, fails prompt hygiene, or leaves a required category uncovered |

Each pytest suite runs in its own invocation, because the tools' `tests/conftest.py` files clash. Every gate
runs even after a failure, and the script exits 1 if any failed. Reports go to `$DATA_TOOLS_CI_OUT` (default: a
new `/tmp/data_tools_ci.*` folder) and the workflow uploads them as `data-tools-reports`; nothing is written
into the repo, and the workflow fails if anything is. `DATA_TOOLS_CI_SEEDS="1 2 3"` narrows the seed sweep for
a quick local run. `datalint` and `doccounts` stay in `.github/workflows/datalint.yml`.
