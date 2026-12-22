# Result 1222_075756_worldgen
- branch: claude/prod-worldgen2 @ c714ad28d05269fb91d216cebf418599c24cadfd; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3 jobs on 4 cores
- Godot suites are not rows in run_godot_headless_ci.ps1: run directly with `--script` (exit code is the verdict)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_settlement_people | PASS 19/19 | 31 | direct |
| test_settlement_doors | PASS 30/30 | 233 | direct |
| test_region_stream_cost | PASS 5 checks | 217 | direct; cost numbers headless under load, no GPU verdict |
| test_region_sweep | PASS | 274 | direct |
| data_tools | **FAIL 68/70** | 335 | theme_lint tests + theme_lint check |

data_tools failing lines (both gates are the same finding):
```
ERROR   T01 game/world/region/region_bridge.gd:9..11, 79: 14 palette literals ('#7a6043', '#6f573c', '#846a4c', '#665037', '#8a7253', '#5f4a33', '#57432e', '#6a5339', '#8d8779', '#7f796c', '#979182', '#746f63', '#858073', '#a19b8c'), baseline 0
ERROR   T02 game/world/region/region_pager.gd: 3 palette findings, baseline 8 (went down: run `python3 -I -B tools/theme_lint/theme_lint.py shrink` and commit tools/theme_lint/baseline.json)
1 T01 errors, 1 T02 errors; 13020 findings in 204 files (baseline 13011)
FAILED tools/theme_lint/tests/test_theme_lint.py::test_repo_baseline_holds
```
Base: region_bridge.gd is new in c714ad28 (absent at merge-base 0977ea4b), so this is the branch's. Fix: move the bridge plank/stone colours to theme data (data/themes/<theme>/...), then `theme_lint.py shrink` for region_pager.gd.

- SCRIPT ERROR: 0; engine orphans: none reported
