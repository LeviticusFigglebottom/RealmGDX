# Result 1222_090544_dungeons
- branch: claude/prod-dungeons-warden @ 7620e49f9ba4e906fddf912ad4caa4db7150876b; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3 jobs + a niced measurement on 4 cores
- sorry for the wait (3.5 h): newer small requests kept passing it in the queue

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_vault_warden | PASS | 44 | direct (not a row in run_godot_headless_ci.ps1) |
| test_db_bosses_unit | PASS | 2 | |
| test_vault_fight | PASS | 53 | direct |
| test_vault_hero | PASS | 51 | |
| test_wave8_dungeon_hazards | PASS | 50 | direct |
| test_pack_rules | PASS | 38 | direct |
| test_valley_site_dungeon_mount | PASS | 261 | |
| data_tools | **FAIL 76/80** | 717 | bookkeeping only, below |

data_tools failures (all four are "update the record" fixes, no behaviour):
```
theme_lint (tests + check)  0 T01, 5 T02 errors: the counts went DOWN in calendar_season_hud.gd (2->0), world_hud_orchestrator.gd (5->0),
                            site_dungeon_entrance.gd (1->0), site_dungeon_planner.gd (1->0), site_dungeon_story.gd (3->0)
                            -> run `python3 -I -B tools/theme_lint/theme_lint.py shrink` and commit tools/theme_lint/baseline.json
mod_lint tests              2 new open data files not in the mod spec: themes/fantasy/dungeons/boss_text.json, themes/fantasy/.../bosses.json
fork_drift doc check        docs/FORK_DRIFT.md stale: "real drift" 160 -> 161 (and the exact-bytes table moved): refresh it with tools/fork_drift
```
- SCRIPT ERROR: 0; engine orphans: none reported
