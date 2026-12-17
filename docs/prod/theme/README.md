# Lane c-theme: theme audit, theme lint, theme-data callers (B5 / M10)

Branch `claude/cloud-c-theme`, cloud lead C, Linux container. Third session (the first two were cut off by usage
limits). Contains `claude/overhaul-integration` @ `11bc98df`.

## State

Done for this round. Audit (`AUDIT.md`, machine counts in `FINDINGS.md`) spot-checked a second time at `11bc98df`
and grown (findings 39-44); lint (`tools/theme_lint/`) names each new case as `file:line` with what to do instead and
ratchets (a lower count must be locked in); planner and quest-director text moved to theme data with a digest test
that proves fantasy output is byte-identical to integration; a fixture theme proves the moved tables' output carries
no fantasy word.

## Decisions

- Severity: S1 boot/gate-blocking > S2 wrong behaviour > S3 wrong text/look (defined in `AUDIT.md`).
- Words are matched inside string literals only; identifiers like `_build_tavern()` are code structure, not counted.
- Palette = non-grey `#rrggbb` literals and numeric `Color()` literals of any model kind (voxel, box, low-poly,
  shader); greys carry no theme look and are skipped. Nothing in the lint assumes a voxel grid.
- Gated scopes: `game/core`, `game/economy`, `game/themes/*.gd`, `chronicle/src`, `chronicle/gdx/src`, `gdx/src`,
  `game/world`, `game/quests`, `game/ui`. `game/scenes` (PC lanes) and `chronicle/theme` are audited, not gated.
  Data (`data/**`, any `.json`) is never scanned: theme data is where the words belong, and the fantasy words in
  the core data layer (finding 39) are a content split to design with c-packs, not a lint.
- A fix moves the table verbatim to `data/themes/fantasy/<domain>/<file>.json` and reads it through `ThemeData`
  (`table()`, or `int_table()` for integer-only tables so ints stay ints). Under fantasy every value, type and
  order is the old constant's, so output and digests do not move. A theme without the file falls back to fantasy.
- `ThemeData.set_pack_root(theme, dir)` serves a theme's documents from another folder ahead of the data root:
  the slot c-packs' resolver fills; the test points it at `game/themes/tests/fixtures/prehistoric/`.
- (this session) **T02 is an error**: a file whose count fell fails `check` until `shrink` is run and the baseline
  committed, so the count can only go down. T01 prints each new finding as `file:line` with advice; for that the
  baseline also keeps per-file word/literal counts (`terms`, one line per file).
- (this session) The word list grew once more at the spot-check (+1,706 gated findings, no code change); the
  baseline was re-measured with `init` and the reason written into `baseline.json` "doc".
- (this session) The fantasy digest is a core-list test with fixed hashes taken on a clean `11bc98df` checkout. A
  lane that changes quest or rumour text on purpose reruns it with `-- --print` and updates `EXPECTED`.
- (this session) Fallbacks left in code when a theme table lacks a key are neutral ("elder", "a neighbour",
  "a prize", "%s: %s"), never fantasy words.
- (this session) Hamlet non-home types (`well`, `wayside_shrine`, `barn`; finding 40) are left until a theme can
  place its own building types at all (finding 7): moving them alone changes nothing a theme can reach.
- (this session) Commit trailers name the model that wrote them (Claude Opus 5.5), per the session's attribution
  instruction, instead of the "Fable 5.2" line in `LANE_RULES.md`; the `Claude-Session` line is the same.

## Counts

| Severity | Ranked findings | Fixed | Owed in PC-owned files | Owed later (design / other lanes / C++) | Accepted |
|---|---|---|---|---|---|
| S1 | 11 (1-9, 39, 43) | 4 (1, 2, 3 except the PC HUD file, 5) | 0 (the HUD half of 3 is listed under PC lead) | 7 (4 c-packs, 6, 7, 8, 9, 39, 43 at the c-packs merge) | 0 |
| S2 | 18 (10-22, 31, 33, 36, 37, 40; 19 = 34) | 4 (19/34 residents and schedule, 20, 31, 33) | 5 (10, 11, 15, 22, 37) | 9 (12, 13, 14, 16, 17, 18, 21, 36, 40) | 0 |
| S3 | 13 (23-30, 32, 38, 41, 42, 44; 24 = 35) | 4 (24/35 tag labels, 25, 32 director part, 44) | 3 (26, 27, 38) | 5 (23 and the month names of 24, 28, 29, 41, 42) | 1 (30) |
| **all** | **42** | **12** | **8** | **21** | **1** |

- Lint (gated scopes): 10,587 at the lint's start (`3dd7b6eb`) -> 11,002 at the end of the second session (merges and
  one word-list growth) -> 10,986 after this session's fixes -> **12,692** after the word-list growth (measure, not
  code) -> unchanged by the `11bc98df` merge. All scopes: 15,822 findings in 239 files.
- New hardcoded findings brought by integration merges into this branch: `7470334e` and `38811281` (second session,
  finding 38, listed in `baseline.json` "raised"); `11bc98df`: **none** (its code is in `game/scenes`, audit-only).

## Fixes

- **A. Theme data paths follow the session theme** (audit 1-3, 5; S1), first session. `game/themes/theme_data.gd`
  (`ThemeData`), `GameSession.theme_id` setter; heraldry, signage, monster architecture, quest data, M5 catalog,
  codex, `UiSkin.default_skin_dir()`.
- **B. Planner tables to theme data**, first session: furnish archetypes (20), quest stand-in names (25).
- **C. Second session**: M5 resolution branches (31), director prose (32), emergent contract archetypes (33), hamlet
  building/role groups (19/34, new `game/world/hamlet/hamlet_theme.gd`), chronicle tag labels (24/35).
- **D. This session** (44; all byte-identical under fantasy, proved by the digest):
  - `rumour_contract_engine.gd`: the rumour line ("Tavern whispers in..."), the issuer fallback ("Reeve of"), the
    issuer role preference, the chronicle anchor kinds and words per archetype -> `quests/emergent_contracts.json`
    (`prose`, `issuer_roles`, `anchors`); the format-3 envelope's `theme_id` is `ThemeData.active_id()`; the clue
    binding keys `inn2`/`inn3` marked (not shown).
  - `m5_beat_engine.gd`: the callback line ("Tavern talk in..."), moot solvers, contest prizes, the official fallback
    -> `quests/resolution_branches.json` (`prose`).
  - `quest_director.gd`: the organic-resolution cause lines (7) and the official fallback ->
    `quests/director_prose.json` (`organic_resolution`, `bindings.official_fallback`).
- **Tests.**
  - `res://themes/tests/test_theme_fantasy_digest.gd` (new, core list, ~7 s): under fantasy, 275 QuestDirector
    quests (6 kinds x 40 seeds, and 7 kinds settled by the world x 5 seeds), 400 M5 beat-engine quests (14 kinds x
    10 seeds with every clock run out, every template x 3 seeds), 240 rumour contracts with their suspects and clues
    (live Chronicle `old_empire` seed 1 year 8, engine seeds 1-40) and the 48 chronicle tag labels, hashed with
    `RealmRng.hash_variant` (types included). **The expected hashes were generated on a clean checkout of
    `claude/overhaul-integration` @ `11bc98df`** (before any move of this lane), with the same script; the branch
    produces the same four hashes, and the dumps were also compared byte for byte (3.8 MB). The first and second
    sessions' moves (31-33, 25) are covered by the same digest.
  - `res://themes/tests/test_theme_data.gd` (core list): 44 checks. New this session: under the prehistoric fixture
    theme, 584 strings the callers make from the moved tables (QuestDirector complications, fallback beats and
    world-settled causes; M5 resolution options for all 14 kinds, moot solvers and callbacks; every contract
    archetype's shown text, clues, rumour line and issuer fallback; chronicle tag labels; quest names; hamlet groups;
    furnish table) contain **no word of `tools/theme_lint/terms.json`**; the same scan finds them under fantasy.
    The fixture (`game/themes/tests/fixtures/prehistoric/`) now has every key the callers read.
  - `tools/theme_lint/tests` (20): self-tests on scratch copies of real gated files: a new noun fails with
    `file:line`, the word and what to do instead; the same words in a comment, a doc comment or behind the pragma
    pass; removing a baselined finding fails with "run shrink", and putting it back after the shrink fails again;
    theme data (`data/themes/<theme>/`, `game/themes/<theme>/`), fixtures and test files are not read; the
    baseline's word counts add up to its category counts. Wired into `tools/ci/data_tools_ci.sh` (2 gates, +4 lines,
    confirmed).

What the fixture test does not cover, and why: the rest of a quest's text (catalog surfaces and beats from
`data/themes/fantasy/quests/text_*.json` and `data/quests/*.json`, place and faction names from the compiled
chronicle) still reads fantasy under the fixture; those are finding 39 (core data layer), 13/32 (catalog files
c-packs migrated) and 23 (C++ theme stand-in).

## Meeting c-packs

Read at `origin/claude/cloud-c-packs` @ `3566a736` (`game/core/data_packs.gd`, `docs/prod/packs/README.md`).

- **Layouts match.** c-packs' own theme documents are `data/themes/<active>/<sub>` (`DataPacks.theme_rel(sub)`, with
  the same per-file fallback to the default theme); that is exactly `ThemeData.rel/resolve_rel`. Its theme
  *overrides* of core files live in `data/themes/<active>/overrides/<rel>`; this lane writes nothing there.
- **The adapter** (one place, marked in `theme_data.gd` above `load_json`): `ThemeData.set_active(id)` also calls
  `DataPacks.set_active_theme(id)`; `ThemeData.resolve_rel(sub)` returns `DataPacks.theme_rel(sub)` (which asks the
  layered file list, so a theme shipped only by a pack is found; today's `resolve_rel` asks the core folder only);
  `ThemeData.load_json(sub)` becomes `DataRoot.load_json(DataPacks.theme_rel(sub))` (already layered by c-packs'
  `DataRoot` edit); `set_pack_root` stays for tests or becomes `DataPacks.configure({"pack_dirs": [...]})`.
  `cached_json`, `table`, `int_table` and every caller stay as they are. `ThemeData` keeps its own cache: a pack set
  change needs a restart, as for every c-packs loader.
- **One difference to settle**: `QuestData.load_all` resolves the whole `quests/` folder of a theme (all four text
  files from one theme), while `DataPacks.theme_rel` falls back per file. Per file is better; switch `QuestData`
  to `ThemeData.resolve_rel("quests/<file>")` when the adapter lands.
- **Trial merge** (scratch worktree, not pushed) of c-packs `3566a736` into this branch at `ee97febb`: three textual
  conflicts, all "both appended here": `docs/SAVES.md` (keep both rows), `tools/ci/data_tools_ci.sh` (keep both
  gate blocks; both number their header line `(21)`), `docs/FORK_DRIFT.md` (regenerate). Code files merge cleanly
  (`quest_data.gd`, `m5_quest_catalog.gd`, `structure_registry.gd`, `ui_skin.gd`, `world_codex_model.gd`, the
  `.ps1`). After resolving: `test_data_packs`, `test_theme_data`, `test_theme_fantasy_digest` **3/3 pass** in the
  merged tree (the digest is unchanged with the layered `DataRoot`), `mod_lint` parity fixture up to date.
  Two semantic conflicts the merger must fix:
  1. `theme_lint check` fails T01 on `game/core/data_packs.gd:21` (`const DEFAULT_THEME := "fantasy"`, finding 43):
     use `ThemeData.DEFAULT_ID` or mark the line `# theme-lint: ok (default theme id)`.
  2. `mod_lint` `test_spec_covers_every_open_data_file` fails: `data/packs/registries.json` has no row for this
     lane's 7 theme documents. Rows to add (same shape as `themes.quests.nouns`):
     `themes.quests.names` (`themes/*/quests/names.json`, no collections: lists),
     `themes.quests.resolution_branches` (map `kinds`, map `prose`),
     `themes.quests.director_prose` (maps `complication_titles`, `complication_prose`, `fallback_beat_prose`,
     `organic_resolution`, `bindings`),
     `themes.quests.emergent_contracts` (maps `specs`, `clues`, `anchors`, `prose`),
     `themes.structures.furnish_archetypes` (map `types`), `themes.structures.hamlet_roles` (maps
     `building_groups`, `resident_roles`), `themes.chronicle.tags` (map `labels`). Lists in these files are
     seeded-pick pools: order is behaviour.
- Not duplicated here: no layering, pack discovery or validation in `ThemeData`; its JSON read is the one
  `DataRoot.load_json` call above.

## Gates

GATES_PLACEHOLDER

## Shared files edited

- This session: `tools/ci/run_godot_headless_ci.ps1` (+3 lines: `test_theme_fantasy_digest` in the core list);
  `docs/FORK_DRIFT.md` regenerated at the merge. No PC-owned file.
- Earlier sessions: `tools/ci/data_tools_ci.sh` (2 gates), `tools/ci/run_godot_headless_ci.ps1` (`test_theme_data`),
  `docs/SAVES.md` (one `none:data-loader` row), `game/core/game_session.gd` (theme_id setter),
  `game/core/chronicle_format.gd`, `game/ui/ui_skin.gd` (1 line), `game/ui/codex/world_codex_model.gd` (theme paths,
  furnish accessor), `game/quests/quest_data.gd`, `game/quests/m5_quest_catalog.gd` (theme path lines only).
- Theme data (fantasy, verbatim moves): `data/themes/fantasy/quests/{names,resolution_branches,director_prose,
  emergent_contracts}.json`, `data/themes/fantasy/structures/{furnish_archetypes,hamlet_roles}.json`,
  `data/themes/fantasy/chronicle/tags.json`.

## For c-packs

- See "Meeting c-packs" (adapter, the two merge fixes, registry rows).
- Left to you (files you migrated): `quest_data.gd` / `m5_quest_catalog.gd` good ids (13) and the catalog's
  `FALLBACK_BEAT_PROSE` / `COMPLICATION_*` copies (32); the core data layer's fantasy text (39) is a content split
  to design together (core = neutral ids, words in the theme).

## For the PC lead (owed after Phase A)

Valley site plan and landmarks (10), inn/launcher realm travel (11), the two theme branches in `main_menu.gd:543` and
`launcher.gd:844` (22), `valley_deeds.gd:39` `COIN_WORD` (26), HUD colours and sim catalog in
`world_hud_orchestrator.gd:5903` and `game/ui/hud/*` (15, 27), `calendar_season_hud.gd:509,528` theme paths (3),
`menu_format.gd:27` tag labels (37: call `ChronicleFormat.tag_labels()`), merged PC look (38), material-by-role alias
for palettes without `iron` (9) and palettes as data (8). The theme lint now fails (T02) when a gated file loses a
finding until `python3 -I -B tools/theme_lint/theme_lint.py shrink` is run and `tools/theme_lint/baseline.json`
committed; T01 names the new line when one is added.

## Frames owed

None: no text or look the player sees changed under the default theme (digest-identical quest, rumour and chronicle
text; no palette, scene or UI change).

## Ready to merge

READY_PLACEHOLDER
