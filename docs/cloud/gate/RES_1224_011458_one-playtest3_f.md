# Result 1224_011458_one-playtest3_f (part, 1 to come, 01:44 UTC, by GT3)
- branch: claude/pc-playtest3 @ 647215013; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**data_tools on 64721501: 93 of 99 gates. The six red ones have four causes. All four are on 5ab9c11b too, none on the trunk 5db69a54: they came with the playtest branch before its last commits, and none of them is a fault in the running game.**

| gate | cause | mend |
|---|---|---|
| fork_drift doc check | docs/FORK_DRIFT.md is stale (2089 files scanned, 2078 in the page; one more name drifts) | `python3 tools/fork_drift/fork_drift.py --write-doc docs/FORK_DRIFT.md` |
| voice_lint check | game/ui/strings/en_ui.json:2985 "screen.map.stand": "WHERE YOU STAND" (832dc3fa, 23 Dec 10:26 ET), all capitals | sentence case, or the page's own marker for an exception |
| copy_write_lint, tests and check | **game/tests/ui/test_compass_goal.gd:347** (1d333c48): `(fog["fog"] as PackedByteArray).fill(0)` fills a copy that is thrown away. The test is not weakened by it: the lines after it put a blank fog in its place | delete the line, it does nothing |
| l10n_lint tests and key_usage | 28 keys of the map page are in use now and still on the list of unused ones | take them off the list |

The 28 keys: screen.map.btn_add_pin screen.map.btn_del_pin screen.map.btn_ferry screen.map.btn_travel screen.map.charted_year screen.map.ferry_night screen.map.ferry_open screen.map.ferry_siege screen.map.ferry_storm screen.map.hops_count screen.map.layer_political screen.map.layer_provinces screen.map.layer_terrain screen.map.mode_local screen.map.mode_world screen.map.mp_vote_wait screen.map.pin_count screen.map.route_danger screen.map.route_distance screen.map.route_eta screen.map.route_fare screen.map.rumour_confidence screen.map.sec_alerts screen.map.sec_inspector screen.map.sec_legend screen.map.tab_label screen.map.title_local screen.map.title_world 

9 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_accessibility_live_reach, test_enlist_absent, test_enlist_fell, test_enlist_journey, test_items_valley_live, test_valley_deeds_live, test_war_brought

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1055 | 2.1 | 3 |
| test_accessibility_live_reach | PASS | 131 | 3.1 | 2 |
| test_enlist_absent | PASS | 173 | 3.3 | 2 |
| test_enlist_fell | PASS | 226 | 3.3 | 2 |
| test_enlist_journey | PASS | 1363 | 3.7 | 2 |
| test_items_valley_live | PASS | 178 | 3.3 | 2 |
| test_m6_integrated | PASS | 41 | 2.1 | 3 |
| test_ui_safe_zone | PASS | 46 | 2.4 | 3 |
| test_valley_deeds_live | PASS | 108 | 3.2 | 2 |
| test_war_brought | PASS | 364 | 3.5 | 2 |

data_tools:
```
-- FAIL: fork_drift doc check (--no-git) (6 s)
-- FAIL: voice_lint check (VOICE.md 7: no new findings per file) (8 s)
=================================== FAILURES ===================================
copy_write_lint: FAIL, 1
FAILED tools/copy_write_lint/tests/test_copy_write_lint.py::test_the_game_is_clean
-- FAIL: copy_write_lint tests (3 s)
copy_write_lint: FAIL, 1
-- FAIL: copy_write_lint check (no write lost in a cast) (3 s)
=================================== FAILURES ===================================
FAILED tools/l10n_lint/tests/test_key_usage.py::test_repo_is_clean - Assertio...
-- FAIL: l10n_lint tests (9 s)
-- FAIL: l10n key_usage (B9: every en_ui key used or allow-listed) (2 s)
FAILED: fork_drift doc check (--no-git)
FAILED: voice_lint check (VOICE.md 7: no new findings per file)
FAILED: copy_write_lint tests
FAILED: copy_write_lint check (no write lost in a cast)
FAILED: l10n_lint tests
FAILED: l10n key_usage (B9: every en_ui key used or allow-listed)
```
