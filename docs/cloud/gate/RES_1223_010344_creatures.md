# Result 1223_010344_creatures (final, 01:33 UTC, by GT3)
- branch: claude/prod-creatures-2 @ 277c968c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds |
|---|---|---|
| test_creatures | PASS 905/905 | 137 |
| test_wild_monsters | PASS 25/25 | 18 |
| test_vault_warden_body | PASS 8/8 | 6 |
| test_person_foe | PASS 10/10 | 18 |
| test_creature_voices | PASS 18/18 | 95 |
| test_save_memory | PASS | 272 |
| data_tools | **FAIL, 73 of 76 gates pass** | 653 |

data_tools:
- theme_lint check and tests: `T01 game/world/dungeons/monster_presence.gd:115: palette '#b9ad98' (1 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data`: new here.
- mod_lint tests:
```
FAILED tools/theme_lint/tests/test_theme_lint.py::test_repo_baseline_holds - ...
ERROR   T01 game/world/dungeons/monster_presence.gd:115: palette '#b9ad98' (1 palette findings, baseline 0). a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), not a literal, so a reskin needs no code edit. A false posit
E       AssertionError: assert ['monsters/remains.json'] == []
E         
E         Left contains one more item: 'monsters/remains.json'
E         Use -v to get more diff
FAILED tools/mod_lint/tests/test_mod_lint.py::test_spec_covers_every_open_data_file
```
