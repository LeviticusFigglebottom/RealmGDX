# Result 1230_005526_creatures_gt11b (part, 8 to come, 04:45 UTC, by GT11's second session)
- branch: claude/prod-creatures-b11 @ 7a0e9e44eb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11b, but for test_every_script_loads and test_lord_bodies, which GT13 runs on 22d835f6 (RES_1230_005526_creatures_gt13.md).

Still to come: test_creature_voices, test_creatures, test_db_boss_bodies, test_dungeon_roost, test_lord_roofs, test_vault_fire, test_vault_warden_body, test_wild_monsters

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_beast_hunt | 7a0e9e44eb | pass | 89 | 3.8 | 0 | 0 | 2 |
