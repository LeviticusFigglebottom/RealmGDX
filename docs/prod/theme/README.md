# Lane c-theme: theme audit, theme lint, theme-data callers (B5 / M10)

Branch `claude/cloud-c-theme` (from `claude/overhaul-integration` @ `3dd7b6eb`; contains integration `187b7e51`),
cloud lead C, Linux container.

## State

Done for this round. Audit (`AUDIT.md`, machine counts in `FINDINGS.md`) spot-checked and grown; lint
(`tools/theme_lint/`) wired into `tools/ci/data_tools_ci.sh` with a self-test that a new case fails against the
real baseline; planner and `game/core/` fixes A-C below; a headless test proves a second-theme stub changes
those callers' output with no code edit.

## Decisions

- Severity: S1 boot/gate-blocking > S2 wrong behaviour > S3 wrong text/look (defined in `AUDIT.md`).
- Words are matched inside string literals only; identifiers like `_build_tavern()` are code structure, not counted.
- Palette = non-grey `#rrggbb` literals and numeric `Color()` literals of any model kind (voxel, box, low-poly,
  shader); greys carry no theme look and are skipped. Nothing in the lint assumes a voxel grid.
- Gated scopes: `game/core`, `game/economy`, `game/themes/*.gd`, `chronicle/src`, `chronicle/gdx/src`, `gdx/src`,
  `game/world`, `game/quests`, `game/ui`. `game/scenes` (PC lanes) and `chronicle/theme` are audited, not gated.
- A fix moves the table verbatim to `data/themes/fantasy/<domain>/<file>.json` and reads it through `ThemeData`
  (`table()`, or `int_table()` for integer-only tables so ints stay ints). Under fantasy every value, type and
  order is the old constant's, so output and digests do not move. A theme without the file falls back to fantasy.
- `ThemeData.set_pack_root(theme, dir)` serves a theme's documents from another folder ahead of the data root:
  the slot c-packs' layered resolver fills; the test points it at `game/themes/tests/fixtures/prehistoric/`.
- Spot-check growth of `terms.json` re-measured the baseline once (the measure grew, no code changed); every
  other baseline change is down, except merged integration code (`loading_veil.gd` +3 palette at `187b7e51`).

## Counts

- Audit, all scopes (grown word list, at this head): **13,914** findings in 228 files; gated **10,967** in 167
  files. Ranked findings: 30 at audit time + 7 from the spot-check (31-37) = **37**.
- Lint baseline: 10,587 at the lint's start (`3dd7b6eb`) -> 10,545 after the first session's fixes -> 10,555
  (merge of `73719551`) -> 10,558 (merge of `187b7e51`, `loading_veil.gd`) -> **11,145** (spot-check grew
  `terms.json`) -> **10,967** now. This session: -178.
- Ranked findings fixed: **10** (1, 2, 3 except the PC HUD file, 5, 19/34, 20, 24/35, 25, 31, 32, 33).
  Partly: 3 (`calendar_season_hud.gd` is PC), 32 (`m5_quest_catalog.gd` copy left to c-packs).
- Owed after Phase A (PC-owned files): **8** (10, 11, 15, 22, 26, 27 HUD part, 37, and the HUD file of 3).
- Open, needs design with c-packs / PC lead: 4 (c-packs loaders), 6, 7, 8, 9, 12, 13, 14, 16, 17, 18, 21, 23,
  28, 29, 36; 30 accepted as is.

## Fixes

- **A. Theme data paths follow the session theme** (audit 1-3, 5; S1), first session. `game/themes/theme_data.gd`
  (`ThemeData`), `GameSession.theme_id` setter; heraldry, signage, monster architecture, quest data, M5 catalog,
  codex, `UiSkin.default_skin_dir()`.
- **B. Planner tables to theme data**, first session: furnish archetypes (20), quest stand-in names (25).
- **C. This session** (all byte-identical under fantasy):
  - `m5_beat_engine.gd` `KIND_RESOLUTION_BRANCHES` -> `quests/resolution_branches.json` (31).
  - `quest_director.gd` complication titles/prose, fallback beat prose, `prize` binding ->
    `quests/director_prose.json` (32).
  - `rumour_contract_engine.gd` `ARCHETYPE_SPECS` + `ARCHETYPE_CLUE_TEMPLATES` ->
    `quests/emergent_contracts.json` via `int_table` (33; checked `str()`-equal to the old constants in Godot).
  - `hamlet_residents.gd` / `hamlet_schedule.gd` building groups, role draws, role groups, name hints ->
    `structures/hamlet_roles.json` through new `game/world/hamlet/hamlet_theme.gd` (19/34).
  - `game/core/chronicle_format.gd` `TAG_LABELS` -> `chronicle/tags.json` (24/35), with theme-neutral labels if no
    theme ships the table; the upper-case tokens are compiled chronicle ids (marked `theme-lint: ok`).
  - `theme_op_registry.gd` `crown_r` marked (a tree crown radius, false positive).
  - `ThemeData`: `cached_json`, `table`, `int_table`, `ints`, `set_pack_root`, `clear_cache` (mutex-guarded,
    keyed by theme and data root). `QuestNames` now reads through `ThemeData.table`.
- **Tests.** `res://themes/tests/test_theme_data.gd` (core list): 42 checks, including the second-theme stub
  (`game/themes/tests/fixtures/prehistoric/`, test-only): 16 of 17 caller outputs change under the stub
  (chronicle tag labels, M5 resolution options, director bindings, quest names, hamlet household roles, cottage
  roles, name hints, furnish table, contract archetypes) and all are as before back under fantasy.
  `tools/theme_lint/tests` (16): `test_repo_lint_fails_on_a_new_hardcoded_case` adds one noun, rule, colour or
  theme path to a real gated file (or a new gated file) and expects T01 against the real baseline.

## Gates

GATES_PLACEHOLDER

## Shared files edited

- `tools/ci/data_tools_ci.sh`: 2 gates (theme_lint tests, theme_lint check), first session.
- `tools/ci/run_godot_headless_ci.ps1`: `test_theme_data` in the core list (first session).
- `docs/SAVES.md` (one `none:data-loader` row, first session); `docs/FORK_DRIFT.md` regenerated (file counts).
- `game/core/game_session.gd` (theme_id setter, first session), `game/core/chronicle_format.gd` (this session).
- `game/ui/ui_skin.gd` (1 line), `game/ui/codex/world_codex_model.gd` (theme paths, furnish accessor).
- `game/quests/quest_data.gd`, `game/quests/m5_quest_catalog.gd`: theme path lines only (first session, before
  c-packs migrated them; c-packs adds `_load_json` layering in the same files, different hunks).
- New data: `data/themes/fantasy/quests/{names,resolution_branches,director_prose,emergent_contracts}.json`,
  `data/themes/fantasy/structures/{furnish_archetypes,hamlet_roles}.json`, `data/themes/fantasy/chronicle/tags.json`.

## For c-packs

- `ThemeData` is a stand-in for your resolver: active id from `GameSession.theme_id`, fallback active -> default.
  When the resolver lands, make `ThemeData.load_json(sub)` delegate to `DataPacks.load_json("themes/<active>/<sub>")`
  and `set_pack_root` become a layer; `cached_json`/`table`/`int_table` and every caller stay as they are.
- Left to you (files you migrated): `quest_data.gd` / `m5_quest_catalog.gd` good ids (13) and the catalog's
  `FALLBACK_BEAT_PROSE` / `COMPLICATION_*` copies (32), `world_grammar.gd`, `monster_data.gd`, `crafting_data.gd`,
  `people_data.gd`; loaders still spelling `themes/fantasy/`: `monster_data.gd:104-110`, `crafting_data.gd:157`,
  `weapon_skills.gd:176`, `m9_spell_composer.gd:465`, `hamlet_people.gd:101-106`, `notables_v2_sim.gd:369`,
  `culinary_brewing_sim.gd:615,644`, `text_grammar.gd:51,57`, `journey_start.gd:163`.

## For the PC lead (owed after Phase A)

Valley site plan and landmarks (10), inn/launcher realm travel (11), the two theme branches in `main_menu.gd` and
`launcher.gd` (22), `valley_deeds.gd` `COIN_WORD` (26), HUD colours and sim catalog in `world_hud_orchestrator.gd`
and `game/ui/hud/*` (15, 27), `calendar_season_hud.gd` theme paths (3), `menu_format.gd` tag labels (37: call
`ChronicleFormat.tag_labels()`), material-by-role alias for palettes without `iron` (9) and palettes as data (8),
which touch `VoxelPalette` and the model kinds you own (rig, mounts, critters, weapons).

## Frames owed

None: no visible change under the default theme.

## Ready-to-merge entry

READY_PLACEHOLDER
