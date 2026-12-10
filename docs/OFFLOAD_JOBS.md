# Offload jobs for cloud sessions (Linux, no GPU, no Windows)

**Repo:** `LeviticusFigglebottom/RealmGDX` (private, on GitHub)
**Base branch:** `main`. Branch off the latest `main`.
**Branch per job:** `offload/<job-id>`. Open **one PR per job** into `main`. The lead (the local PC session) reviews, tests and merges.

## Rules for every job
- Touch **only** the paths listed for your job. Other folders are being edited by the PC's workflows, and a PR that touches them will be rejected.
- Never edit `reference/`, `dumps/`, `gdx/`, `chronicle/`, `game/`, `spikes/`, `data/**` (read-only input for these jobs), `docs/` (except your own new doc), `tools/config_lint.py` or `tools/config_docs.py`.
- Python 3.11+, standard library plus **Pillow** and **pytest** only, unless the job says otherwise. Pin extra deps in your job's `requirements.txt`.
- Data files are JSON in `data/**`. Read the design docs for meaning: `docs/DESIGN_DATA_INDEX.md`, `docs/BIOMES.md`, `docs/CULTURES.md`, `docs/DIALOGUE.md`, `docs/STRUCTURES.md`, `docs/CRAFTING.md`, `docs/CONFIG_SCHEMA.md`, `docs/SIM_CONTRACT.md`.
- `data/**` is currently written on Windows, but every file is plain UTF-8 JSON. Use `encoding="utf-8"` everywhere.
- If you find a real data bug, **report it in the PR description**. Don't fix the data; the data owners are on the PC.
- The PR description must include the exact verify commands you ran and their output, abridged.
- End commit messages with your session's attribution lines.

---

## Job 1: `datalint`, a cross-reference and schema linter for all design data
**Goal.** One command that checks every JSON file in `data/**` for:
- **Parse errors and per-area shape.** Infer the required keys per area from the docs plus the existing files, e.g. every biome has `id`, `palette.groups`, `pois`, `settlement`, `quirks`, `rng_streams`.
- **Dangling references.** These are ids used in one area but defined in none:
  - biome ids in culture `architecture`/placement;
  - building types in `data/structures` referenced by biomes' `settlement.special_buildings`;
  - material ids in crafting, monsters and magic vs the material registry;
  - quest template ids vs dialogue beat ids;
  - deed and event kinds vs `docs/SIM_CONTRACT.md`;
  - theme-pack tokens (`data/themes/fantasy/**`) for every content token: species, items, lairs, weapon shapes, building types.
- **Duplicates.** Duplicate ids within an area, and near-duplicate biomes or cultures (e.g. >90% identical palette or settlement blocks).
- **RNG and knobs.** RNG stream names used in data that are missing from `docs/SIM_CONTRACT.md`, and knob names missing from `data/config/schema.json`.

It prints a severity-ranked report and exits non-zero on errors (warnings allowed).

**May touch only:** `tools/datalint/**` (new), `docs/DATALINT.md` (new), `.github/workflows/datalint.yml` (new CI workflow running the linter + its tests on push/PR).

**Verify:**
- `pytest tools/datalint/tests` covers each rule with small fixture JSON under `tools/datalint/tests/fixtures/` (a positive and a negative case per rule).
- Running on the real repo completes in under 10 s. It must not crash, and real findings are listed in the PR.

**Build/test:**
```
python3 -m pip install -r tools/datalint/requirements.txt
python3 -m pytest -q tools/datalint/tests
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json
```

---

## Job 2: `textgen-preview`, name and dialogue variety preview
**Goal.** A CLI that loads the culture naming data (`data/cultures/*.json`: `names`, `language_family`, `theme_text`; plus `data/themes/fantasy/cultures/**`) and the dialogue grammar (`data/dialogue/*.json` + `data/themes/fantasy/dialogue/**`). Then:
1. **Names.** Generate N names per culture with a seeded RNG (a simple SplitMix64 is fine; it only needs to be deterministic for previews).
2. **Lines.** Expand each dialogue grammar topic (greeting, haggle, rumour, request, refusal, threat, barks) for a few trait profiles (the 8 traits in `docs/SIM_CONTRACT.md`).
3. **Variety report** (pillar P4 "nobody is the same"), per culture and topic:
   - unique-ratio and collision rate per 1,000 names;
   - most repeated syllables or fragments;
   - the shortest/longest outputs;
   - lines that fail to expand (unknown symbols);
   - whether the "≥8 variants for frequently heard text" rule (`docs/DESIGN_DATA_INDEX.md`) holds.
4. **Output.** A Markdown report plus a JSON summary.

**May touch only:** `tools/textgen_preview/**` (new), `docs/TEXTGEN_PREVIEW.md` (new).

**Verify:**
- `pytest tools/textgen_preview/tests`: determinism (same seed → same output), grammar expansion on fixtures, unknown-symbol detection.
- Run on the real data; attach the report summary (top issues) to the PR.

**Build/test:**
```
python3 -m pytest -q tools/textgen_preview/tests
python3 tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out /tmp/textgen_report.md
```

---

## Job 3: `biome-sheets`, palette and identity contact sheets for all biomes
**Goal.** Render a PNG contact sheet per biome and one overview sheet, using Pillow only (no Godot). Each biome sheet shows:
- its palette groups as swatch strips, including the shades in `palette.groups[*].hex` and inherited groups resolved from `data/biomes/_shared_palette.json`;
- sway/glow/surface badges;
- flora and ground-cover lists;
- POIs with weights as a small bar chart;
- the settlement block (materials, roof styles, special buildings);
- quirks, tone and tagline;
- the `distinct_from` claims.

Add a **distinctness metric**: pairwise palette distance (e.g. mean ΔE in CIELAB between matched groups) and a feature Jaccard over flora, POIs and special buildings. Flag biome pairs that are too similar (thresholds documented), plus any `distinct_from` claim the numbers contradict.

**May touch only:** `tools/biome_sheets/**` (new), `docs/BIOME_SHEETS.md` (new). Write output PNGs **outside the repo** (or to `tools/biome_sheets/out/`, which must be gitignored inside that folder). Don't commit generated images except up to 3 small examples under `tools/biome_sheets/examples/`.

**Verify:**
- `pytest tools/biome_sheets/tests`: palette inheritance resolution, ΔE math against known values, deterministic output (hash of the rendered overview for a fixture biome set).
- Run on the real 37 biome files (files starting with `_` are shared tables, not biomes); list the flagged similar pairs in the PR.

**Build/test:**
```
python3 -m pip install -r tools/biome_sheets/requirements.txt
python3 -m pytest -q tools/biome_sheets/tests
python3 tools/biome_sheets/render.py --data data/biomes --out /tmp/biome_sheets
```

---

## Job 4: `biome-distinctness`, data fixes from the biome-sheets report (PR #1)
**Goal.** Make every biome visually and mechanically distinct, and make every `distinct_from` claim true. The lead's decisions are below; follow them.
Measure with the merged tool `tools/biome_sheets` (see `docs/BIOME_SHEETS.md`). Read `docs/BIOMES.md`, `docs/STYLE_RULES.md` (palette jitter/shade rules), and `docs/STRUCTURES.md` for building ids.

**Lead decisions (2026-12-10):**
1. **deepwood vs mixed_forest.**
   - Deepwood goes darker and cooler: deep blue-green canopy, moss-lit floor, huge trunks. It keeps `giant_tree`, `hanging_tree` and `fairy_ring`.
   - Mixed_forest goes brighter and warmer: oak/beech/birch mix and dappled gold. Swap its shared POIs for working-forest ones that exist in `data/biomes/_pois.json`, such as woodcutter, hunting or charcoal POIs; check the ids. Move `witch_hut` to deepwood or witchwood only.
2. **blossom_vale vs temperate_meadow.** Make blossom dominate: pink-white petal ground cover and blossom canopy in the top-ground and flora rows. The meadow stays green-gold baseline. Drop at least 3 shared POIs from one side.
3. **lakeland vs river_delta.**
   - Lakeland: blue-green water edge, lilies, willow greens, reed.
   - River_delta: ochre-brown mud, papyrus gold, terracotta mudbrick.
   - Split the shared `drowned_village` and `sunken_temple` so each lives in one biome only.
4. **badlands vs desert_dunes.**
   - Badlands: striped clay bands (red, ochre, purple, cream) as distinct strata groups. It keeps `dragon_skeleton` and `bone_pit`.
   - Desert_dunes: pure sand-golds; give it other POIs (buried city, sand-swallowed caravan, mirage shrine, if present in `_pois.json`).
   - Claims: badlands becomes "almost nothing burns" with `matter.fire_spread_mult` = 0.1. Desert_dunes becomes "almost no plants" (keep its 2 flora).
5. **steppe** separates from meadow, birch_hills, tundra and savanna. Steppe is dry straw, olive and khaki with sway-grass; savanna is red soil, gold grass and flat crowns; tundra is pastel lichen and grey-green; birch_hills is pale trunks, white bark and autumn gold.
6. **Other claims.**
   - Jungle must have the highest mean flora chroma (raise its accent ramps above oasis) and keep "maximum colour".
   - Blighted_land becomes the least saturated non-glow palette, or its claim is reworded to "drained, sickly".
   - Obsidian_fields becomes the most isolated top ground (glassy black-violet with a sheen accent), or its claim is reworded.
   - For blighted_land's "only overlay", reword to "the overlay that spreads". Overlays are listed in `_index.json`.
7. **Housekeeping.**
   - Dedupe the 2 ramps declared twice.
   - Wire each unused local group into a role, or delete it. Prefer wiring: `turquoise_shallows` → shallow water, `aurora` → sky/ambient accent, `glowworm` → cave ceiling accent, `hedge` → field boundaries, and so on.
   - Identical shared colours between related biomes (e.g. sandstone in desert and oasis) are allowed if intentional; note them.
8. Keep every file valid against existing consumers. Do not rename biome ids or group ids that other areas reference: grep `data/**` before renaming anything.

**May touch only:** `data/biomes/**`, `docs/BIOMES.md` (claims and tables only), and `docs/BIOME_SHEETS.md` (only if you adjust thresholds with justification).

**Verify:**
- `python3 tools/biome_sheets/render.py --data data/biomes --out /tmp/bs` and attach `report.md`. The targets:
  - no look-alike or feature-twin pairs;
  - palette-twins at most 2, each justified in the PR;
  - 0 contradicted claims;
  - 0 duplicate ramps;
  - 0 unused groups.
- Attach before/after `overview.png` (PR comment images are fine; don't commit them).
- All JSON parses. `python3 tools/config_lint.py` still reports 0 errors (read-only check).
- If the `datalint` job has merged by then, `python3 tools/datalint/datalint.py data` must also show no new errors.

**Build/test:**
```
python3 -m pip install -r tools/biome_sheets/requirements.txt
python3 -m pytest -q tools/biome_sheets/tests
python3 tools/biome_sheets/render.py --data data/biomes --out /tmp/bs && cat /tmp/bs/report.md
python3 tools/config_lint.py
```

---

## Job 5: `text-variety`, name and dialogue fixes from the textgen-preview report (PR #2)
**Goal.** Bring the name and line variety up to pillar P4 ("nobody is the same within reach") and the fragment-floor rule. Measure with the merged `tools/textgen_preview` (see `docs/TEXTGEN_PREVIEW.md`).

**Lead decisions (2026-12-10):**
1. **The spec question is settled.** **Every `request.kind.*` must reach ≥ 8 surface forms**, not only the "frequent kinds". Rare requests are exactly the ones that must not feel canned. Update the fragment-floor line in `docs/DIALOGUE.md` (the bullet beginning "**Fragment floor.**") to say so, and make `voice.json`'s floor note agree. Helpers reachable from floor targets (`ballad.refrain`, `request.reward`, `request.urgency`) also go to ≥ 8.
2. **Barks.** Every `bark.idle.<role>` gets ≥ 8 forms, and `bark.combat.taunt` and `bark.fire.lead` ≥ 8. Write in the established voice: whimsical with dark undertones, trait-tagged where useful.
3. **Neutral greeting, refusal and threat lines must be ≥ 70% unique in 200 draws** for a neutral speaker. Remove the bare "No." dominance, and reweight context-only lines such as "Water! We need water!" so they only fire in their context (fire/drought). Don't just add filler.
4. **Dead terminals.** Rewrite each literal that its own culture's `forbid` rule always rejects: steppe_riders "Ruu"/"Nuur"/"Uulzvar", wellfolk "Red Wanderer", canopy_kin "Sleeping". Keep the flavour; obey the phonotactics.
5. **Settlement names.** Forced-ship overlong names must be 0. Prefer shortening and adding parts over raising `max_len`; raise `max_len` only where the culture's style really is long (e.g. hedgefolk "X-at-the-Y"), and say so in the PR.
6. **`{ordinal_f}` is a sim-supplied context variable** (birth order among sisters, documented in `_shared.json` and CULTURES.md), not a data bug. Teach `tools/textgen_preview` to fill documented context variables with plausible stub values, via a small `--context` stub table in the tool, so the imperial female uniqueness figure is real. This is the only tool change allowed.
7. **Pools.**
   - Imperial `given_m`: keep the small praenomen pool (historically accurate). But make sure full male names reach ≥ 95% unique, through cognomen/agnomen variety.
   - wellfolk, fjordfolk and canopy_kin family pools: ≥ 60 distinct forms each.
   - Cross-culture overlaps: fjordfolk vs forgefolk should share ≤ 3 given names, by moving forgefolk toward its own language family; clanfolk/hearthfolk "Ead-" names may share at most 1.
8. Don't rename any culture id, symbol id or topic id that other data or code references (grep `data/**`, `game/**` and `chronicle/**` before renaming).

**May touch only:**
- `data/cultures/**`, `data/themes/fantasy/cultures/**`;
- `data/dialogue/**`, `data/themes/fantasy/dialogue/**`, `data/themes/fantasy/quests/text_kinds.json`;
- `docs/DIALOGUE.md` (fragment-floor bullet only), `docs/CULTURES.md` (name tables only);
- `tools/textgen_preview/**` (decision 6 only).

**Before opening the PR, rebase on the latest `main`.** A PC workflow (M2 NPC minds) may add dialogue lines in the same files; keep both sides' additions when resolving.

**Verify:**
- `python3 tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out /tmp/tg.md`; attach the summary. The targets:
  - 0 errors;
  - 0 floor misses;
  - 0 dead terminals;
  - 0 forced overlong names;
  - every culture's full names ≥ 95% unique;
  - neutral greeting/refusal/threat ≥ 70% unique.
- `pytest tools/textgen_preview/tests` passes, including new tests for decision 6.
- All JSON parses. `python3 tools/config_lint.py` reports 0 errors.

**Build/test:**
```
python3 -m pytest -q tools/textgen_preview/tests
python3 tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out /tmp/tg.md && head -60 /tmp/tg.md
python3 tools/config_lint.py
```

---

## Job 6: `datalint-fixes`, clear the datalint baseline (PR #3)
**Ready (2026-12-10): jobs 4, 5 and 8 are merged.** Start from the latest `main`. It includes job 8's datalint rule **R109** (POI/situation links, both ways) and its `situation_kinds.json` edits, so build on them: keep R109 at 0, and if the new `contest` template (decision 4) uses POIs, add them on both sides of the link (see the job log); they edit the same culture/dialogue/biome files. Rebase on the latest `main` first.
**Goal.** `tools/datalint` reports **0 errors with an empty `tools/datalint/baseline.json`**, and warnings ≤ 10, each justified in the PR. Read `docs/DATALINT.md` for the rule ids.

**Lead decisions (2026-12-10):**
1. **R107, 21 improvised weapons with no theme noun.** Add theme nouns in `data/themes/fantasy/combat/**` in the established voice (e.g. "fire iron", "milking stool", "bung mallet"). Don't rename the core ids.
2. **R103, culture role variants and special buildings with no type or theme name.** For each `architecture.role_variants` entry and each `biome_variants.*.special_buildings` entry:
   - if it's a variant of an existing `data/structures` type, map it explicitly to that type, e.g. `kil_chapel` → chapel, `manor_hall` → manor, `ale_hall` → tavern, `pit_cell`/`drowning_cell`/`mine_cell` → gaol/lockup;
   - otherwise add a theme name in `data/themes/fantasy/cultures/**`;
   - add a new structure type in `data/structures/**` only when it is a distinct building with its own room program (e.g. `stabbur` raised storehouse, `tide_mill`, `corn_kiln`, `bellows_house`). Follow STRUCTURES.md's entry format, including role tags, footprint and room program.
   - The 4 culture special buildings with no building type at all must end up as real types or explicit mappings.
3. **R101.** `themes/fantasy/crafting/ingredients.json` `allium.biomes` lists `imperial`, which is a culture, not a biome. Replace it with `temperate_meadow` and `chalk_downs`.
4. **R105.** `request.beat.contest` has no quest template. Add a small **`contest` quest template** to `data/quests` (a fair, tournament or wager contest at a holiday or market day). It should emit the existing `ContestWon` event and follow the template format in QUESTS.md (beats, complications, approaches, consequences, ≥ 8 text forms). It ties into the holiday and market-day work.
5. **R106, wrong event kinds in `quests/consequences.json`.**
   - `"kind": "Policy"` becomes `PolicyEnacted` or `PolicyRepealed`, whichever the consequence means, with the policy tag as `subkind`.
   - `"kind": "Spared"` means the DeedKind `Spared`: express it as a deed (`"deed": "Spared"`), as `combat/defeat.json` does. Events come from deeds.
   - Use only kinds in the committed `docs/SIM_CONTRACT.md` enums. **Do not edit SIM_CONTRACT.md**; if a kind is truly missing, list it in the PR for the lead.
6. **K302** (knobs marked "requested" that `schema.json` already has): drop the "requested" markers in the data. Don't edit `schema.json`.
7. **Warnings (R103/R104/R106/R108/U203 and the rest).** Fix all you can by the same principles. Justify any you leave.
9. **Elder-aside join (found reviewing PR #7; was already on `main`):** the `elder_ramble` transform (`voice.json`, op `suffix`) appends `common.elder_aside` lines that all begin with "...". The game's suffix join gives "here. ...My knees told me..." and the preview gives "here....my knees". Fix it in data only (the game grammar belongs to the M2 work). Rewrite every `common.elder_aside` line (and any other suffix-fed aside list that starts with "...", e.g. `common.child_aside`) as a standalone sentence with a rambling opener, e.g. "Mind you, my knees told me rain was coming." or "In my day we'd have had them in the stocks, you know." Keep ≥ 8 forms. Check: no "...." and no ". ..." in the textgen preview samples.

**May touch only:**
- `data/combat/**`, `data/crafting/**`, `data/structures/**`, `data/quests/**`, `data/magic/**`, `data/monsters/**`;
- `data/cultures/**`, `data/dialogue/**`, `data/themes/fantasy/**`;
- `tools/datalint/baseline.json`, which must end empty: `[]` or `{}` per the tool's format;
- `docs/STRUCTURES.md` (catalogue entries only) and `docs/QUESTS.md` (template list only).

**Verify:**
- `python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json` gives 0 errors, and the baseline is empty.
- `pytest tools/datalint/tests`, `tools/textgen_preview` and `tools/biome_sheets` all still pass, and their report targets from jobs 4 and 5 still hold.
- `python3 tools/config_lint.py` reports 0 errors. CI is green.

**Build/test:**
```
python3 -m pip install -r tools/datalint/requirements.txt
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
python3 -m pytest -q tools/datalint/tests tools/textgen_preview/tests tools/biome_sheets/tests
python3 tools/config_lint.py
```

---

## Job 7: `biome-pois`, the POIs job 4 could not add
**Goal.** Add the POI catalogue entries that the job 4 decisions asked for but that don't exist yet. Wire each into its biome so the biomes' identities are complete, and keep the biome-sheets report clean.
**Read first:**
- `data/biomes/_pois.json` (format: id, name, dark, `builder: "planned:<id>"`, placement, min_spacing_km, situations, doc, tags);
- `docs/BIOMES.md` (POI rules, whimsy/dark balance);
- `docs/STRUCTURES.md` (for any building the POI implies);
- `docs/QUESTS.md` (situation ids).

**Lead decisions (2026-12-10):**
1. **mixed_forest**, the bright, working beech wood, gets 3 working-forest POIs:
   - `woodcutters_camp`: felling clearing, log stacks, saw-pit;
   - `hunting_lodge`: timber lodge, antler racks, hound kennel;
   - `charcoal_burners_clearing`: earth-covered clamps and smoke. This is the mixed_forest home for the clamp that job 4 removed from deepwood.
   
   Make 1 of the 3 lightly dark, e.g. the hunting lodge's poacher gibbet or a sinister trophy room.
2. **desert_dunes**, pure sand-gold, gets 3 POIs:
   - `buried_city` (dark: false): dome and minaret tops showing above the dunes, and a way down;
   - `sand_swallowed_caravan` (dark: true): half-buried wagons and bleached animals, sand-shifting placement;
   - `mirage_shrine`: a small whimsical shrine that's only visible at certain hours (tag `whimsy`).
3. Every POI needs:
   - a `placement` value that already exists in `_pois.json`, unless a new one is described in the `doc`;
   - sensible `min_spacing_km`;
   - `situations` from QUESTS.md's ids only;
   - tags from the existing tag set.
4. Add them to the biomes' POI lists. **After adding, rerun biome-sheets:** no new look-alike or feature-twin pairs.
5. Builders stay `planned:<id>`. The game-side builders are PC work for a later milestone; list them in the PR so the lead can add them to BACKLOG.

**May touch only:**
- `data/biomes/_pois.json`, `data/biomes/mixed_forest.json`, `data/biomes/desert_dunes.json`;
- `docs/BIOMES.md` (POI tables only);
- `data/themes/fantasy/**` (only if POIs have theme names there).

**Verify:**
- Biome-sheets `report.md` still shows 0 flagged pairs, 0 contradicted claims and 0 unused groups.
- datalint reports no new errors against the baseline.
- `config_lint` reports 0 errors.
- All tool test suites pass. **Run each suite separately**: their `tests/conftest.py` files clash in one pytest call.

**Build/test:**
```
python3 tools/biome_sheets/render.py --data data/biomes --out /tmp/bs && sed -n '1,25p' /tmp/bs/report.md
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
for t in biome_sheets datalint textgen_preview; do python3 -m pytest -q tools/$t/tests; done
python3 tools/config_lint.py
```

---

## Job 8: `poi-situation-sync`, wire the new POIs into the quest situations, and lint the link both ways
**Goal.** `data/quests/situation_kinds.json` lists, for each situation kind, the POIs it can use (QUESTS.md §3: these "match the POI catalogue's `situations` field"). PR #5 added 5 POIs that aren't in those lists yet, and no lint checks the link. Make the link correct both ways, and keep it correct with a datalint rule.

**Lead decisions (2026-12-10):**
1. Add the PR #5 POIs to the situation lists:
   - shortage: woodcutters_camp, charcoal_burners_clearing;
   - feud: woodcutters_camp, hunting_lodge;
   - missing_person: charcoal_burners_clearing, hunting_lodge;
   - caravan_missing: sand_swallowed_caravan;
   - lost_item: sand_swallowed_caravan, mirage_shrine;
   - heresy: mirage_shrine.
2. **Audit all 88 POIs, not only the new ones.** For every POI `p` and every `s` in `p.situations`, `p` must be in situation `s`'s POI list, and the reverse must hold too. Fix any mismatch toward what the POI's `doc` describes. If the two sides genuinely disagree about intent, list the case in the PR instead of guessing.
3. **Add a datalint rule** (next free R1xx id) that checks the link both ways and reports an error for any mismatch, with fixture cases in `tools/datalint/tests/fixtures/cases/` and a line in `docs/DATALINT.md`. Unknown POI ids or situation ids on either side are errors too.
4. Don't change POI ids or situation ids.

**Coordination:** job 6 also edits `data/quests/**` (consequences, contest template), so this job keeps its data edits to `situation_kinds.json`. Whichever of jobs 6 and 8 merges second rebases on `main` first.

**May touch only:**
- `data/quests/situation_kinds.json`;
- `data/biomes/_pois.json` (`situations` fields only, for decision 2);
- `tools/datalint/**` (the new rule, its tests, and `baseline.json` only if the audit leaves an intentional case);
- `docs/DATALINT.md` (rule list);
- `docs/QUESTS.md` (§3 POI lists only, if it duplicates them).

**Verify:**
- The new rule reports 0 errors on `data/` and fires on its fixture cases.
- `datalint` reports no new errors overall; CI is green.
- Run each suite separately: `for t in biome_sheets datalint textgen_preview; do python3 -m pytest -q tools/$t/tests; done`.
- The biome-sheets report stays 0/0/0. `config_lint` reports 0 errors.

**Build/test:**
```
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
for t in biome_sheets datalint textgen_preview; do python3 -m pytest -q tools/$t/tests; done
python3 tools/biome_sheets/render.py --data data/biomes --out /tmp/bs && sed -n '1,12p' /tmp/bs/report.md
python3 tools/config_lint.py
```

---

## Job log
| Job | Status | Branch / PR | Notes |
|---|---|---|---|
| datalint | **merged** | PR #3 (offload/datalint) | 75 tests, CI; 29 errors baselined; fixes queued as job 6 |
| textgen-preview | **merged** | PR #2 (offload/textgen-preview) | 33 tests; findings + spec decision queued as job 5 |
| biome-sheets | **merged** | PR #1 (offload/biome-sheets) | 28 tests; findings queued as job 4 |
| biome-distinctness | **merged** | PR #4 | 13 look-alike pairs → 0; claims/groups/dup ramps 0; missing POIs queued as job 7 |
| text-variety | **merged** | PR #7 | preview 0/0; floor misses 28 → 0; greet/refuse/threat 76–86% unique; full names ≥ 95.9%; imperial max_len 12 → 14 accepted; game dialogue tests pass |
| datalint-fixes | **ready** | – | jobs 4, 5 and 8 merged; rebase on main, keep R109 green; lead decisions in job 6 (+ decision 9) |
| biome-pois | **merged** | PR #5 | 5 POIs added (buried_city already existed); builders → BACKLOG; quest wiring → job 8 |
| poi-situation-sync | **merged** | PR #6 | 15 mismatches → 0; R109 two-way rule; both judgement calls accepted; lead added natural_arch → threat |
