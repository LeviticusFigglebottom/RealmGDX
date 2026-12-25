# Lane c-theme: theme audit, theme lint, theme-data callers (B5 / M10)

Branch `claude/cloud-c-theme`, cloud lead C, Linux container. Seventh session. Contains `claude/overhaul-integration` @
`6453f306` (merged at `a7870107`; `c8ac3ee2` at `c7f9ea4f`, `28a14763` at `0dab96a7`, `502242af` at `3f7bc90f`, `07954815` at `79d3e4c5`, `abe8c832` at `93f8249d`, `ef298243` at `74776080`, `292dada3` at `6c906483`).

## State

Seventh session: merged integration `abe8c832`, `07954815`, `502242af` and `28a14763` (one conflict each,
`docs/FORK_DRIFT.md`, regenerated); lint re-baselined at each head with every new finding listed in `baseline.json`
"raised" (abe8c832 +2, 07954815 0, 502242af +3, 28a14763 +28, c8ac3ee2 +6, 6453f306 +55; all from other lanes). Finished the sixth session's
WIP (settlement rule types 50, unworded chronicle events 49) and moved three more cases to theme data, verbatim under
fantasy: SettlementServices card and toast words (53, `settlements/services.json`), chronicle month names (54, core,
`chronicle/calendar.json`), threat-quest site names (55, `director_prose.json`, `resolution_branches.json`); two
compiled-token lines marked. The lane's fixes took the gate 12,792 -> 12,773; at the `6453f306` merge the bridge's house-of-rest test
(`lodging_kinds`) and prod-scenes' gathering halls (57) were moved to theme data too; the gate stands at **12,862**. AUDIT findings 49-56.

Fifth session, in progress (WIP): merged integration `0df08346` (one conflict, `docs/FORK_DRIFT.md`, regenerated);
lint re-measured (gated 12,694, unchanged; the new PC model code is now the report-only scope `pc_models`, findings
46-47 in `AUDIT.md`, per-file list in `baseline.json` "raised"); trial merge with c-packs `25f10cd8` done in a scratch
worktree (recorded below, Godot included); `data_tools_ci.sh` 57/57, `overhaul_checks_ci.sh` OK,
`test_theme_data` 46/46, fantasy digest 4/4 identical, `shipped_cache_check.sh` PASS on the merged head. Core list
running (74 of 118 done; two perf checks failed under load, to be rerun alone). Fourth session: merged integration `5b5e526d`, `e5dcbf03` and `aa8059c2` (one conflict,
`hamlet_schedule.gd`, below), re-measured the lint against each head (this branch adds no finding in any scope;
integration added palette +3/-1 and noun +1, listed in `baseline.json` "raised"), checked the lint (planted noun,
model kinds, 20-hit spot-check, one word-sense false positive fixed), reran the fantasy digest on the new head
(identical), ran a trial merge with c-packs. Third session: Audit (`AUDIT.md`, machine counts in `FINDINGS.md`) spot-checked a second time at `11bc98df`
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
- (fourth session) `terms.json` "other_senses": narrow phrases where a listed word has a neutral sense ("lower-case
  letters, digits", "letter case") are blanked before matching. Found at the c-packs trial merge (5 false T01 on its
  id validation messages); no count on this branch moved.
- (third session, at its `aa8059c2` merge, after the fourth session's commits were merged in) Integration's new
  hamlet `WORK_ORDER` table (trade -> work site, `d2a5bfab`) is **moved** verbatim to `structures/hamlet_roles.json`
  (`work_order`) and read through `HamletTheme.work_order(role, fallback)`; `WORK_ORDER_DEFAULT` stays in code
  (site kinds only, no theme word). Finding 45 fixed; the +1 `bard` raised at the merge is back to 0.
- (this session) Commit trailers name the model that wrote them (Claude Opus 5.5), per the session's attribution
  instruction, instead of the "Fable 5.2" line in `LANE_RULES.md`; the `Claude-Session` line is the same.

- (fifth session) The PC lanes' model and creator folders (`game/rig`, `game/mounts`, `game/actors`, `game/people`,
  `game/creatures`, `game/combat`, `gdx_figure/src`) are a **report-only** lint scope, `pc_models`: their new
  hardcodes are counted and listed, never gated (a PC lane in flight is not blocked; the STYLE_RULES section 1 model
  kinds are counted alike, nothing reads a grid). Gating them waits for Phase A and the PC lead.

## Counts

| Severity | Ranked findings | Fixed | Owed in PC-owned files | Owed later (design / other lanes / C++) | Accepted |
|---|---|---|---|---|---|
| S1 | 11 (1-9, 39, 43) | 4 (1, 2, 3 except the PC HUD file, 5) | 0 (the HUD half of 3 is listed under PC lead) | 7 (4 c-packs, 6, 7, 8, 9, 39, 43 at the c-packs merge) | 0 |
| S2 | 20 (10-22, 31, 33, 36, 37, 40, 45, 46; 19 = 34) | 5 (19/34 residents and schedule, 20, 31, 33, 45) | 6 (10, 11, 15, 22, 37, 46) | 9 (12, 13, 14, 16, 17, 18, 21, 36, 40) | 0 |
| S3 | 15 (23-30, 32, 38, 41, 42, 44, 47, 48; 24 = 35) | 4 (24/35 tag labels, 25, 32 director part, 44) | 4 (26, 27, 38, 47) | 6 (23 and the month names of 24, 28, 29, 41, 42, 48) | 1 (30) |
| **all** | **46** | **13** | **10** | **22** | **1** |

- Lint (gated scopes): 10,587 at the lint's start (`3dd7b6eb`) -> 11,002 at the end of the second session (merges and
  one word-list growth) -> 10,986 after this session's fixes -> **12,692** after the word-list growth (measure, not
  code) -> unchanged by the `11bc98df` merge -> **12,694** at `5b5e526d` (integration: palette +3 in
  `voxel_craft.gd:21` ember coals, -1 in `voxel_overworld.gd` falls mist) -> unchanged by `e5dcbf03` -> **12,695** at
  `aa8059c2` (integration: noun +1, `hamlet_schedule.gd:41` `&"bard"` in `WORK_ORDER`) -> **12,694** with `WORK_ORDER`
  moved to theme data (45) -> **12,694** unchanged by `0df08346` (fifth session) -> **12,714** at `292dada3` (+20 from combat-feel and cloud D, raised). All scopes: 15,863 findings
  in 240 files here; 16,137 on a clean `aa8059c2` checkout. Per file and category this branch is never above
  integration (checked at all three heads).
- New hardcoded findings brought by integration merges into this branch: `7470334e` and `38811281` (second session,
  finding 38, listed in `baseline.json` "raised"); `11bc98df`: **none** (its code is in `game/scenes`, audit-only);
  `5b5e526d`: `game/world/grammar/voxel_craft.gd:21` palette +3 (`#e8540f`, `#c2400e`, `#8e2c0a`, the `ember` coal
  group), `game/world/grammar/voxel_overworld.gd` palette -1; `e5dcbf03`: none gated (`game/scenes/launcher.gd` rule +2,
  `game/scenes/inn/inn_evening.gd` noun +32, audit-only); `aa8059c2`: `game/world/hamlet/hamlet_schedule.gd:41` noun +1.
  For the PC lanes: all of these are look or trade tables in PC-lane work, owed after Phase A (finding 38; 45 was moved to theme data at the merge).
- Fifth session, `0df08346` (142 commits: creatures, the sculpted figure's bodies/faces/clothes/weapons, cloud E and I
  fixes): **gated +0** (its 4 gated files, `game/world/dungeons/`, gained or lost none). Measured file by file on this
  branch before (`e9075a15`) and after (`2b444077`) the merge with the new report-only scope: `pc_models`
  4,592 -> **4,790** (+198 in 14 files, +179 of them in `game/rig/figure/`), `game/scenes` 3,157 -> **3,170** (+13 in 4
  files: character creator, hero preview, valley activity stations, combat encounters). All scopes now **20,666 in 320
  files** (15,863 in 240 without the new scope). Listed in `baseline.json` "raised" and as AUDIT findings 46 (figure
  kits, metals, ramps; S2) and 47 (weapon words and ids, the horse mount; S3), both PC-owned, owed after Phase A.
- Fifth session, `292dada3` (combat-feel round five, cloud D's 2 km valley, prod-scenes, cloud G): **gated
  12,694 -> 12,714** (+20 in 7 files: combat-feel +12 in `game/world/dungeons/barrow_halls.gd`, `dungeon_bestiary.gd`,
  `dungeon_occupants.gd`, `game/world/interior_view.gd`; cloud D +8 in `game/world/region/region_pager.gd`,
  `region_sites.gd`, `region_design.gd`), `game/scenes` +1. Re-baselined with `init`, listed in `baseline.json`
  "raised", AUDIT finding 48 (S3, owed by those lanes). All scopes 20,687 in 325 files.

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
  - `res://themes/tests/test_theme_data.gd` (core list): 46 checks (two for the hamlet work-site order). New this session: under the prehistoric fixture
    theme, 584 strings the callers make from the moved tables (QuestDirector complications, fallback beats and
    world-settled causes; M5 resolution options for all 14 kinds, moot solvers and callbacks; every contract
    archetype's shown text, clues, rumour line and issuer fallback; chronicle tag labels; quest names; hamlet groups;
    furnish table) contain **no word of `tools/theme_lint/terms.json`**; the same scan finds them under fantasy.
    The fixture (`game/themes/tests/fixtures/prehistoric/`) now has every key the callers read.
  - `tools/theme_lint/tests` (21): self-tests on scratch copies of real gated files: a new noun fails with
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
- **Trial merge, fourth session** (scratch worktree, not pushed): c-packs `6b078d18` into this branch at `76404eac`
  (integration `e5dcbf03`); rechecked with `git merge-tree` against c-packs `53d2d4c7` (integration `aa8059c2`) at
  `6b9dd067`: the same three files.
  - Textual conflicts, all "both appended here": `docs/SAVES.md` (keep both `none:data-loader` rows, ours
    `theme_data.gd`, theirs `data_packs.gd`); `tools/ci/data_tools_ci.sh` (keep both header blocks and both gate
    blocks; renumber ours `(21) theme_lint` to `(23)`, theirs are `(21) datalint`, `(22) mod_lint`);
    `docs/FORK_DRIFT.md` (take either, then `fork_drift.py --root . --write-doc docs/FORK_DRIFT.md`). Every code file
    merges cleanly (`quest_data.gd`, `m5_quest_catalog.gd`, `structure_registry.gd`, `ui_skin.gd`,
    `world_codex_model.gd`, the `.ps1`).
  - Earlier semantic conflict 1 (finding 43, `data_packs.gd:21`) is **gone**: c-packs marked the line itself.
    Earlier conflict 2 (registry rows for this lane's 7 theme documents) is **half done**: c-packs added the rows, but
    six of them (`themes.quests.names`, `.resolution_branches`, `.director_prose`, `themes.structures.furnish_archetypes`,
    `.hamlet_roles`, `themes.chronicle.tags`) have no `"collections"` key, and `tools/mod_lint/tests/test_mod_lint.py`
    `test_spec_collections_exist_with_unique_ids` reads `reg["collections"]`: in the merged tree it fails with
    `KeyError: 'collections'` (in c-packs alone those files do not exist, so it passes). **Fix at the merge**: give the
    six rows `"collections": []` (their values are strings or lists, not object rows, so no map collection fits; only
    `emergent_contracts` has object rows, and its row already lists `specs`, `clues`, `anchors`). With that: mod_lint
    tests 152/152, parity fixture up to date, datalint tests 122/122, theme_lint check 0 errors (12,694 at that head),
    theme_lint tests 21/21.
  - New false positive found and fixed on this branch: `letter`/`letters` fired 5 T01 on c-packs' id validation
    messages in `game/core/packs/` ("lower-case letters, digits"); `terms.json` "other_senses" now blanks them.
  - Godot in the merged tree (imported, `run_godot_headless_ci.sh --only`): `test_theme_data` PASS,
    `test_theme_fantasy_digest` PASS (4/4 sections identical through the layered `DataRoot`), `test_data_packs`
    **493/494**: `themedoc.pack_patches_theme_document_by_key` fails (a pack's key patch of
    `themes/stoneage/quests/nouns.json` under theme `stoneage`). Not explained yet: that check copies
    `data/themes/fantasy/quests/` (which on this branch has 4 more documents) and `data/packs/` into a scratch data
    root; the run used the `"collections": []` rows above. A rerun with c-packs' own `registries.json` waited 30+ min
    for a Godot slot and was stopped. Owed by the merger (or c-packs): rerun `test_data_packs` alone in the merged
    tree; if it still fails, the merge must not land until it is understood.
- **Trial merge, fifth session** (throwaway worktree, removed; not pushed): c-packs into this branch at `2b444077`
  (integration `0df08346`), twice.
  - c-packs `25f10cd8` (did not yet contain `0df08346`): the same three textual conflicts as before, resolved the same
    way (`docs/SAVES.md` keep both rows; `tools/ci/data_tools_ci.sh` keep both, ours renumbered `(23)`;
    `docs/FORK_DRIFT.md` regenerated). Code merged cleanly. theme_lint check 0 errors (12,694), theme_lint 21/21,
    datalint 124/124, but mod_lint 150/152 and `test_data_packs` 470/494: all 26 uncovered files
    (`data/creatures/*.json`, `data/creatures/outfits/*`, `data/combat/voxel_gear_forms.json`,
    `data/ai/yard_animals.json`) and the stale parity fixture (`ai/mounts.json` changed) come from integration
    `0df08346`, none from this lane; with `gen_expected.py` rerun `test_data_packs` was 494/494.
  - c-packs **`8895c493`** (its newest tip, with `0df08346` merged): the same three textual conflicts, nothing else.
    theme_lint check 0 errors (12,694; c-packs' gated files add none), theme_lint 21/21, mod_lint **158/158**, parity
    fixture up to date, datalint 124/124. Godot in the merged tree (imported): `test_data_packs` **548/548**,
    `test_theme_data` 46/46, `test_theme_fantasy_digest` PASS (4/4 identical). The fourth session's open
    `themedoc.pack_patches_theme_document_by_key` failure and the `"collections"` KeyError are gone.
  - For the merger: resolve the three files as above; no semantic conflict left at these tips.
- Not duplicated here: no layering, pack discovery or validation in `ThemeData`; its JSON read is the one
  `DataRoot.load_json` call above.

## Gates

Seventh session, final head `c26e7296` (integration `6453f306` merged at `a7870107`; toolchain rebuilt for its C++),
Linux, Godot through `godot_slot.sh`:

| Gate | Result |
|---|---|
| `theme_lint.py check` | 0 errors, 12,862 in 189 files (baseline 12,862) |
| `tools/theme_lint/tests` | 21/21 |
| `tools/ci/data_tools_ci.sh` | 57/57 |
| `tools/ci/overhaul_checks_ci.sh` | OK (report-only) |
| `test_theme_data` | 60/60 (14 new this session: settlement types and lodging kinds, unworded events, month names, site names, card words, gathering halls, under fantasy and the fixture) |
| `test_theme_fantasy_digest` | PASS, 4/4 sections identical to the `11bc98df` hashes |
| settlement suites | all 11 PASS, 0 script errors: planner, services, reasons 53/53, start, doors, people, places, actors, animals, build |
| `test_hamlet_resident_lod` | 19/19 (covers the dusk gathering whose halls moved to theme data) |
| `shipped_cache_check.sh` | STALE by **keys only** (expected): a scratch bake gives the same 14 files byte for byte as `game/shipped_cache` (sha256 multiset equal, 30,772,094 bytes, CONTENT_VERSION 1); the keys hash `data/themes/`, which this lane's theme documents change. Rebake (`--write`) at the merge. No world-generation output changed, so CONTENT_VERSION stays. |

`5d669407` (integration `c8ac3ee2`): the same gates passed (test_theme_data 56/56, `test_quests_integrated` digest
`461a11e6...` unchanged). Earlier heads this session: `79d3e4c5` (integration `07954815`): data_tools 57/57, overhaul OK, the same suites PASS;
`test_settlement_reasons` there had 152 SCRIPT ERRORs (`region_sites.gd:464` -> `voxel_craft_job.gd:64`), the same 152 on
a clean `07954815` checkout, so not this lane's; gone from `502242af` on.

## Shared files edited

- Seventh session: `game/core/chronicle_format.gd` (month names, unworded events), `game/core/rng.gd` (one pragma),
  `game/quests/quest_director.gd`, `game/quests/m5_beat_engine.gd` (site names), `game/world/settlement/settlement_planner.gd`
  (rule-added types) and `settlement_services.gd` (card words; cloud F's files, function-scoped), `game/world/hamlet/hamlet_theme.gd`;
  theme data `data/themes/fantasy/{settlements/services.json, chronicle/calendar.json}` (new), `chronicle/tags.json`,
  `structures/hamlet_roles.json`, `quests/director_prose.json`, `quests/resolution_branches.json` (keys added). No PC-owned file.
- Fifth session: `tools/ci/run_godot_headless_ci.ps1` (+3 lines: `test_theme_fantasy_digest` in the core list);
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
for palettes without `iron` (9) and palettes as data (8); from `0df08346`: the sculpted figure's kits, metal slots and
ramps (46: `game/rig/figure/`, `hero_look.gd`) and weapon words and ids (47: `inn_discipline.gd` `WEAPON_WORDS`, the
creator's origin rows, edge tables by weapon id); from this session: month-name copies in `calendar_hud.gd:35` and
`menu_format.gd:11` (54: call `ChronicleFormat.month_names()`), first-look's codex words and hero plates (52). The theme lint now fails (T02) when a gated file loses a
finding until `python3 -I -B tools/theme_lint/theme_lint.py shrink` is run and `tools/theme_lint/baseline.json`
committed; T01 names the new line when one is added.

## Frames owed

None: no text or look the player sees changed under the default theme (digest-identical quest, rumour and chronicle
text; no palette, scene or UI change).

## Ready to merge

READY at `c26e7296` plus this README commit (contains integration `6453f306`). Merge note: `docs/FORK_DRIFT.md` conflicts on every merge
(regenerate it); the shipped caches need a rebake for new keys (contents unchanged).
