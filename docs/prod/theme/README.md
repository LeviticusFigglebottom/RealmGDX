# Lane c-theme: theme audit, theme lint, theme-data callers (B5 / M10)

Branch `claude/cloud-c-theme` (from `claude/overhaul-integration` @ `3dd7b6eb`), cloud lead C, Linux container.

## State

Audit done (`AUDIT.md`, machine counts in `FINDINGS.md`). Lint `tools/theme_lint/` done and wired into `tools/ci/data_tools_ci.sh` (2 gates). Fixes: in progress.

## Decisions

- Severity: S1 boot/gate-blocking > S2 wrong behaviour > S3 wrong text/look (defined in `AUDIT.md`).
- Words are matched inside string literals only; identifiers like `_build_tavern()` are code structure, not counted.
- Palette = non-grey `#rrggbb` literals and numeric `Color()` literals; greys carry no theme look and are skipped.
- Gated scopes: `game/core`, `game/economy`, `game/themes/*.gd`, `chronicle/src`, `chronicle/gdx/src`, `gdx/src`, `game/world`, `game/quests`, `game/ui`. `game/scenes` (PC lanes) and `chronicle/theme` (the compiled fantasy stand-in) are audited, not gated.
- Tests, `tools/` capture scripts and `results/` are out of scope.

## Audit counts

13,117 findings in 228 files; 10,587 in 169 files in the gated scopes. noun 2,014, rule 4,716, palette 6,315, path 70, branch 2.

## Lint baseline

Start: 10,587 (169 files). Now: 10,570 (169 files).

## Fixes

Done:
- **A. Theme data paths follow the session theme** (audit 1-3, 5; S1). New `game/themes/theme_data.gd` (`ThemeData`):
  `rel()`, `resolve_rel()`, `load_json()`, `dir_path()` under `data/themes/<active>/`, falling back to the default
  theme's file. `GameSession.theme_id` setter sets it. Callers: heraldry generator, settlement signage, monster
  architecture, quest data + M5 quest catalog (`theme_name` "" = active), world codex model, `UiSkin.default_skin_dir()`;
  save headers of POI registry, mobile settlement, weather sim and codex record the active id. Byte-identical under
  fantasy (paths equal the old literals; digests unchanged). Test `res://themes/tests/test_theme_data.gd` (19 checks)
  added to the core list.

Remaining: see `AUDIT.md` "Fix order".

## Gates

Not run yet on this branch.

## Shared files edited

- `tools/ci/data_tools_ci.sh`: 2 gates added (theme_lint tests, theme_lint check).
- `tools/ci/run_godot_headless_ci.ps1`: `test_theme_data` added to the core list (core 107 -> 108).
- `docs/SAVES.md`: one `none:data-loader` row for `game/themes/theme_data.gd`; `docs/FORK_DRIFT.md` refreshed (file count).
- `game/ui/ui_skin.gd` (1 line, `default_skin_dir`) and `game/ui/codex/world_codex_model.gd` (6 lines): theme paths.

## For c-packs

- `game/themes/theme_data.gd` is a stand-in for your resolver: active id from `GameSession.theme_id`, fallback
  active -> default theme. When the layered resolver lands, make `ThemeData.resolve_rel/load_json/dir_path`
  delegate to it (callers need not change).
- Loaders still spelling `themes/fantasy/` (yours): `monster_data.gd:104-110`, `crafting_data.gd:157`,
  `weapon_skills.gd:176`, `m9_spell_composer.gd:465`, `hamlet_people.gd:101-106`, `notables_v2_sim.gd:369`,
  `culinary_brewing_sim.gd:615,644`, `text_grammar.gd:51,57` (`shared()` never gets a theme),
  `journey_start.gd:163`; PC: `calendar_season_hud.gd:509,528`.

## Frames owed

None yet.
