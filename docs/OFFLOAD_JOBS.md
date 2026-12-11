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

## Job 9: `textgen-game-parity`, make the preview's grammar match the game's
**Goal.** `tools/textgen_preview` reimplements the dialogue grammar in Python. The game's real grammar is `game/dialogue/text_grammar.gd`, a pure GDScript file that you may read but not edit. They have drifted:
- `end_ellipsis` uses `re.sub(r"[.!?]*$", "...", text)`, which matches twice and turns "Now." into "Now......". The game does `rstrip(".!?") + "..."`.
- The `suffix` join differs: the game does `_end_punct(line) + " " + _sentence_case(sfx)`, while the tool joins raw text.

Make every transform op and every join rule in the tool behave exactly like the game.

**Lead decisions (2026-12-10):**
1. The game is the reference: port behaviour from `text_grammar.gd` to `tgp/grammar.py` op by op. That covers `prefix`, `suffix`, `interject`, `end_ellipsis`, `end_exclaim`, `stutter_first_word`, `slur`, `address`, `_end_punct`, `_sentence_case`, `_join_prefix`, and anything else the GDScript has.
2. Add a **parity test table** in `tools/textgen_preview/tests/test_game_parity.py`. For each op, give hand-computed input → output pairs worked out by reading the GDScript, including edge cases: lines ending in ".", "!", "?", "...", "*", or a quote; an empty suffix; a line with no comma for `interject`.
3. If Godot 4.x can be installed headless on the runner, optionally run `text_grammar.gd` on the same table through a tiny `--script` harness to confirm. This is optional because the file may depend on project autoloads. If it can't run standalone, say so in the PR and rely on the table.
4. Rerun the preview and report before/after: six-dot runs should go from 10 to 0, and there should be no "...." and no ". ...". Any new floor misses or uniqueness drops caused by the corrected joins go in the PR as findings, not fixes.
5. **Do not edit `game/**` or `data/**`.** If you find a game-side bug (e.g. a join that reads badly in the game itself), list it in the PR for the lead.

**May touch only:** `tools/textgen_preview/**`, `docs/TEXTGEN_PREVIEW.md`.

**Verify:**
- `python3 -m pytest -q tools/textgen_preview/tests` passes, including the parity table.
- `python3 tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out /tmp/tg.md` shows 0 errors, and its JSON has no `......`, `....` or `. ...` in samples.

**Build/test:**
```
python3 -m pytest -q tools/textgen_preview/tests
python3 tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out /tmp/tg.md && grep -c '\.\.\.\.' /tmp/tg.json
```

---

## Job 10: `data-loose-ends`, the items PR #8 left for other owners (data side)
**Goal.** Close the data findings that PR #8 listed but could not fix within its own file list, and stop them recurring with lint.

**Lead decisions (2026-12-10):**
1. **Policy tags.** `PolicyEnacted` subkind `lawful_anatomy` (used in `data/quests/consequences.json`) is missing from `data/cultures/_shared.json` → `policy_tags`. Add it, with a doc line in the same style as its neighbours (dark-flavoured: legal dissection of the hanged). Then add a **datalint rule** (next free id) checking that every `PolicyEnacted`/`PolicyRepealed` subkind anywhere in `data/` is a declared policy tag. Include fixtures and a `docs/DATALINT.md` line.
2. **Stone giant boulder (R108).** A thrown boulder is a natural attack, not loot. Express it the way the monsters data expresses other natural weapons or attack hooks (read `data/monsters/species.json` and MONSTERS.md for the existing pattern, e.g. a `natural_attacks`/kit token list). If there is no such pattern, add `boulder` to the kit token list that R108 accepts, as a data token with a doc line. Don't change R108's logic unless the pattern really requires it.
3. **Doc counts.** STRUCTURES.md's line about the number of building types per category is stale (now 132: rural 29, craft 18). Fix it, then write `tools/doccounts/`: a small checker that finds numeric claims in docs that are tagged with an HTML comment marker, e.g. `<!-- count: structures.types -->129<!-- /count -->`, and compares them with the data. Tag the counts in STRUCTURES.md, BIOMES.md (biome count, POI count, dark POI count) and QUESTS.md (template counts). Add tests, and add a step to `.github/workflows/datalint.yml` so stale counts fail CI.
4. The 7 R104 material warnings (verdigris, tarnish, milk, tallow, char) are **not** this job's: they need new MatterSim materials, which is PC work in the lead's backlog. Leave them.

**May touch only:**
- `data/cultures/_shared.json` (`policy_tags` only);
- `data/monsters/**`;
- `tools/datalint/**`, `tools/doccounts/**`, `.github/workflows/datalint.yml`;
- `docs/DATALINT.md`;
- `docs/STRUCTURES.md`, `docs/BIOMES.md`, `docs/QUESTS.md` (count markers and the stale count only).

**Verify:**
- datalint shows 0 errors with an empty baseline, and warnings ≤ 7 (only the R104 materials).
- The new rules fire on their fixtures.
- `python3 tools/doccounts/doccounts.py` reports 0 stale counts.
- Run each suite separately. `config_lint` reports 0 errors. CI is green.

**Build/test:**
```
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
python3 tools/doccounts/doccounts.py
for t in biome_sheets datalint textgen_preview doccounts; do python3 -m pytest -q tools/$t/tests; done
python3 tools/config_lint.py
```

---

## Job 11: `chronicle-ci`, run the Chronicle Linux suite in GitHub Actions
**Goal.** Chronicle (the deterministic C++ history sim) has a Linux test suite that is today only run by hand in WSL on the lead's PC (`chronicle/tests/run_m1.sh`). Run it on every push, on GitHub's Ubuntu runners. That checks the goldens and determinism on a different CPU, compiler build and OS image: an independent cross-machine determinism check, which multiplayer lockstep will depend on.

**Lead decisions (2026-12-10):**
1. **Do not edit `chronicle/**`**: the PC's M2 work is changing it. Add a wrapper, `tools/ci/chronicle_ci.sh`, that builds with the existing `chronicle/Makefile` (native Linux targets only), then runs the suite's portable gates:
   - lint;
   - knob/rule C++ vs Python twin;
   - determinism with threads 1 vs 6;
   - save/load round-trip;
   - goldens (6 presets × seed 1 × 50 y) and goldens-long;
   - divergence with its 0/20 control;
   - two_players.
   
   Skip the parts that need MinGW, Godot or Windows, and skip perf/timing gates, which are meaningless on shared runners. Read `run_m1.sh` and the scripts it calls, and call the same scripts where possible rather than copying their logic.
2. If a gate script hard-codes something WSL-specific (paths, `-j8`, the MinGW step), don't fork the script. Make the wrapper set things up (env vars, a symlink, `make` targets) so the original runs unchanged. If that's impossible, list the needed one-line change to `chronicle/tests/*` in the PR for the lead to apply.
3. Add `.github/workflows/chronicle.yml`:
   - `ubuntu-latest`, read-only `permissions: contents: read`, no secrets;
   - triggers on push/PR when `chronicle/**`, `data/config/**` or the workflow changes;
   - timeout ≤ 30 min;
   - upload `chronicle/tests/out` as an artifact.
4. **Any golden or determinism mismatch on the runner is a finding, not a fix.** Report the first diverging decade and hash in the PR. A mismatch there means a platform-dependent bit (float use, hash-map iteration, thread scheduling) slipped into the sim, and the lead must know.
5. Document it in a new `docs/CHRONICLE_CI.md`: what runs, what's skipped and why, and how to reproduce locally.

**May touch only:** `tools/ci/**`, `.github/workflows/chronicle.yml`, `docs/CHRONICLE_CI.md`.

**Verify:**
- The workflow runs green on the PR branch (link the run), or red with a documented determinism finding.
- `bash tools/ci/chronicle_ci.sh` works locally on Ubuntu 22.04 or 24.04 with `build-essential` and `python3`.

**Build/test:**
```
sudo apt-get install -y build-essential python3
bash tools/ci/chronicle_ci.sh
```

---

## Job 12: `contract-data-debt`, take `config_lint` from 16 warnings to 0
**Goal.** The M2 contract pass added lint rules L12–L27 and left data debt it was not allowed to fix: `python3 tools/config_lint.py` reports **0 errors, 16 warnings**. Fix the data so it reports 0 warnings, or justify each one left in the PR.

**Known items (run the lint for the full list):**
- **L17:** `data/cultures/imperial.json` → `law/policy_bias` uses policy tag `census`, which is missing from `data/cultures/_shared.json` → `policy_tags`. Add it with a doc line in the same style as its neighbours. **Job 10 also edits `policy_tags`** (`lawful_anatomy`): whichever of jobs 10 and 12 merges second rebases on `main` and keeps both tags.
- **L22:** clock-ladder surfaces with no grammar symbol (e.g. `rumour.low`, `rumour.mid`, `rumour.high`, `bark.worried`, `bark.crowd_gathers`, and the rest). Write the missing symbols in `data/themes/fantasy/dialogue/**` in the established voice (whimsical with dark undertones). Each must have ≥ 8 surface forms (the fragment floor) and use only context variables the dialogue system documents (DIALOGUE.md, `voice.json`).
- **Deed judgements:** 41 DeedKinds, 38 judged. Add judgement rows in `data/dialogue/deed_surfacing.json` → `judgement` for the unjudged kinds among 35–40 (Poison, Poach, Pickpocket, Plant, LockPicked, Dig), following DIALOGUE.md §5 (pole weights, victim/beneficiary terms, flags). Poisoning is grave; poaching and lockpicking are petty, but class-coloured (nobles judge poaching harshly); digging is neutral unless the place is a grave (`desecrate`).
- **Situation id:** `data/quests/dark.json` (or wherever it is now) uses `situation: "plague"`, which is not a SituationKind. Map it to the right existing kind (read SIM_CONTRACT's SituationKind enum and QUESTS.md). **Do not add a kind and do not edit SIM_CONTRACT.md**; if none fits, list it in the PR.

**May touch only:**
- `data/cultures/_shared.json` (`policy_tags` only);
- `data/dialogue/**`, `data/themes/fantasy/dialogue/**`;
- `data/quests/**` (the situation id fix only);
- `docs/DIALOGUE.md` (judgement table rows only).

**Verify:**
- `config_lint` reports 0 errors and 0 warnings, or ≤ 2 warnings, each justified.
- datalint shows 0 errors with an empty baseline.
- The textgen preview reports 0 errors, 0 warnings and 0 floor misses.
- Run each suite separately. The biome report stays clean.

**Build/test:**
```
python3 tools/config_lint.py
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
python3 tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out /tmp/tg.md && head -30 /tmp/tg.md
for t in biome_sheets datalint textgen_preview; do python3 -m pytest -q tools/$t/tests; done
```

---

## Job 13: `chronicle-conformance`, audit and finish SIM_CONTRACT v0.3 §19.1 in Chronicle
**Goal.** SIM_CONTRACT v0.3 §19.1 has a 22-item conformance list for Chronicle (the C++ history sim in `chronicle/`). Part of it is done: `CONTRACT_VERSION_MINOR` is 3 and `SK_FIRE` is 12. Audit every item against the code, implement what is missing, and prove nothing else moved.

**Lead decisions (2026-12-10):**
1. Start with an audit table in the PR, one row per §19.1 item: done, partly done or missing, with the file and line as evidence.
2. Implement the missing items that belong to M2/M3 now, per the item's milestone tag. Leave items tagged for a later milestone (e.g. ANML chunk, Standing side table at M7, two-player gate at M4) as "deferred" rows.
3. **Determinism is sacred.**
   - Keep threads 1 vs 6 identical.
   - Save/load round-trips and journal replay must stay identical.
   - Divergence must hold at ≥ 10/20 with the 0/20 control.
   - Goldens may change **only** where the contract changes the saved format or adds draws. Then re-bless them and add a `chronicle/tests/goldens/CHANGELOG.md` entry naming each contract item that moved them.
   - Any other golden change is a bug.
4. Use the Linux half of the suite: `bash chronicle/tests/run_m1.sh`. On Linux it can also cross-build the MinGW target (`sudo apt-get install -y mingw-w64`); the Windows/Godot half is the lead's. In the PR, state which gates you ran and which you skipped.
5. **PractRand script fixes** (BACKLOG): in `chronicle/tests/practrand.sh`, count "unusual" lines in `run.log`, and use doubling checkpoints (`-tlmin` < `-tlmax`). A shorter run length on the runner is fine, as long as you say so.
6. Don't touch `gdx/`, `game/` or `data/`. Contract text questions go in the PR, not into SIM_CONTRACT.md.

**May touch only:** `chronicle/**` (src, tests, tools, goldens, README) and `docs/M1_TRACK_S.md` (an appended conformance section).

**Coordination:** job 11 (`chronicle-ci`) adds CI around `chronicle/tests/run_m1.sh` without editing `chronicle/`. If job 11 has merged, CI must be green. Job 14 starts after this job merges.

**Verify:**
- `bash chronicle/tests/run_m1.sh` exits 0, apart from the gates that are skipped as Windows-only; list them.
- The audit table has no "missing" row that isn't marked deferred.
- If goldens moved, there's a CHANGELOG entry that names each contract item that moved them.

**Build/test:**
```
sudo apt-get install -y build-essential python3 mingw-w64
cd chronicle && make -j"$(nproc)" && cd .. && bash chronicle/tests/run_m1.sh
```

---

## Job 14: `chronicle-perf-s11`, hit the S11 world-sim speed target
**Ready (2026-12-10): job 13 merged.** Rebase on `main` first.
**Commit 0 (before any optimisation):** bind `MON_Migrate` to `monsters.migration_rate` instead of `monsters.raid_rate` (`src/worldgen.cpp` `kBind`, around line 113), per the SIM_CONTRACT §19.1 item 3 exception. Both knobs default to 1.0, so every golden must stay identical. Prove it with `run_m1.sh`; if any hash moves, stop and report instead of re-blessing.
**Goal.** S11 (GAME_PLAN): a 400-settlement world must simulate 100 years in about 4 s on the lead's PC. It now takes 13.7–15.6 s, still 3.4–3.9× over. Find the hotspots and make Chronicle about 4× faster **without changing a single output bit**.

**Lead decisions (2026-12-10):**
1. **Output is frozen:**
   - every golden hash, decade hash, save file and journal replay stays identical;
   - threads 1 vs 6 stay identical;
   - divergence results stay unchanged.
   
   An optimisation that changes any hash is rejected, however fast.
2. **Measure relatively, on one machine.** Record before/after wall time for the 400 × 100 run (`chronicle/tests/perf_m1.sh` or the CLI directly) on the same runner, best of 3, at 1 and at `nproc` threads. Report the speed-up ratio. The lead re-measures on the PC; the absolute target there is 4 s.
3. **Profile first** (`perf record`, or `gprof` via the existing `chronicle/tests/gprof.sh`/`profile.sh`). Put the top-10 hotspot table in the PR before and after.
4. Likely wins, to check rather than assume:
   - allocation churn in per-tick containers;
   - hash-map iteration that could be dense arrays (keep the iteration order deterministic);
   - repeated lookups of knob/config values in inner loops;
   - per-entity work that can be skipped when nothing changed (dirty flags);
   - the parallel phase's chunking.
5. Keep the code readable. Each optimisation goes in its own commit with its measured gain, so the lead can bisect.
6. Don't change `data/` or the contract.

**May touch only:** `chronicle/src/**`, `chronicle/tests/perf*.sh` and `chronicle/tests/profile.sh`, `chronicle/README.md` (perf section), `docs/M1_TRACK_S.md` (perf section).

**Verify:**
- `bash chronicle/tests/run_m1.sh` exits 0 with identical goldens; `git diff` shows `chronicle/tests/goldens` unchanged.
- The PR has before/after timings, the ratio, and hotspot tables.

**Build/test:**
```
cd chronicle && make -j"$(nproc)" && cd .. && bash chronicle/tests/run_m1.sh
bash chronicle/tests/perf_m1.sh
```

---

## Job 15: `attack-refs-lint`, check that natural-attack references exist
**Goal.** PR #9 made the stone giant's throw point at its archetype's `boulder` attack (`throws.attack` → an id in the archetype's `attacks[]` in `data/monsters/archetypes.json`). Nothing yet checks that such a reference resolves. Add a datalint rule (next free id after R110) that verifies every species `throws.attack`, and any other field that names an archetype attack (grep `data/monsters` for the pattern), names an attack that exists on **that species' archetype**. Unknown archetypes are errors too. Leave R108 unchanged.
**May touch only:** `tools/datalint/**`, `docs/DATALINT.md`.
**Verify:** the rule reports 0 on `data/`, fires on its fixtures (wrong attack id, attack that exists only on another archetype, unknown archetype), CI is green, and `pytest tools/datalint/tests` passes.
**Build/test:**
```
python3 -m pytest -q tools/datalint/tests
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
```

---

## Job 16: `situation-id-lint`, every field that names a SituationKind must hold a bare id
**Goal.** PR #10 mapped `plague` to `threat`, but it wrote prose into the machine-read field: `requires.situation` in `data/structures/types/dark.json` became `"threat (plague: …)"`. The lead split it into `"situation": "threat"` plus `"situation_doc"`. No lint caught it, because nothing checks `situation` fields outside `data/quests`. Add a datalint rule (next free id) that finds every key named `situation` or `situations`, and every `requires.situation`, in **all** of `data/`, and checks each value is a SituationKind id from SIM_CONTRACT's enum (`situation_kinds.json`'s ids). Sibling `*_doc` keys are free text and exempt. List any matches the rule should deliberately skip in the rule's doc.
**May touch only:** `tools/datalint/**` and `docs/DATALINT.md`. If the rule finds real data errors, list them in the PR, and fix only obvious id typos in `data/structures/**`.
**Coordination:** job 15 also adds a datalint rule. Whichever merges second rebases and takes the next free id.
**Verify:** the rule reports 0 on `data/` and fires on fixtures (prose value, unknown id, list with one bad id); `pytest tools/datalint/tests` passes; CI is green.
**Build/test:**
```
python3 -m pytest -q tools/datalint/tests
python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
```

---

## Job 17: `greeting-floor`, keep neutral greetings at least 70% unique on every seed
**Goal.** With the preview now shaped exactly like the game (PR #11), neutral-speaker greetings average 71.7% unique, but one seed drops to 68.5%. The target from job 5 is at least 70% **on every seed**, not just on average. Raise the variety of the neutral greeting pool. Use new composites, openers and closers, or weight changes that stop a few lines dominating. Write in the established voice (whimsical with dark undertones); no filler.
**Do the same check for refusal and threat**, which must also be at least 70% on every seed, and fix any seed that dips below.
**May touch only:** `data/themes/fantasy/dialogue/greeting.json`, `refusal.json`, `threat.json`.
**Verify:**
- For seeds 1–20: `python3 tools/textgen_preview/preview.py --data data --seed N --names 200 --lines 200 --only dialogue --out /tmp/tg_N.md`. Attach a table of neutral greet/refuse/threat uniqueness per seed; the minimum must be at least 70%.
- The default seed-1 report stays at 0 errors, 0 warnings and 0 floor misses.
- `pytest tools/textgen_preview/tests` passes.
- `config_lint` reports 0 errors.
**Note:** the PC must also run the game's dialogue tests on the PR; say so in the PR description.
**Build/test:**
```
for n in $(seq 1 20); do python3 tools/textgen_preview/preview.py --data data --seed $n --names 200 --lines 200 --only dialogue --out /tmp/tg_$n.md; done
python3 -m pytest -q tools/textgen_preview/tests
```

---

## Job 18: `dialogue-doccounts`, put DIALOGUE.md's counts under the doc-count checker
**Goal.** PR #14 found that `docs/DIALOGUE.md`'s counts for `greeting.json` (and probably others) were already stale. Tag every numeric claim in DIALOGUE.md that is derivable from data with `tools/doccounts` markers: line, symbol and composite counts per topic file, deed kinds judged, reactions, and the like. Add whatever counters `tools/doccounts` needs, fix the stale numbers, and keep CI running it. Do the same for any count in `docs/CULTURES.md` that is derivable from `data/cultures` (cultures, name rules, golden samples).
**May touch only:** `tools/doccounts/**`, and `docs/DIALOGUE.md` / `docs/CULTURES.md` (count markers and the numbers inside them only).
**Verify:** `python3 tools/doccounts/doccounts.py` reports 0 stale; `pytest tools/doccounts/tests` passes, including new counter tests; CI is green.
**Build/test:**
```
python3 tools/doccounts/doccounts.py
python3 -m pytest -q tools/doccounts/tests
```

---

## Job 19: `deed-lines`, give every judged deed its own retelling
**Goal.** When an NPC retells a deed the next day, the game builds the line from `deeds.what.<DeedKind>` in `data/themes/fantasy/dialogue/deeds.json` (`game/dialogue/dialogue_service.gd` `deed_line()`). 23 kinds have lines; **16 judged kinds don't**. A missing kind falls back through `game/people/deed_judge.gd` `FALLBACK`:
- Poach, Pickpocket, Plant and LockPicked are retold as Theft; Dig as Vandalism; Poison as Assault;
- **every other kind is retold as Assault**: Accuse, Recruit, Escort, Mediate, Inform, Betray, Bewitch, IllegalCasting, Defeat, Yield.

So "you mediated the feud" comes out as "you attacked someone". Write `deeds.what.<Kind>` for all 16.

**Lead decisions (2026-12-10):**
1. Match the existing `deeds.what.*` entries exactly in shape:
   - the same context variables (`{fact.*}` and similar, as the existing 23 use them);
   - the same tense and person;
   - lines that read correctly after the `deeds.when.*` and `deeds.source.*` pieces (they are lower-cased and joined: read `deed_line()`).
   
   Each kind needs ≥ 8 forms (the fragment floor).
2. **Voice:** whimsical with dark undertones.
   - Betray and Bewitch can be dark.
   - Mediate, Escort and Recruit should sound like gossip about a good turn.
   - Inform and Accuse depend on whether the accusation was true, if the context exposes it (check `deed_surfacing.json` flags such as `false_accusation`). Use the variable if it exists; otherwise write lines that stay neutral about it.
   - Defeat and Yield are combat outcomes: who beat whom, and who begged off.
3. The specific kinds now covered by the fallback (Poison, Pickpocket, Poach, Plant, LockPicked, Dig) get their own lines too, because "poisoned" must not read as "struck".
4. Don't edit `game/**`. The game-side default (unknown kind → Assault) is in the lead's BACKLOG.

**May touch only:** `data/themes/fantasy/dialogue/deeds.json`, and `docs/DIALOGUE.md` (only to update tagged counts, which doccounts will flag).

**Verify:**
- The textgen preview reports 0 errors, 0 warnings and 0 floor misses.
- If `deeds` isn't a default preview topic, run it with `--topics deeds`, or report that the tool can't expand it, and give 3 sample lines per kind written by hand from the grammar.
- `doccounts` shows 0 stale. datalint shows 0 errors. `config_lint` reports 0 errors.
- **Say in the PR that the PC must run the game's dialogue tests** (`test_next_day`, `test_coverage`).

**Build/test:**
```
python3 tools/textgen_preview/preview.py --data data --seed 1 --names 200 --lines 200 --out /tmp/tg.md
python3 tools/doccounts/doccounts.py
python3 -m pytest -q tools/textgen_preview/tests
```

---

## Job log

**Cloud offload is PAUSED (owner, 2026-12-11).** Do not start any job here until the owner resumes it.
| Job | Status | Branch / PR | Notes |
|---|---|---|---|
| datalint | **merged** | PR #3 (offload/datalint) | 75 tests, CI; 29 errors baselined; fixes queued as job 6 |
| textgen-preview | **merged** | PR #2 (offload/textgen-preview) | 33 tests; findings + spec decision queued as job 5 |
| biome-sheets | **merged** | PR #1 (offload/biome-sheets) | 28 tests; findings queued as job 4 |
| biome-distinctness | **merged** | PR #4 | 13 look-alike pairs → 0; claims/groups/dup ramps 0; missing POIs queued as job 7 |
| text-variety | **merged** | PR #7 | preview 0/0; floor misses 28 → 0; greet/refuse/threat 76–86% unique; full names ≥ 95.9%; imperial max_len 12 → 14 accepted; game dialogue tests pass |
| datalint-fixes | **merged** | PR #8 | errors 29 → 0, baseline empty; warnings 78 → 8 (7 R104 materials → BACKLOG, boulder → job 10); 16 game tests unchanged |
| textgen-game-parity | **merged** | PR #11 | "Now......" 330 → 0; 191 tests; parity table 139/139 against the real GDScript on the PC (corrupted-row control fails); 6 game-side findings → BACKLOG |
| data-loose-ends | **merged** | PR #9 | R110 policy-event tags; boulder → archetype attack; doccounts 17 counts in CI; datalint 0 errors / 7 R104 warnings |
| chronicle-ci | **merged** | PR #15 | goldens/determinism match on EPYC + g++ 15.2; found the pool.h oversubscription stall, which affects the game DLL too; lead fixed it at the source (identical hashes, no slowdown), CI workaround off by default |
| contract-data-debt | **merged** | PR #10 | config_lint 16 → 2 (both deliberate experimental values); Dig −15 kept (only on protected ground); lead split the prose out of `requires.situation` |
| chronicle-conformance | **merged** | PR #16 | 23 items: 19 done, 2 fixed (delta versioning, lair slicing), 2 deferred to M3/M4; goldens unchanged; PractRand 8 GB x5 modes; lead answered the 3 contract questions |
| chronicle-perf-s11 | **moved to the PC** | – | cloud offload paused by the owner 2026-12-11; job 14 never started in the cloud; the PC M3 workflow does it (with commit 0) |
| attack-refs-lint | **merged** | PR #12 | R111; 0 findings in data; lead pointed the wyvern's poison `via` at `tail_sting` |
| situation-id-lint | **merged** | PR #13 | R112; catches PR #10's prose and unknown ids (lead re-ran both controls); 122 tests |
| greeting-floor | **merged** | PR #14 | greeting min 68.5% → 76.0% over seeds 1-20; game dialogue/people tests pass on the PC; "? lowercase" → BACKLOG grammar item 7 |
| dialogue-doccounts | **merged** | PR #17 | 17 → 91 tagged counts, 20 stale numbers fixed; stale-count control fails CI (exit 1); deed-line gap → job 19 |
| deed-lines | **merged** | PR #18 | 16 kinds × 9 retellings; game dialogue tests pass on the PC; lead switched Free/Gift/Heal/Rescue/Spared/Trade lines from {fact.victim} to {fact.target} (they printed "some poor soul") |
| biome-pois | **merged** | PR #5 | 5 POIs added (buried_city already existed); builders → BACKLOG; quest wiring → job 8 |
| poi-situation-sync | **merged** | PR #6 | 15 mismatches → 0; R109 two-way rule; both judgement calls accepted; lead added natural_arch → threat |
