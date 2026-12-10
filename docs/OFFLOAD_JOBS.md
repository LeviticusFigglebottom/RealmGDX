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

## Job log
| Job | Status | Branch / PR | Notes |
|---|---|---|---|
| datalint | open | – | |
| textgen-preview | open | – | |
| biome-sheets | open | – | |
