# M4 readiness checker

`tools/m4_check/check_m4.py` audits `data/**` and the design docs against the concrete
M4 ("The Living Valley") requirements in GAME_PLAN section 6 and writes a Markdown and a
JSON gap report. It is read-only: it never writes to `data/` or `docs/`.

Python 3.11+ standard library only; pytest for the tests. Runs in well under a second
on the current repo.

## Running it

```
python3 -m pytest -q tools/m4_check/tests
python3 tools/m4_check/check_m4.py --data data --docs docs \
    --out /tmp/m4_readiness.md --json /tmp/m4_readiness.json
```

| Flag | Meaning |
|---|---|
| `--data DIR` | the data root (default `data`) |
| `--docs DIR` | the docs root (default `docs`) |
| `--out FILE` | Markdown report (default: stdout) |
| `--json FILE` | JSON report (sorted, byte-identical between runs) |
| `--strict` | exit 1 if any finding has severity `error` |
| `--quiet` | no one-line summary on stderr |

Exit codes: `0` report written (findings may exist), `1` `--strict` and at least one
error, `2` the inputs could not be loaded.

Severities: **error** blocks M4 as the plan states it; **warn** is a data or contract
smell a human should rule on; **info** records an interpretation the tool made.

## The rules

### 1. Structures

- The 13 M4 lite types from the job spec. Three spec names are not data ids and are
  resolved by alias (reported as info): `mill` → `watermill`, `general_store` →
  `trading_post`, `sacred_grove` → `grove_sanctuary`. These match STRUCTURES section 11.
- Each type must exist in `structures/types/*.json`, have `rollout: "M4"`, a `role` from
  `_vocab.roles`, non-empty `tags`, a `lite` block, and `footprint_bays` of
  `[[min,max],[min,max]]` with `1 <= min <= max <= 48`.
- Room program: every room kind must be in `_vocab.rooms` with a valid `n`. An empty
  program is fine for an exterior-only type with no staff (bridge, info); empty rooms
  with staff is an error. Staff with no room that has a work slot is a warning, because
  NPC schedules anchor on work slots (GAPS G-24).
- `lite.new_ops` across the 13 types must fit `structures/_index.json`
  `ops_budget.new_ops_by_milestone.M4`.
- Biomes: every biome in `variation_matrix.biomes` with `milestone <= M4` counts; there
  must be at least 6, and each needs at least 2 signatures that are valid at M4. A
  signature token is `type` (the type must exist and roll out by M4), `type:variant`
  (the variant must be in the type's `variants` or the biome's `specials`), or
  `no_type` (the type must be in the biome's `excluded`). Signatures on types that roll
  out later are listed as info and do not count.

### 2. Quests

For each of the 6 kinds in `quests/quest_kinds_m4.json`:

- **Beats**: every template it uses exists (`story_templates` or `dark_templates`),
  has beats, and each beat has an id and a trigger (error). A beat with no `surfaces`
  is a warning: the player has no way to see it. A template whose `applies_to` does not
  include the kind's situation is a warning.
- **Clock**: the kind's ladder exists in `quests/clocks.json` and at least one stage
  surfaces through a visible channel (`voxel.*`, `map.*`, `proclamation`, `notice`,
  `request.*`, `book.*`). Rumour-only ladders fail.
- **Complications**: the situation kind lists at least one complication. A complication
  that fires at a stage the kind's ladder does not have is a warning.
- **Consequences**: every outcome's consequence resolves to a consequence row with a
  chronicle line; `moot_showcase` kinds need a moot outcome.
- **Dialogue surface forms (>= 8)**: counted as the kind's own giver lines in
  `themes/fantasy/quests/text_kinds.json` (`quest_kinds.<kind>`: offer, thanks, moot)
  plus its situation's rumour and bark lines (`kinds.<situation>`). Under 8 total is an
  error; under 8 giver lines alone is a warning. See the questions below.

### 3. Economy goods

The basic 8 come from STRUCTURES section 9.1 (fallback: the core order in
`chronicle/src/core_tokens.h`). For each good:

- **Crafting**: an M3/M4 type's `function.npc_recipe` makes or uses it, or crafting
  materials map to it (error if none). No M3/M4 type producing it (raw province output
  only) is a warning. Recipes and materials naming a good outside the 8 are flagged.
- **Price**: its core tags (kGoodTags) have a theme noun pool in
  `themes/*/quests/nouns.json goods_by_tag` (error if missing: price talk and quests
  cannot name it), and some M4 type sells or buys it (warning). Once for all goods:
  some M4 type shows a `price_board` (error) and dialogue has a `prices` topic (warning).
- **Caravan**: M4 biomes give it an economy weight (error if no source at all), and
  for goods no M3/M4 type makes, the weights differ by at least 0.25 (max minus min)
  so caravans have a margin (warning). Goods with no weight but priced inputs
  (tools_weapons) are info.

### 4. SIM_CONTRACT cross-check

Each area counts checks and failures:

- **anml**: section 6.13 Animal exists and is tagged [M4], its fields, the `ANML`
  chunk in 15.2, stream `GEN_AnimalTraits` and its knobs.
- **schedules**: `Person.schedule_phase`, `schedule_of()`, streams `PPL_Schedule`
  and `PPL_CatchUp`, `owner_scope` slots on every room kind, and a resolvable
  hours template on every staffed M4 type.
- **local_prices**: Settlement `price, price_smoothed` and `stock, demand`,
  `prices(settlement)`, the four ECO streams, economy knobs, a price board.
- **save_deltas**: section 15.3, the delta encoders, chunks SITU/QUST/ANML/SETL/BLDG.
- **quest_streams**: the QST streams, plus every stream and knob named by quest data.

Each stream must be in 4.3, in `config/schema.json rng_streams`, and have a 13.3 row;
every knob either names must be in `schema.json knobs`.

## Current findings (main at 9940aec)

1 error, 27 warnings, 8 info. All 13 types are valid, all 6 M4 biomes have 2+
signatures, all 6 quest kinds pass, and the contract cross-check is clean (117 checks).

- **Error**: iron's tag `metal` has no noun pool in `nouns.json goods_by_tag`.
- **Goods**: cloth, stone and luxury have no M3/M4 producer type; nothing sells or buys
  luxury; material `add.salt` uses good id `food`.
- **Quests**: `choice` beats in 7 templates list no surfaces; `witch_hunt` is used by end_feud and
  find_missing but applies only to heresy; `the_informant` does not apply to shortage;
  4 complications on recurring ladders fire at boil/crisis; clear_threat, end_feud,
  find_missing and settle_debt have 5-6 giver lines (21-30 total).
- **Structures**: chapel and grove_sanctuary have staff but no work-slot room.

The full report is regenerated by the command above.
