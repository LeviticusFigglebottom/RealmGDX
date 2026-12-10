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

## Job log
| Job | Status | Branch / PR | Notes |
|---|---|---|---|
| datalint | open | – | |
| textgen-preview | open | – | |
| biome-sheets | **merged** | PR #1 (offload/biome-sheets) | 28 tests; findings queued as job 4 |
| biome-distinctness | open | – | data fixes from the PR #1 report; lead decisions in job 4 |
