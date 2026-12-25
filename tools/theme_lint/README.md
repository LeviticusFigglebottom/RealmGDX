# Theme lint

Milestone B5 (GAME_PLAN 4.12, M10): a second theme pack must boot on unchanged core engine and planners, with
no `if theme == ...` branch in core logic. This lint finds fantasy nouns, rules, palettes, theme paths and
theme branches that core code, planners and UI hardcode instead of reading from theme data, holds today's
count per file and category, and fails when a file gains one. Ranked analysis: `docs/prod/theme/AUDIT.md`.

```
python3 -I -B tools/theme_lint/theme_lint.py check
python3 -I -B tools/theme_lint/theme_lint.py report --out docs/prod/theme/FINDINGS.md
python3 -I -B tools/theme_lint/theme_lint.py shrink
python3 -I -B tools/theme_lint/theme_lint.py branches   # B5 hard gate (T03), absolute, no baseline
```

- **noun / rule:** a word from `terms.json` (groups structure, role, item, species = noun; currency, feudal,
  tech = rule) inside a string literal, matched whole (`_ - / .`, digits and spaces separate words).
  Grow the list in `terms.json`, not in the script.
  A literal that is a key of `game/ui/strings/en_ui.json` is no finding: the words stand in the table, and a theme
  says its own in `words/ui.json`.
- **palette:** a non-grey `"#rrggbb[aa]"` literal or a numeric `Color(...)`, `Color8(...)`, `Color.html(...)`.
- **path:** a literal holding `themes/fantasy` or exactly `"fantasy"`.
- **branch:** a theme id compared with a string literal (`theme_id == "x"`, `== "fantasy"`, `match theme_id`).
- **T03 (`branches`, the B5 hard gate):** any branch finding, and any string literal that is exactly a theme id
  other than the default (`"prehistoric"`, `"steampunk"`...), in every scope, gated or report-only, fails. No
  baseline: the answer must be none. Themes are found from data (`ThemeRegistry.build_default`); code compares with
  `ThemeData.DEFAULT_ID` only. Planted faults in `tests/test_theme_lint.py` (`test_branches_gate_*`).
- Gated scopes (in `terms.json`): `game/core`, `game/economy`, `game/themes/*.gd`, `chronicle/src`,
  `chronicle/gdx/src`, `gdx/src`, `game/world`, `game/quests`, `game/ui`. `report` also covers the
  audit-only scopes `game/scenes`, `chronicle/theme` and `pc_models` (the PC lanes' rig, mount, actor, people,
  creature, combat and `gdx_figure/src` code: any model kind, never gated). `tests/` (fixture themes included), `tools/` and `test_*` files are skipped; theme data
  (`data/themes/<theme>/`, JSON) and `game/themes/<theme>/` folders are never read (only `game/themes/*.gd`).
- `baseline.json`: counts per file and category (the gate) and per file and word or literal (`terms`, so an
  error can name the new line). **T01** fails a file whose count in a category rises and prints each new
  finding as `file:line` with what to do instead (move it to theme data read through `ThemeData`). **T02**
  also fails, when a count falls: run `shrink` and commit the baseline, so the count can only go down.
  `init` rewrites it from scratch (only when a scope or term group is added, or at a merge that brings new
  findings from another lane: list them under `raised` with the commit).
- A false positive can carry `# theme-lint: ok` on its line, with the reason.

Tests: `python3 -B -m pytest -q -p no:cacheprovider tools/theme_lint/tests` (wired into `tools/ci/data_tools_ci.sh`).
