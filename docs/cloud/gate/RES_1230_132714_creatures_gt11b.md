# Result 1230_132714_creatures_gt11b (part, 1 to come, 13:42 UTC, by GT11's second session)
- branch: claude/prod-creatures-b12-lords @ 985e8b2c42; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **3 pass, 3 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 13:27 UTC: the suites named here; what nobody has named is free.

Still to come: test_db_bosses_unit

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_boss_signs | 985e8b2c42 | no such suite on this commit |  |  |  |  |  |
| test_db_bosses_unit | 985e8b2c42 | RED | 41 | 3.2 | 0 | 0 | 2 |
| test_every_script_loads | 985e8b2c42 | pass | 115 | 3.2 | 0 | 0 | 2 |
| test_lord_bodies | 985e8b2c42 | pass | 51 | 3.2 | 0 | 0 | 2 |
| test_troll_signs | 985e8b2c42 | no such suite on this commit |  |  |  |  |  |
| test_vault_warden_body | 985e8b2c42 | pass | 34 | 3.1 | 0 | 0 | 2 |

### test_db_bosses_unit, run 1: RED (exit 1)
```
[FAIL] BU18 the list of the heavy at each tier is what the sums say: by what they cost him, not by name ["2 -boss_barrow_king", "2 -boss_obsidian_warden", "2 -boss_deep_serpent", "2 -boss_naga_oracle", "2 -boss_basilisk", "2 -boss_flood_spirit", "2 -boss_grey_lady", "2 -boss_house_founder", "2 -boss_ember_wyrm", "2 -boss_rime_wight", "2 -boss_roost_dragon", "3 -boss_barrow_king", "3 -boss_obsidian
[FAIL] BU18 planted: one missing and one too many are told
SUMMARY: 41/43 PASS, 2 FAIL
--- last lines
  [FAIL] BU18 the list of the heavy at each tier is what the sums say: by what they cost him, not by name ["2 -boss_barrow_king", "2 -boss_obsidian_warden", "2 -boss_deep_serpent", "2 -boss_naga_oracle", "2 -boss_basilisk", "2 -boss_flood_spirit", "2 -boss_grey_lady", "2 -boss_house_founder", "2 -bo
  [FAIL] BU18 planted: one missing and one too many are told
  [PASS] BU18 planted: without the rule all three come; whoever stays stands where he stood (3 of 3)
SUMMARY: 41/43 PASS, 2 FAIL
```
