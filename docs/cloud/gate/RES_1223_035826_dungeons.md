# Result 1223_035826_dungeons (part, 3 to come, by GT6)
- branch: claude/prod-wide-bodies @ 5eed965a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **5 pass, 0 red, 3 to come**; SCRIPT ERROR lines: 0; leaks at exit: test_hoard_wakes, test_valley_site_dungeon_mount

Asked on 81967d28; run on the branch's newer commit 5eed965a. test_wide_bodies --seeds=2, test_foes_come and test_every_foe_hurts are green there already: RES_1223_045124_dungeons.md (GT3), not repeated.

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_ws8b_species_hooks | pass | 28 | 0 |
| test_hoard_wakes | pass | 76 | 0 |
| test_vault_fight | pass | 44 | 0 |
| test_ws8b_barrow_save | pass | 84 | 0 |
| test_valley_site_dungeon_mount | pass | 193 | 0 |

